#!/usr/bin/env python3
"""The candidate preflight takes a pin only if it has everything that a GPU package needs."""

import runpy
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
PREFLIGHT = ROOT / "scripts/linux/preflight-gpu-candidate.py"
MODULE = runpy.run_path(str(PREFLIGHT))
VALIDATE = MODULE["validate"]
VALIDATE_PROFILE = MODULE["validate_profile_contract"]


class CandidatePreflightTests(unittest.TestCase):
    """Only current GPU-capable dependencies can proceed to image pulls."""

    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.write(
            "third_party/OxidANT/crates/inference/Cargo.toml",
            '[package.metadata.kataglyphis]\nort-devices = ["cuda", "migraphx"]\n',
        )
        self.write(
            "third_party/OxidANT/crates/inference/src/ort_plugin_eps.rs",
            'root_variable: "ORT_AMDGPU_EP_ROOT",',
        )
        self.write(
            "third_party/OxidANT/crates/inference/src/ort_plugin.rs",
            "const PLUGINS: &[&PluginLibrary] = &[&CUDA, &MIGRAPHX];",
        )
        self.write(
            "third_party/ANTfrastructure/linux/scripts/01-core/versions.env",
            "IMAGE_REGISTRY_PREFIX=ghcr.io/kataglyphis/kataglyphis_beschleuniger\n",
        )

    def write(self, relative, content):
        path = self.root / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(content, encoding="utf-8")

    def test_valid_capabilities(self):
        self.assertEqual(
            VALIDATE(self.root), "ghcr.io/kataglyphis/kataglyphis_beschleuniger"
        )

    def test_profile_contract_requires_the_generated_pair(self):
        self.write(
            "third_party/OxidANT/src/api/onnx.rs", "pub fn profile_detector_image("
        )
        self.write(
            "third_party/OxidANT/src/detector_profile.rs", "pub fn run( infer_rgba("
        )
        self.write(
            "third_party/OxidANT/src/frb_generated.rs",
            "FLUTTER_RUST_BRIDGE_CODEGEN_CONTENT_HASH: i32 = 1413895636;",
        )
        dart = "lib/src/rust/frb_generated.dart"
        self.write(dart, "int get rustContentHash => 1413895636;")
        VALIDATE_PROFILE(self.root)
        for contents in (
            "int get rustContentHash => 7;",
            "int get rustContentHash => 1413895636;\nint get rustContentHash => 1413895636;",
            "",
        ):
            with self.subTest(contents=contents):
                self.write(dart, contents)
                with self.assertRaisesRegex(ValueError, "not the same generated pair"):
                    VALIDATE_PROFILE(self.root)
        (self.root / "third_party/OxidANT/src/detector_profile.rs").write_text("pub fn run(", encoding="utf-8")
        with self.assertRaisesRegex(ValueError, "infer_rgba"):
            VALIDATE_PROFILE(self.root)

    def test_old_or_partial_pins_fail_closed(self):
        inference = "third_party/OxidANT/crates/inference/"
        for relative, contents, message in (
            ("Cargo.toml", '[package]\nname="old"\n', "strict CUDA and MIGraphX"),
            ("src/ort_plugin_eps.rs", "no plugin row", "ORT_AMDGPU_EP_ROOT"),
            ("src/ort_plugin.rs", "const PLUGINS: &[&PluginLibrary] = &[&MIGRAPHX];", "lacks PLUGINS.*&CUDA,"),
        ):
            with self.subTest(relative=relative):
                path = self.root / inference / relative
                original = path.read_text(encoding="utf-8")
                self.write(inference + relative, contents)
                with self.assertRaisesRegex(ValueError, message):
                    VALIDATE(self.root)
                self.write(inference + relative, original)
        (self.root / inference / "src/ort_plugin_eps.rs").unlink()
        with self.assertRaisesRegex(ValueError, "missing pinned GPU source"):
            VALIDATE(self.root)

    def test_registry_is_unique_and_fixed_to_ghcr(self):
        self.write(
            "third_party/ANTfrastructure/linux/scripts/01-core/versions.env",
            "IMAGE_REGISTRY_PREFIX=elsewhere/image\n",
        )
        with self.assertRaisesRegex(ValueError, "registry is invalid"):
            VALIDATE(self.root)


if __name__ == "__main__":
    unittest.main()
