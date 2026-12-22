#!/usr/bin/env python3
"""Time ONNX detectors on a SpacemiT K3: our ONNX Runtime on both kinds of cores, and SpacemiT's on the AI cores."""

import argparse
import importlib
import json
import platform
import statistics
import subprocess
import sys
import tempfile
import threading
import time
from pathlib import Path
from typing import Any

PROVIDER = "SpaceMITExecutionProvider"
ENGINES = {"ours, X100": "cpu", "ours, A100": "ai", "SpacemiT, A100": PROVIDER}
CAT, SURE = 15, 0.4


# The board brings NumPy, Pillow and SpacemiT's packages, so a static import fails the strict Python lane.
def load_picture(path: str) -> Any:
    """Read a prepared .npy input, or prepare a picture as the detectors expect it: RGB, 0 to 1, 640 x 640."""
    np = importlib.import_module("numpy")
    if path.endswith(".npy"):
        return np.load(path)
    image = importlib.import_module("PIL.Image")
    picture = image.open(path).convert("RGB").resize((640, 640), image.Resampling.BILINEAR)
    return (np.asarray(picture, dtype=np.float32) / 255.0).transpose(2, 0, 1)[None]


def run_provider(model: str, picture: str, threads: int, seconds: float) -> None:
    """Time one model on SpacemiT's provider in this process and print the result as JSON."""
    ort = importlib.import_module("onnxruntime")
    importlib.import_module("spacemit_ort")  # registers the provider

    # The provider has its own threads; ONNX Runtime's threads take the operators it leaves over.
    options = ort.SessionOptions()
    options.intra_op_num_threads = min(threads, 4)
    settings = [{"SPACEMIT_EP_INTRA_THREAD_NUM": str(threads)}]
    session = ort.InferenceSession(model, options, providers=[PROVIDER], provider_options=settings)
    if PROVIDER not in session.get_providers():
        raise SystemExit(f"the session dropped {PROVIDER}: {session.get_providers()}")
    feed = {session.get_inputs()[0].name: load_picture(picture)}
    for _ in range(3):
        session.run(None, feed)
    times, until = [], time.perf_counter() + seconds
    while len(times) < 5 or time.perf_counter() < until:
        began = time.perf_counter()
        found = session.run(None, feed)[0][0]
        times.append((time.perf_counter() - began) * 1000)
    print("RESULT " + json.dumps({
        "version": ort.__version__, "ms": statistics.median(times), "min": min(times), "max": max(times),
        "runs": len(times), "cats": [round(float(r[4]), 2) for r in found if int(r[5]) == CAT and r[4] >= SURE],
    }))


def watch_cores(process: subprocess.Popen, seen: dict[int, int]) -> None:
    """Count the core of every running thread of *process*, to show where the work really ran."""
    while process.poll() is None:
        for stat in Path(f"/proc/{process.pid}/task").glob("*/stat"):
            try:
                fields = stat.read_text().rsplit(")", 1)[1].split()
            except OSError:
                continue
            if fields[0] == "R":
                seen[int(fields[36])] = seen.get(int(fields[36]), 0) + 1
        time.sleep(0.25)


def measure(command: list[str]) -> dict:
    """Run one setting in a process of its own, because the provider can crash the process it is in."""
    seen: dict[int, int] = {}
    with subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True) as process:
        threading.Thread(target=watch_cores, args=(process, seen), daemon=True).start()
        try:
            out, err = process.communicate(timeout=120)
        except subprocess.TimeoutExpired:
            process.kill()
            return {"error": "no result after 120 s"}
    for line in out.splitlines():
        if line.startswith("RESULT "):
            busy = sorted(core for core, hits in seen.items() if hits * 20 >= sum(seen.values()))
            return json.loads(line[7:]) | {"cores": busy}
    return {"error": f"exit {process.returncode}: {(err.strip().splitlines() or ['no output'])[-1]}"}


def main() -> int:
    """Print one line per model, engine and thread count; 1 when a setting failed or found other cats."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("model", nargs="+", help="ONNX files")
    parser.add_argument("--picture", required=True, help="an image (needs Pillow), or the model's input as a .npy file")
    parser.add_argument("--ort-cores", help="the compiled ort_cores.c")
    parser.add_argument("--our-library", help="the libonnxruntime.so that ObservANT ships")
    parser.add_argument("--seconds", type=float, default=4, help="measuring time per setting")
    parser.add_argument("--threads", type=int, nargs="+", default=[8])
    parser.add_argument("--provider-only", action="store_true", help=argparse.SUPPRESS)
    args = parser.parse_args()
    if args.provider_only:
        run_provider(args.model[0], args.picture, args.threads[0], args.seconds)
        return 0

    np = importlib.import_module("numpy")
    print(f"kernel {platform.release()}\n{'model':14s} {'ONNX Runtime, cores':20s} {'version':20s} threads    median     min     max runs  cats, busy cores")
    status, reference = 0, None
    with tempfile.TemporaryDirectory() as work:
        picture = f"{work}/input.npy"
        np.save(picture, np.ascontiguousarray(load_picture(args.picture), dtype=np.float32))
        for model in args.model:
            for name, engine in ENGINES.items():
                for threads in args.threads:
                    command = [args.ort_cores, args.our_library, str(threads), engine, model, picture, str(args.seconds)]
                    if engine == PROVIDER:
                        command = [sys.executable, __file__, model, "--provider-only", "--picture", picture]
                        command += ["--threads", str(threads), "--seconds", str(args.seconds)]
                    row = measure(command)
                    if "error" in row:
                        status = 1
                        print(f"{Path(model).name:14s} {name:20s} {threads:28d} FAILED {row['error']}", flush=True)
                        continue
                    reference = reference or len(row["cats"])
                    other = "" if len(row["cats"]) == reference else " OTHER CATS"
                    status = 1 if other else status
                    print(f"{Path(model).name:14s} {name:20s} {row['version']:20s} {threads:7d} {row['ms']:6.1f} ms {row['min']:7.1f} "
                          f"{row['max']:7.1f} {row['runs']:4d}  {row['cats']}{other} {row['cores']}", flush=True)
    return status


if __name__ == "__main__":
    sys.exit(main())
