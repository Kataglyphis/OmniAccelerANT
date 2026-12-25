#!/usr/bin/env python3
"""Load the A100 cores of a SpacemiT K3 for hours, log the heat and the live camera, and stop when the camera suffers."""

import argparse
import contextlib
import csv
import importlib
import itertools
import json
import os
import signal
import subprocess
import sys
import threading
import time
import urllib.request
from pathlib import Path
from typing import TextIO

COLUMNS = ("hours", "model", "reads", "writes", "celsius", "camera_ok", "frame_age_s", "camera_model_runs")


class Load:
    """llama-bench in an endless loop over the models, with the speeds of the last finished run."""

    def __init__(self, bench: str, models: list[str]) -> None:
        self.bench, self.models = bench, models
        self.model, self.speeds, self.problem = "", {"read": "", "write": ""}, ""
        self.process: subprocess.Popen[str] | None = None
        self.ended = threading.Event()

    def run(self) -> None:
        """Start the next run as soon as one ends; three failures in a row end the load."""
        k3_llm = importlib.import_module("k3_llm")
        failures = 0
        for path in itertools.cycle(self.models):
            if self.ended.is_set():
                return
            call = ["sh", "-c", k3_llm.ON_AI_CORES, "sh", self.bench, "-m", path, "-t", "8", "-p", "2048", "-n", "512", "-r", "5", "-o", "jsonl"]
            self.model = Path(path).stem
            environment = os.environ | {"SPACEMIT_PERFER_CORE_ARCH": k3_llm.ARCH["A100"]}
            with subprocess.Popen(call, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, env=environment) as self.process:
                out, _ = self.process.communicate()
            results = [json.loads(line) for line in out.splitlines() if line.startswith("{")]
            for result in results:
                self.speeds["read" if result["n_prompt"] else "write"] = str(round(result["avg_ts"], 2))
            failures = 0 if results else failures + 1
            if failures == 3 and not self.ended.is_set():
                self.problem = f"llama-bench failed three times in a row, last with exit {self.process.returncode}"
                return

    def stop(self) -> None:
        """End the loop and the program that runs."""
        self.ended.set()
        if self.process:
            with contextlib.suppress(ProcessLookupError):
                self.process.terminate()


def hottest(zones: Path) -> int:
    """Return the temperature of the hottest place on the chip."""
    return round(max((int(zone.read_text()) for zone in zones.glob("thermal_zone*/temp")), default=0) / 1000)


def camera(url: str) -> dict:
    """Return the state of the live camera, or that it does not answer."""
    try:
        with urllib.request.urlopen(url, timeout=10) as answer:
            return json.load(answer)
    except (OSError, ValueError):
        return {"ok": False}


def write_row(file: TextIO, row: dict) -> None:
    """Add a row and force it onto the disk, so that a board that hangs still shows when."""
    csv.DictWriter(file, COLUMNS).writerow(row)
    file.flush()
    os.fsync(file.fileno())


def watch(load: Load, file: TextIO, args: argparse.Namespace) -> str:
    """Log a row every few seconds; return why the test ended early, or an empty text after all hours."""
    began = time.monotonic()
    healthy = began
    while (now := time.monotonic()) - began < args.hours * 3600:
        state, heat = camera(args.camera), hottest(args.zones)
        fine = bool(state.get("ok")) and state.get("frame_age_s", 0) <= args.patience
        healthy = now if fine else healthy
        write_row(file, {
            "hours": round((now - began) / 3600, 3), "model": load.model, "reads": load.speeds["read"], "writes": load.speeds["write"], "celsius": heat,
            "camera_ok": int(fine), "frame_age_s": state.get("frame_age_s", ""), "camera_model_runs": state.get("model_runs", ""),
        })  # fmt: skip
        if load.problem:
            return load.problem
        if heat > args.hottest:
            return f"the chip reached {heat} C"
        if now - healthy >= args.patience:
            return f"the camera was not healthy for {round(now - healthy)} seconds"
        time.sleep(args.every)
    return ""


def main() -> int:
    """Run the load; 0 when it lasted for all hours."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bench", help="a llama-bench with SpacemiT's AI instructions")
    parser.add_argument("model", nargs="+", help="GGUF files, one after another")
    parser.add_argument("--hours", type=float, default=24)
    parser.add_argument("--camera", default="http://127.0.0.1:8080/healthz", help="the live ObservANT's health page")
    parser.add_argument("--patience", type=float, default=180, metavar="SECONDS", help="how long the camera may be unhealthy; its nightly update restarts it")
    parser.add_argument("--hottest", type=int, default=90, metavar="CELSIUS", help="stop above this temperature")
    parser.add_argument("--every", type=float, default=30, metavar="SECONDS", help="time between two rows")
    parser.add_argument("--zones", type=Path, default=Path("/sys/class/thermal"), help=argparse.SUPPRESS)
    parser.add_argument("--csv", required=True, help="write the rows to this new file")
    args = parser.parse_args()
    if not camera(args.camera).get("ok"):
        print(f"{args.camera} reports no healthy camera, so this test could not see it suffer")
        return 1
    # Without this, a kill would leave llama-bench running.
    signal.signal(signal.SIGTERM, lambda *_: sys.exit("ended from outside"))
    load = Load(args.bench, args.model)
    worker = threading.Thread(target=load.run)
    with open(args.csv, "x", newline="", encoding="utf-8") as file:
        csv.DictWriter(file, COLUMNS).writeheader()
        worker.start()
        try:
            problem = watch(load, file, args)
        finally:
            load.stop()
            worker.join()
    print(f"stopped: {problem}" if problem else f"{args.hours} hours under full load, and the camera stayed healthy")
    return int(bool(problem))


if __name__ == "__main__":
    sys.exit(main())
