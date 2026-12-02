#!/usr/bin/env python3
"""Check a hand-run gpu-model-inference receipt, and its results, name the run and GPU tuple they are filed under; prints the run attempt."""

import argparse
import importlib
import os
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "third_party/ANTfrastructure/shared/python"))
receipt = importlib.import_module("gpu_artifact_receipt")
sys.path.insert(0, str(ROOT / "scripts/linux"))
results = importlib.import_module("gpu_hand_results")

TUPLES = {
    "linux-nvidia-x64",
    "linux-amd-x64",
    "windows-nvidia-x64",
    "windows-amd-x64",
}
MAX_BYTES = 65536


def check(path: Path, tuple_name: str, run_id: str, repository: str) -> str:
    """Return the receipt's run attempt, or raise when it is filed under the wrong run or tuple."""
    if tuple_name not in TUPLES:
        raise ValueError("unsupported GPU tuple")
    if not re.fullmatch(r"[1-9][0-9]{0,19}", run_id):
        raise ValueError("invalid run id")
    if path.stat().st_size > MAX_BYTES:
        raise ValueError("receipt is too large")
    data = receipt.read_receipt(path)
    identity = data["identity"]
    receipt.validate_identity(identity)
    receipt.validate_files(list(data["files"]))
    platform, vendor, arch = tuple_name.split("-")
    expected = {
        "repository": repository,
        "run_id": run_id,
        "platform": platform,
        "vendor": vendor,
        "arch": arch,
        "check": "gpu-model-inference",
    }
    wrong = sorted(key for key, value in expected.items() if identity[key] != value)
    if wrong:
        raise ValueError("receipt does not match " + ", ".join(wrong))
    return identity["run_attempt"]


def main() -> int:
    """Print the attempt and, inside a job, write it to GITHUB_OUTPUT."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("receipt", type=Path)
    parser.add_argument("--tuple", required=True, dest="tuple_name")
    parser.add_argument("--run-id", required=True)
    parser.add_argument("--repository", required=True)
    parser.add_argument("--results", type=Path, required=True, help="the webcam and text results gpu_hand_results.py collected")
    args = parser.parse_args()
    try:
        attempt = check(args.receipt, args.tuple_name, args.run_id, args.repository)
        results.validate(args.results, args.tuple_name)
    except (OSError, KeyError, TypeError, ValueError) as exc:
        print(f"GPU hand receipt: {exc}", file=sys.stderr)
        return 1
    print(attempt)
    if "GITHUB_OUTPUT" in os.environ:
        with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as stream:
            stream.write(f"run_attempt={attempt}\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
