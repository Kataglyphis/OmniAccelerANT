#!/usr/bin/env python3
"""Bind each Omni GPU candidate upload to the current tuple and run."""

import importlib
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "third_party/ANTfrastructure/shared/python"))
metadata = importlib.import_module("gpu_artifact_metadata")

CANDIDATE = metadata.Contract(
    names=(
        "omni-accelerant-{vendor}-linux-{arch}.tar.gz",
        "omni-accelerant-{vendor}_*_{deb}.deb",
        "omni-accelerant-{vendor}-*-{machine}.AppImage",
    )
)

if __name__ == "__main__":
    sys.exit(metadata.main(CANDIDATE))
