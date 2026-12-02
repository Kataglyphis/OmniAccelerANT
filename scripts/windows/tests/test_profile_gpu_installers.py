#!/usr/bin/env python3
"""Exercise trusted installer selection and profiling without running an app."""
# suite-lane-only: 16.5 GiB free in the temp directory, more than a tmpfs /tmp holds

import importlib.util
import os
import shutil
import subprocess
import tempfile
import unittest
import zipfile
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parents[3]
SPEC = importlib.util.spec_from_file_location(
    "profile_gpu_installers", ROOT / "scripts/windows/profile_gpu_installers.py"
)
if SPEC is None or SPEC.loader is None:
    raise ImportError("cannot load installer profiler")
PROFILE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(PROFILE)


class ProfileInstallers(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.packages = self.root / "packages"
        self.packages.mkdir()
        self.stem = "omni-accelerant-1.2.3-windows-x64-amd"
        self.names = [
            self.stem + suffix for suffix in (".msi", ".msix", "-testcert.cer")
        ]
        (self.packages / self.names[0]).write_bytes(b"MSI fixture")
        (self.packages / self.names[2]).write_bytes(b"certificate")
        with zipfile.ZipFile(self.packages / self.names[1], "w") as package:
            package.writestr("resources/", b"")
            package.writestr("omni_accelerant.exe", b"MSIX fixture")

    def test_selected_vendor_names_and_measured_space(self):
        self.assertEqual(PROFILE.installer_names(self.names, "amd"), sorted(self.names))
        for vendor, names in (
            ("nvidia", self.names),
            ("amd", [name.replace("x64", "arm64") for name in self.names]),
        ):
            with self.subTest(vendor=vendor), self.assertRaises(ValueError):
                PROFILE.installer_names(names, vendor)
        archive = self.root / "candidate.zip"
        with zipfile.ZipFile(archive, "w") as output:
            for name in self.names:
                output.write(self.packages / name, name)
        names, size = PROFILE.inspect_zip(archive, self.root)
        self.assertEqual(set(names), set(self.names))
        self.assertGreater(size, 0)
        with (
            mock.patch.object(
                PROFILE.shutil,
                "disk_usage",
                return_value=mock.Mock(free=PROFILE.FLOOR + PROFILE.CUSHION),
            ),
            self.assertRaises(ValueError),
        ):
            PROFILE.inspect_zip(archive, self.root)

    def test_msi_and_msix_profile_sequentially_and_cleanup(self):
        seen = []
        evidence = self.root / "evidence"
        evidence.mkdir()

        def fake_extract(command, **_kwargs):
            target = Path(
                next(
                    value.split("=", 1)[1]
                    for value in command
                    if value.startswith("TARGETDIR=")
                )
            )
            (target / "omni_accelerant.exe").write_bytes(b"fixture")

        def fake_profile(root, device, index, output, repo):
            self.assertTrue((root / "omni_accelerant.exe").is_file())
            self.assertEqual((device, index, repo), ("directml", "2", ROOT))
            self.assertEqual(output.name, root.name)
            self.assertEqual(len(list(evidence.glob("omni-gpu-payload-*"))), 1)
            seen.append(root.name)

        def fake_checks(root, vendor, device, index, model, output, repo):
            self.assertTrue((root / "omni_accelerant.exe").is_file())
            self.assertEqual((vendor, device, index, repo), ("amd", "directml", "2", ROOT))
            self.assertTrue((model / "genai_config.json").is_file())
            seen.append("checks " + output.name)

        def fake_results(directory, vendor, repo):
            self.assertEqual((directory, vendor, repo), (evidence, "amd", ROOT))
            seen.append("results")

        with (
            mock.patch.object(PROFILE.shutil, "which", return_value="pwsh.exe"),
            mock.patch.object(PROFILE.subprocess, "check_output", return_value="100"),
            mock.patch.object(PROFILE, "run_process", side_effect=fake_extract),
            mock.patch.object(PROFILE, "run_verifier", side_effect=fake_profile),
            mock.patch.object(PROFILE, "run_app_checks", side_effect=fake_checks),
            mock.patch.object(PROFILE, "write_results", side_effect=fake_results),
            mock.patch.dict(os.environ, {"SystemRoot": str(self.root)}),
        ):
            PROFILE.profile(self.packages, "amd", "directml", "2", ROOT, evidence)
        self.assertEqual(seen, ["msi", "checks msi", "msix", "checks msix", "results"])
        self.assertEqual(list(evidence.glob("omni-gpu-payload-*")), [])

    def test_app_checks_run_the_gpu_and_fall_back_to_a_cpu_decode(self):
        stage = self.root / "payload/app"
        stage.mkdir(parents=True)
        (stage / "omni_accelerant.exe").write_bytes(b"fixture")
        output = self.root / "msi"
        output.mkdir()
        for vendor, device, provider in (("nvidia", "cuda", "cuda"), ("amd", "directml", "dml")):
            for refused in (False, True):
                calls = []

                def fake_run(command, refused=refused, provider=provider, calls=calls, **kwargs):
                    calls.append((command[1:], kwargs["env"]["KATAGLYPHIS_ORT_DEVICE"], kwargs["cwd"]))
                    if refused and command[-2] == provider:
                        raise subprocess.CalledProcessError(1, command)

                with (
                    self.subTest(vendor=vendor, refused=refused),
                    mock.patch.object(PROFILE, "run_process", side_effect=fake_run),
                    mock.patch.dict(os.environ, {"SYSTEMROOT": str(self.root)}),
                ):
                    PROFILE.run_app_checks(self.root / "payload", vendor, device, "1", Path("/m"), output, ROOT)
                expected = [
                    (["--webcam-check", str(output / "webcam.json")], device, stage),
                    (["--text-check", str(Path("/m")), provider, str(output / "text-gpu.json")], device, stage),
                ]
                if refused:
                    expected.append((["--text-check", str(Path("/m")), "cpu", str(output / "text-cpu.json")], "cpu", stage))
                self.assertEqual(calls, expected)

    def test_rejects_wrong_provider_and_index(self):
        for vendor, device, index in (
            ("amd", "cuda", "0"),
            ("nvidia", "directml", "0"),
            ("amd", "directml", "-1"),
        ):
            with (
                self.subTest(vendor=vendor, index=index),
                self.assertRaises(ValueError),
            ):
                PROFILE.profile(self.packages, vendor, device, index, ROOT, self.root)

    @unittest.skipUnless(
        os.name == "nt" and shutil.which("pwsh"),
        "builds its MSI through the Windows Installer COM object",
    )
    def test_real_msi_file_table_size_without_installation(self):
        # The hub's fixture writes a File table of 123 + 472 bytes and requires 595 from this reader as from its own.
        fixture = (
            ROOT
            / "third_party/ANTfrastructure/windows/scripts/tests"
            / "Test-WindowsInstallerPayloadFixture.ps1"
        )
        pwsh = shutil.which("pwsh")
        if pwsh is None:
            self.skipTest("pwsh left PATH after the skip check")
        result = subprocess.run(
            [
                pwsh,
                "-NoProfile",
                "-NonInteractive",
                "-File",
                str(fixture),
                "-AdditionalReader",
                str(ROOT / "scripts/windows/Get-MsiPayloadSize.ps1"),
            ],
            capture_output=True,
            text=True,
            check=False,
        )
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("Windows MSI payload fixture passed", result.stdout)


if __name__ == "__main__":
    unittest.main()
