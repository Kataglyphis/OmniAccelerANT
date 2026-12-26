#!/usr/bin/env python3
"""Check the recorded submodules support GPU candidates before pulling an image."""

import argparse
import re
import sys
import tomllib
from pathlib import Path


def require_text(path: Path, *markers: str) -> None:
    """Require what a pinned file must offer."""
    try:
        contents = path.read_text(encoding="utf-8")
    except OSError as error:
        raise ValueError(f"missing pinned GPU source {path}") from error
    for marker in markers:
        if marker not in contents:
            raise ValueError(f"pinned GPU source {path} lacks {marker}")


def validate_profile_contract(root: Path) -> None:
    """Require the paired bridge that the profile of a package starts."""
    oxidant = root / "third_party/OxidANT"
    require_text(oxidant / "src/api/onnx.rs", "pub fn profile_detector_image(")
    require_text(oxidant / "src/detector_profile.rs", "pub fn run(", "infer_rgba(")
    try:
        rust = (oxidant / "src/frb_generated.rs").read_text(encoding="utf-8")
        dart = (root / "lib/src/rust/frb_generated.dart").read_text(encoding="utf-8")
    except OSError as error:
        raise ValueError("missing paired Flutter Rust Bridge bindings") from error
    rust_hash = re.findall(
        r"FLUTTER_RUST_BRIDGE_CODEGEN_CONTENT_HASH: i32 = (-?\d+);", rust
    )
    dart_hash = re.findall(r"int get rustContentHash => (-?\d+);", dart)
    if len(rust_hash) != 1 or rust_hash != dart_hash:
        raise ValueError(
            "Rust and Dart bridge bindings are not the same generated pair"
        )


def validate(root: Path) -> str:
    """Return the pinned image repository once OxidANT has what a GPU package needs."""
    manifest = root / "third_party/OxidANT/crates/inference/Cargo.toml"
    try:
        with manifest.open("rb") as stream:
            metadata = tomllib.load(stream).get("package", {}).get("metadata", {})
        devices = metadata.get("kataglyphis", {}).get("ort-devices", [])
    except (OSError, tomllib.TOMLDecodeError, AttributeError) as error:
        raise ValueError(
            "pinned OxidANT has no readable GPU capability marker"
        ) from error
    if (
        not isinstance(devices, list)
        or not all(isinstance(value, str) for value in devices)
        or not {"cuda", "migraphx"}.issubset(devices)
    ):
        raise ValueError(
            "pinned OxidANT must advertise strict CUDA and MIGraphX selection"
        )

    oxidant = root / "third_party/OxidANT"
    require_text(oxidant / "crates/inference/src/ort_plugin_eps.rs", 'root_variable: "ORT_AMDGPU_EP_ROOT"')
    # The images' CUDA provider is a plugin too; a pin that appends it the old way builds a package no card can use.
    require_text(oxidant / "crates/inference/src/ort_plugin.rs", "PLUGINS: &[&PluginLibrary] = &[&CUDA,")
    versions = root / "third_party/ANTfrastructure/linux/scripts/01-core/versions.env"
    try:
        values = re.findall(
            r"(?m)^IMAGE_REGISTRY_PREFIX=(\S+)$", versions.read_text(encoding="utf-8")
        )
    except OSError as error:
        raise ValueError("pinned ANTfrastructure image registry is missing") from error
    if len(values) != 1 or not re.fullmatch(
        r"ghcr\.io/[a-z0-9_.-]+/[a-z0-9_.-]+", values[0]
    ):
        raise ValueError(
            "pinned ANTfrastructure image registry is invalid or ambiguous"
        )
    return values[0]


def main() -> int:
    """Print the image repository only after all pinned capabilities pass."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path.cwd())
    parser.add_argument("--profile-contract", action="store_true", help="check the paired bridge bindings instead")
    args = parser.parse_args()
    try:
        if args.profile_contract:
            validate_profile_contract(args.root)
            return 0
        repository = validate(args.root)
    except ValueError as error:
        print(f"GPU candidate preflight: {error}", file=sys.stderr)
        return 1
    print(repository)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
