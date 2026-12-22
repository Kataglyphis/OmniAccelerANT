#!/usr/bin/env python3
"""Run a command and report the power that a Tasmota plug shows meanwhile, for the board behind the plug."""

import argparse
import contextlib
import json
import statistics
import subprocess
import sys
import threading
import urllib.request

MAINS_VOLTS = ((100, 132), (207, 253))
FEWEST_SAMPLES = 3


def read_plug(plug: str) -> tuple[float, float]:
    """Return the plug's watts and volts. This Tasmota command only reads."""
    with urllib.request.urlopen(f"http://{plug}/cm?cmnd=Status%208", timeout=4) as answer:
        energy = json.load(answer)["StatusSNS"]["ENERGY"]
    return float(energy["Power"]), float(energy["Voltage"])


def watch(plug: str, every: float, samples: list[tuple[float, float]], done: threading.Event) -> None:
    """Add a sample at each interval until *done*; a lost answer only lowers the count."""
    while not done.wait(every):
        try:
            samples.append(read_plug(plug))
        except OSError:
            continue


def main() -> int:
    """Return the command's exit code, or 1 when the plug gave too few samples."""
    parser = argparse.ArgumentParser(description=__doc__, epilog="example: %(prog)s 192.0.2.10 -- ssh board sleep 20")
    parser.add_argument("plug", help="the plug's address")
    parser.add_argument("--settle", type=float, default=5, help="seconds to leave out at the start")
    parser.add_argument("--every", type=float, default=1, help="seconds between two samples")
    parser.add_argument("command", nargs="+", help="what to run, after --")
    args = parser.parse_args()

    samples: list[tuple[float, float]] = []
    done = threading.Event()
    watcher = threading.Thread(target=watch, args=(args.plug, args.every, samples, done))
    with subprocess.Popen(args.command) as process:
        with contextlib.suppress(subprocess.TimeoutExpired):
            process.wait(timeout=args.settle)
        watcher.start()
        status = process.wait()
    done.set()
    watcher.join()
    if len(samples) < FEWEST_SAMPLES:
        print(f"{len(samples)} samples: check the plug's address, or run a longer command", file=sys.stderr)
        return status or 1
    watts = [sample[0] for sample in samples]
    volts = statistics.median(sample[1] for sample in samples)
    print(f"{statistics.mean(watts):.1f} W ({min(watts):g} to {max(watts):g}, {len(watts)} samples, {volts:g} V)")
    if not any(low <= volts <= high for low, high in MAINS_VOLTS):
        print(f"No mains has {volts:g} V: calibrate the plug first, its watts may be off too", file=sys.stderr)
    return status


if __name__ == "__main__":
    sys.exit(main())
