#!/usr/bin/env python3
"""Check CPU/GPU detector parity for an extracted Omni package on Windows; the check is the hub's."""

from __future__ import annotations

import importlib
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO / "third_party/ANTfrastructure/shared/python"))

# ty resolves no import through the path above, so a static import fails the strict Python lane.
shared = importlib.import_module("check_detector_parity")


def detector_command(executable: Path, photo: Path, output: Path, repeat: Path, profile: Path) -> list[str]:
    """The packaged app's detector run without a window."""
    return [str(executable), "--onnx-profile-image", str(photo), str(output), str(repeat), str(profile)]


PRODUCT = shared.Product(
    name="omni",
    executable="omni_accelerant.exe",
    command=detector_command,
    oxidant="third_party/OxidANT",
    environment={"KATAGLYPHIS_ONNX_BACKEND": "ort"},
)

if __name__ == "__main__":
    raise SystemExit(shared.main(PRODUCT, REPO))
