#!/usr/bin/env python3
"""Time ONNX detectors on a SpacemiT K3: our ONNX Runtime on both kinds of cores, and SpacemiT's on the AI cores."""

import argparse
import contextlib
import functools
import importlib
import json
import platform
import statistics
import subprocess
import sys
import tempfile
import threading
import time
from collections.abc import Iterator
from pathlib import Path
from typing import Any

PROVIDER, PLUGIN = "SpaceMITExecutionProvider", "SpacemiTExecutionProvider"
ENGINES = {"ours, X100": "cpu", "ours, A100": "ai", "SpacemiT, A100": PROVIDER, "plugin, A100": PLUGIN}
# SpacemiT's defaults for the plugin, from its Release_README.md.
PLUGIN_SESSION = {
    "session.qdqisint8allowed": "1",
    "session.inter_op.allow_spinning": "0",
    "session.intra_op.allow_spinning": "0",
    "optimization.disable_specified_optimizers": "WeightBiasQuantization",
}
CAT, SURE = 15, 0.4
SETTLE, EVERY = 6, 1
COLUMNS = ("model", "build", "onnx_runtime", "cores", "threads", "ms", "ms_p95", "ms_min", "ms_max", "runs", "watts", "joules", "celsius", "cats", "core_numbers", "other_cores")


# The board brings NumPy, Pillow and SpacemiT's packages, so a static import fails the strict Python lane.
def load_picture(path: str) -> Any:
    """Read a prepared .npy input, or prepare a picture as the detectors expect it: RGB, 0 to 1, 640 x 640."""
    np = importlib.import_module("numpy")
    if path.endswith(".npy"):
        return np.load(path)
    image = importlib.import_module("PIL.Image")
    picture = image.open(path).convert("RGB").resize((640, 640), image.Resampling.BILINEAR)
    return (np.asarray(picture, dtype=np.float32) / 255.0).transpose(2, 0, 1)[None]


def open_on_ai_cores(model: str, threads: int, helpers: int = 1, plugin: str = "") -> Any:
    """Open a model on the A100 cores, with the library *plugin* or else with the provider in SpacemiT's own ONNX Runtime."""
    ort = importlib.import_module("onnxruntime")
    # The provider has its own threads; ONNX Runtime's threads take the operators it leaves over.
    options = ort.SessionOptions()
    options.intra_op_num_threads = helpers
    settings = {"SPACEMIT_EP_INTRA_THREAD_NUM": str(threads)}
    if plugin:
        ort.register_execution_provider_library("spacemit_ep", plugin)
        devices = [device for device in ort.get_ep_devices() if device.ep_name == PLUGIN]
        if not devices:
            raise SystemExit(f"{plugin} offers no {PLUGIN}")
        for key, value in PLUGIN_SESSION.items():
            options.add_session_config_entry(key, value)
        options.add_provider_for_devices(devices[:1], settings)
        session = ort.InferenceSession(model, options)
    else:
        importlib.import_module("spacemit_ort")  # registers the provider
        session = ort.InferenceSession(model, options, providers=[PROVIDER], provider_options=[settings])
    wanted = PLUGIN if plugin else PROVIDER
    if wanted not in session.get_providers():
        raise SystemExit(f"the session dropped {wanted}: {session.get_providers()}")
    return session


def build_name(plugin: str, maps: str) -> str:
    """Name SpacemiT's software, and whether it found the library for the A100 cores' scratch memory."""
    return ("plugin" if plugin else "SpacemiT") + ("+TCM" if "libspine_tcm" in maps else "")


def run_provider(model: str, picture: str, threads: int, helpers: int, seconds: float, plugin: str = "") -> None:
    """Time one model on SpacemiT's software in this process and print the result as JSON."""
    ort = importlib.import_module("onnxruntime")
    session = open_on_ai_cores(model, threads, helpers, plugin)
    feed = {session.get_inputs()[0].name: load_picture(picture)}
    for _ in range(3):
        session.run(None, feed)
    times, until = [], time.perf_counter() + seconds
    while len(times) < 5 or time.perf_counter() < until:
        began = time.perf_counter()
        found = session.run(None, feed)[0][0]
        times.append((time.perf_counter() - began) * 1000)
    times.sort()
    print("RESULT " + json.dumps({
        "build": build_name(plugin, Path("/proc/self/maps").read_text()),
        "onnx_runtime": ort.__version__, "ms": round(statistics.median(times), 1), "ms_p95": round(times[len(times) * 95 // 100], 1),
        "ms_min": round(times[0], 1), "ms_max": round(times[-1], 1), "runs": len(times), "cats": [round(float(r[4]), 2) for r in found if int(r[5]) == CAT and r[4] >= SURE],
    }))


def watch_board(process: subprocess.Popen, seen: dict[int, int], heat: list[int]) -> None:
    """Count the core of every running thread of *process*, to show where the work really ran, and note the chip's heat."""
    while process.poll() is None:
        with contextlib.suppress(OSError, ValueError):
            heat.append(max(int(zone.read_text()) for zone in Path("/sys/class/thermal").glob("thermal_zone*/temp")))
        for stat in Path(f"/proc/{process.pid}/task").glob("*/stat"):
            try:
                fields = stat.read_text().rsplit(")", 1)[1].split()
            except OSError:
                continue
            if fields[0] == "R":
                seen[int(fields[36])] = seen.get(int(fields[36]), 0) + 1
        time.sleep(0.25)


def watch_plug(plug: str, samples: list[tuple[float, float]], done: threading.Event) -> None:
    """Sample the plug's watts and volts, but not while the model still loads."""
    if not done.wait(SETTLE):
        importlib.import_module("plug_power").watch(plug, EVERY, samples, done)


def measure(command: list[str], plug: str = "") -> dict:
    """Run one setting in a process of its own, because the provider can crash the process it is in."""
    seen: dict[int, int] = {}
    heat: list[int] = []
    samples: list[tuple[float, float]] = []
    done = threading.Event()
    with subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True) as process:
        threading.Thread(target=watch_board, args=(process, seen, heat), daemon=True).start()
        if plug:
            threading.Thread(target=watch_plug, args=(plug, samples, done), daemon=True).start()
        try:
            out, err = process.communicate(timeout=120)
        except subprocess.TimeoutExpired:
            process.kill()
            return {"error": "no result after 120 s"}
        finally:
            done.set()
    for line in out.splitlines():
        if line.startswith("RESULT "):
            row = json.loads(line[7:])
            row["core_numbers"] = sorted(core for core, hits in seen.items() if hits * 20 >= sum(seen.values()))
            row["celsius"] = round(max(heat, default=0) / 1000)
            if len(samples) >= 3:
                row["watts"] = round(statistics.mean(watts for watts, _ in samples), 1)
                row["joules"] = round(row["watts"] * row["ms"] / 1000, 2)
            return row
    return {"error": f"exit {process.returncode}: {(err.strip().splitlines() or ['no output'])[-1]}"}


def commands(args: argparse.Namespace, picture: str) -> Iterator[tuple[dict[str, Any], list[str]]]:
    """Yield the names and the command of every setting."""
    for model in args.model:
        for name in args.runtime:
            for threads in args.threads:
                command = [args.ort_cores, args.our_library, str(threads), ENGINES[name], model, picture, str(args.seconds)]
                if ENGINES[name] in (PROVIDER, PLUGIN):
                    command = [sys.executable, __file__, model, "--provider-only", "--picture", picture]
                    command += ["--threads", str(threads), "--helpers", str(args.helpers), "--seconds", str(args.seconds)]
                    command += ["--plugin", args.plugin] if ENGINES[name] == PLUGIN else []
                build, cores = name.split(", ")
                yield {"model": Path(model).stem, "build": build, "cores": cores, "threads": threads}, command


def line(row: dict) -> str:
    """Format one row of the printed table."""
    head = f"{row['model']:14s} {row['build']:12s} {row['cores']} {row['threads']:2d} threads"
    if "error" in row:
        return f"{head} FAILED {row['error']}"
    power = f"{row['watts']:5.1f} W {row['joules']:6.2f} J" if "watts" in row else ""
    other = " OTHER CATS" if row["other"] else ""
    return (f"{head} {row['ms']:7.1f} ms, 95 % under {row['ms_p95']:7.1f}, {row['runs']:4d} runs {power} {row['celsius']:3d} C  "
            f"{row['cats']}{other} on {row['core_numbers']}, ONNX Runtime {row['onnx_runtime']}")


def main() -> int:
    """Print one line per model, runtime and thread count; 1 when a setting failed or found other cats."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("model", nargs="+", help="ONNX files")
    parser.add_argument("--picture", required=True, help="an image (needs Pillow), or the model's input as a .npy file")
    parser.add_argument("--ort-cores", help="the compiled ort_cores.c")
    parser.add_argument("--our-library", help="the libonnxruntime.so that ObservANT ships")
    parser.add_argument("--seconds", type=float, default=4, help="measuring time per setting; at least 15 with --plug")
    parser.add_argument("--threads", type=int, nargs="+", default=[8])
    parser.add_argument("--helpers", type=int, default=1, help="ONNX Runtime threads for the operators that SpacemiT's provider leaves over")
    parser.add_argument("--runtime", nargs="+", choices=ENGINES, help="what to measure; without it, all that the options allow")
    parser.add_argument("--plugin", default="", help="SpacemiT's libonnxruntime_ep_spacemit.so, for an unchanged ONNX Runtime from 1.31.1 on")
    parser.add_argument("--plug", default="", help="the address of a Tasmota plug that feeds the board, for its watts")
    parser.add_argument("--csv", help="also add the rows to this file")
    quiet_board = importlib.import_module("quiet_board")
    quiet_board.add_options(parser)
    parser.add_argument("--provider-only", action="store_true", help=argparse.SUPPRESS)
    args = parser.parse_args()
    if args.provider_only:
        run_provider(args.model[0], args.picture, args.threads[0], args.helpers, args.seconds, args.plugin)
        return 0
    args.runtime = args.runtime or [name for name, engine in ENGINES.items() if engine != PLUGIN or args.plugin]
    if "plugin, A100" in args.runtime and not args.plugin:
        parser.error("the plugin needs --plugin LIBRARY")

    np = importlib.import_module("numpy")
    print(f"kernel {platform.release()}", flush=True)
    rows: list[dict] = []
    with tempfile.TemporaryDirectory() as work:
        picture = f"{work}/input.npy"
        np.save(picture, np.ascontiguousarray(load_picture(args.picture), dtype=np.float32))
        for names, command in quiet_board.in_rounds(list(commands(args, picture)), args.rounds):
            result, load = quiet_board.on_quiet_board(functools.partial(measure, command, args.plug), args.busy, args.patience)
            row: dict = names | (result or {"error": f"other programs used {load} cores"}) | {"other_cores": load}
            found = next((len(earlier["cats"]) for earlier in rows if "cats" in earlier), len(row.get("cats", [])))
            row["other"] = len(row.get("cats", [])) != found
            rows.append(row)
            print(line(row), flush=True)
    if args.csv:
        written = [row | {key: " ".join(map(str, row[key])) for key in ("cats", "core_numbers") if key in row} for row in rows]
        importlib.import_module("bench_table").append(args.csv, COLUMNS, written)
    return int(any("error" in row or row["other"] for row in rows))


if __name__ == "__main__":
    sys.exit(main())
