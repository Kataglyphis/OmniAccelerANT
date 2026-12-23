#!/usr/bin/env python3
"""The app's part of the hub's Windows parity check: its command line, its package and the pinned photo and lock."""

import importlib.util
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
OXIDANT = ROOT / "third_party/OxidANT"
spec = importlib.util.spec_from_file_location(
    "omni_parity", ROOT / "scripts/windows/check_gpu_detector_parity.py"
)
if spec is None or spec.loader is None:
    raise RuntimeError("cannot load GPU parity helper")
parity = importlib.util.module_from_spec(spec)
spec.loader.exec_module(parity)


class WindowsParity(unittest.TestCase):
    def test_the_packaged_app_runs_on_the_pinned_photo_and_model_lock(self) -> None:
        launched, checked = [], []
        with tempfile.TemporaryDirectory() as temp:
            # The check resolves the stage, which expands an 8.3 TEMP such as RUNNER~1.
            base = Path(temp).resolve()
            stage = base / "installed app"
            stage.mkdir()
            app = stage / "omni_accelerant.exe"
            for path in (app, stage / "onnxruntime.dll"):
                path.touch()

            def run(command: list[str], *, cwd: Path | None = None, env: dict[str, str] | None = None) -> None:
                if command[0] != str(app):
                    checked.append([Path(command[2]).name, *command[3:]])
                    return
                output, repeat, profile = map(Path, command[3:])
                launched.append([*command[1:3], output.name, repeat.name, profile.name, (env or {}).get("KATAGLYPHIS_ONNX_BACKEND")])
                for written in (output, repeat, profile.with_name(f"{profile.name}_0.json")):
                    written.touch()

            parity.shared.check_package(parity.PRODUCT, stage, "cuda", "0", ROOT, base, run)
        photo = OXIDANT / "crates/inference/tests/fixtures/two_cats.jpg"
        self.assertEqual(launched, [
            ["--onnx-profile-image", str(photo), f"{label}.json", f"{label}-repeat.json", f"{label}-profile", "ort"]
            for label in ("cpu", "gpu1", "gpu2")
        ])
        lock = OXIDANT / "resources/models/models.lock"
        self.assertEqual(checked[0][0], "verify_locked_files.py")
        self.assertEqual(checked[0][-2:], ["--lock", str(lock)])


if __name__ == "__main__":
    unittest.main()
