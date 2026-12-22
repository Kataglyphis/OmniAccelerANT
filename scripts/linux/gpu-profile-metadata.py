#!/usr/bin/env python3
"""Bind each Omni GPU candidate upload, and a card run's evidence for it, to the current tuple and run."""

import argparse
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
EVIDENCE = metadata.Contract(
    names=CANDIDATE.names,
    values={
        "profile_artifact_id": "GPU_PROFILE_ARTIFACT_ID",
        "profile_artifact_digest": "GPU_PROFILE_ARTIFACT_DIGEST",
        "receipt_sha256": "GPU_PROFILE_RECEIPT_SHA256",
    },
)


def require_same_upload(evidence, candidate):
    """Refuse evidence that was made for another candidate upload."""
    for key in ("artifact_id", "artifact_digest", "files"):
        left, right = evidence[key], candidate[key]
        if key == "artifact_digest":
            left, right = left.removeprefix("sha256:"), right.removeprefix("sha256:")
        if left != right:
            raise ValueError(f"the evidence names another candidate {key}")


def main():
    """Run a step for the candidate, or for its evidence, which only counts beside a candidate resolved on its own."""
    if sys.argv[1:2] not in (["evidence"], ["resolve-evidence"]):
        return metadata.main(CANDIDATE)
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=("evidence", "resolve-evidence"))
    parser.add_argument("path", type=Path)
    parser.add_argument("--candidate-metadata", type=Path)
    args = parser.parse_args()
    if args.mode == "evidence":
        metadata.execute("create", args.path, EVIDENCE)
        return 0
    if args.candidate_metadata is None:
        parser.error("resolve-evidence needs --candidate-metadata")
    run = metadata.identity()
    require_same_upload(
        metadata.validate(metadata.read(args.path), run, EVIDENCE),
        metadata.validate(metadata.read(args.candidate_metadata), run, CANDIDATE),
    )
    metadata.execute("resolve", args.path, EVIDENCE)
    return 0


if __name__ == "__main__":
    sys.exit(main())
