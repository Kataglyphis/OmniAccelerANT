#!/usr/bin/env python3
"""Time language models on a SpacemiT K3 with llama.cpp's llama-bench: reading, writing, power and heat."""

import argparse
import functools
import importlib
import json
import os
import statistics
import subprocess
import sys
import threading
from collections.abc import Iterable
from pathlib import Path

ARCH = {"X100": "5064", "A100": "a064"}
ON_AI_CORES = 'echo $$ > /proc/set_ai_thread && exec "$@"'
SETTLE, EVERY, LIMIT = 6, 1, 900
COLUMNS = ("model", "build", "cores", "threads", "test", "tokens", "tokens_per_second", "stddev", "watts", "joules_per_token", "celsius", "other_cores")


def command(build: str, cores: str, model: str, args: argparse.Namespace) -> list[str]:
    """Return the call of one llama-bench, on the AI cores through the kernel's switch."""
    bench = [build, "-m", model, "-t", str(args.threads), "-p", str(args.read), "-n", str(args.write), "-r", str(args.repeats)]
    bench += ["-d", args.text_before, "-o", "jsonl", "--progress"]
    return ["sh", "-c", ON_AI_CORES, "sh", *bench] if cores == "A100" else bench


def power(samples: list[tuple[float, float]], window: list[int]) -> float | None:
    """Return the mean watts of one test, without the seconds in which the plug still follows."""
    watts = [sample[0] for sample in samples[window[0] + SETTLE : window[1]]]
    return round(statistics.mean(watts), 1) if len(watts) >= 3 else None


def follow(progress: Iterable[str], samples: list[tuple[float, float]]) -> tuple[list[list[int]], str]:
    """Note between which plug readings each test runs, and return the program's last words too."""
    windows: list[list[int]] = []
    last = "no output"
    for line in progress:
        last = line.strip() or last
        if windows and "llama-bench: benchmark" in line:
            windows[-1][1] = len(samples)
        if "warmup" in line:
            windows.append([len(samples), len(samples)])
    if windows:
        windows[-1][1] = len(samples)
    return windows, last


def values(result: dict, watts: float | None, celsius: int) -> dict:
    """Name the values of one test. With text before it, the watts would be those of reading that text."""
    before = result.get("n_depth", 0)
    watts = None if before else watts
    return {
        "text_before": before,
        "test": "read" if result["n_prompt"] else "write", "tokens": result["n_prompt"] or result["n_gen"],
        "tokens_per_second": round(result["avg_ts"], 2), "stddev": round(result["stddev_ts"], 2),
        "watts": watts or "", "joules_per_token": round(watts / result["avg_ts"], 3) if watts else "", "celsius": celsius,
    }  # fmt: skip


def measure(call: list[str], cores: str, plug: str) -> list[dict]:
    """Run llama-bench once and return a row for reading and one for writing."""
    seen: dict[int, int] = {}
    heat: list[int] = []
    samples: list[tuple[float, float]] = []
    done = threading.Event()
    environment = os.environ | {"SPACEMIT_PERFER_CORE_ARCH": ARCH[cores]}
    with subprocess.Popen(call, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, env=environment) as process:
        assert process.stdout and process.stderr
        limit = threading.Timer(LIMIT, process.kill)
        limit.start()
        threading.Thread(target=importlib.import_module("k3_ai_cores").watch_board, args=(process, seen, heat), daemon=True).start()
        if plug:
            threading.Thread(target=importlib.import_module("plug_power").watch, args=(plug, EVERY, samples, done), daemon=True).start()
        windows, last = follow(process.stderr, samples)
        out = process.stdout.read()
        limit.cancel()
    done.set()
    results = [json.loads(line) for line in out.splitlines() if line.startswith("{")]
    if process.returncode or not results:
        return [{"error": f"exit {process.returncode}: {last}"}]
    celsius = round(max(heat, default=0) / 1000)
    return [values(result, power(samples, window), celsius) for result, window in zip(results, windows, strict=True)]


def line(row: dict) -> str:
    """Show one row, with its power if a plug measured it."""
    head = f"{row['model']:32s} {row['build']:10s} {row['cores']}"
    if "error" in row:
        return f"{head} FAILED {row['error']}"
    energy = f"  {row['watts']} W  {row['joules_per_token']} J per token" if row["watts"] else ""
    after = f" after {row['text_before']}" if row.get("text_before") else ""
    return f"{head} {row['test']:5s} {row['tokens']:4d} tokens{after}  {row['tokens_per_second']:7.2f} per second (+-{row['stddev']}){energy}  {row['celsius']} C"


def main() -> int:
    """Print one line per model, build and test; 1 when one failed."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("model", nargs="+", help="GGUF files")
    parser.add_argument("--build", nargs=3, action="append", required=True, metavar=("NAME", "CORES", "LLAMA_BENCH"), help="a llama-bench to run on the X100 or the A100 cores")
    parser.add_argument("--threads", type=int, default=8)
    parser.add_argument("--read", type=int, default=512, help="tokens to read")
    parser.add_argument("--write", type=int, default=128, help="tokens to write")
    parser.add_argument("--text-before", default="0", metavar="TOKENS", help="how much text the model holds already, such as 0,1024,2048")
    parser.add_argument("--repeats", type=int, default=2, help="runs of each, after a warm-up")
    parser.add_argument("--rest", type=float, default=15, help="seconds of rest between two models, so that the chip cools down")
    parser.add_argument("--plug", default="", help="the address of a Tasmota plug that feeds the board, for its watts")
    parser.add_argument("--csv", help="also add the rows to this file")
    quiet_board = importlib.import_module("quiet_board")
    quiet_board.add_options(parser)
    args = parser.parse_args()

    rows = []
    settings = [(model, *build) for model in args.model for build in args.build]
    for model, name, cores, build in quiet_board.in_rounds(settings, args.rounds):
        call = functools.partial(measure, command(build, cores, model, args), cores, args.plug)
        tests, load = quiet_board.on_quiet_board(call, args.busy, args.patience)
        for row in tests or [{"error": f"other programs used {load} cores"}]:
            rows.append({"model": Path(model).stem, "build": name, "cores": cores, "threads": args.threads} | row | {"other_cores": load})
            print(line(rows[-1]), flush=True)
        threading.Event().wait(args.rest)
    if args.csv:
        importlib.import_module("bench_table").append(args.csv, COLUMNS if args.text_before == "0" else (*COLUMNS, "text_before"), rows)
    return int(any("error" in row for row in rows))


if __name__ == "__main__":
    sys.exit(main())
