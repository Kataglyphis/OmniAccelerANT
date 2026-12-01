#!/usr/bin/env python3
"""Dry-run release.yml's GPU promotion with fake packages and receipts: a receipted package stages, others are refused."""

import hashlib
import json
import os
import platform
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
SHARED = ROOT / "third_party/ANTfrastructure/shared/python"
HAND = ROOT / "scripts/linux/check-gpu-hand-receipt.py"
PICK = ROOT / "scripts/linux/pick-gpu-hand-receipt.py"
WORKFLOWS = ROOT / ".github/workflows"
REPOSITORY = "Kataglyphis/OmniAccelerANT"
SHA = "a" * 40
RUN = "123"
ARTIFACT = "456"
LINUX = (
    "omni-accelerant-nvidia-linux-x64.tar.gz",
    "omni-accelerant-nvidia_2.0.0_amd64.deb",
    "omni-accelerant-nvidia-2.0.0-x86_64.AppImage",
)
WINDOWS = (
    "omni-accelerant-2.0.0-windows-x64-amd.msi",
    "omni-accelerant-2.0.0-windows-x64-amd.msix",
    "omni-accelerant-2.0.0-windows-x64-amd-testcert.cer",
)


def run(*args, env=None, cwd=None):
    return subprocess.run(
        [str(arg) for arg in args],
        capture_output=True,
        text=True,
        check=False,
        env=env,
        cwd=cwd,
    )


class Candidate:
    """One fake upload: its package directory, raw archive and digest."""

    def __init__(self, root: Path, platform_name: str, vendor: str, names, salt=b""):
        self.platform, self.vendor, self.names = platform_name, vendor, sorted(names)
        self.packages = root / "packages"
        self.packages.mkdir(parents=True)
        for name in names:
            (self.packages / name).write_bytes(name.encode() + salt)
        self.archive = root / "archive.zip"
        with zipfile.ZipFile(self.archive, "w") as archive:
            for name in names:
                archive.write(self.packages / name, name)
        self.digest = hashlib.sha256(self.archive.read_bytes()).hexdigest()

    def identity(self, attempt="1", digest=None):
        args = ["--repository", REPOSITORY, "--revision", SHA, "--run-id", RUN]
        args += ["--run-attempt", attempt, "--artifact-id", ARTIFACT]
        args += ["--artifact-digest", digest or self.digest, "--platform", self.platform]
        args += ["--arch", "x64", "--vendor", self.vendor]
        return args + [part for name in self.names for part in ("--file", name)]

    def receipt(self, path: Path, check: str, attempt="1", directory=None):
        result = run(
            sys.executable, "-I", SHARED / "gpu_artifact_receipt.py", "create",
            "--directory", directory or self.packages, "--receipt", path,
            "--check", check, *self.identity(attempt),
        )
        assert result.returncode == 0, result.stderr
        return path


class PromotionDryRunTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)

    def candidate(self, name, platform_name, vendor, names, salt=b""):
        return Candidate(self.root / name, platform_name, vendor, names, salt)

    def env(self, output: Path):
        env = dict(os.environ, GITHUB_REPOSITORY=REPOSITORY, GITHUB_SHA=SHA)
        env.update(GITHUB_RUN_ID=RUN, GITHUB_RUN_ATTEMPT="1", GITHUB_OUTPUT=str(output))
        return env

    def resolve(self, candidate, producer, layout):
        output = self.root / f"resolve-{candidate.platform}.out"
        result = run(
            sys.executable, "-I", SHARED / "resolve_gpu_producer_receipt.py", producer,
            "--platform", candidate.platform, "--vendor", candidate.vendor, "--arch", "x64",
            "--artifact-id", ARTIFACT, "--artifact-digest", "sha256:" + candidate.digest,
            "--package-layout", layout, env=self.env(output),
        )
        return result, output

    def stage(self, candidate, clean, gpu, output, attempt="1"):
        return run(
            sys.executable, "-I", SHARED / "stage_gpu_artifact.py",
            "--archive", candidate.archive, "--clean-receipt", clean, "--gpu-receipt", gpu,
            "--output", output, "--max-uncompressed-bytes", "1048576",
            "--max-compression-ratio", "1000", *candidate.identity(attempt),
        )

    def hand(self, receipt, tuple_name, run_id=RUN):
        return run(
            sys.executable, "-I", HAND, receipt, "--tuple", tuple_name,
            "--run-id", run_id, "--repository", REPOSITORY,
        )

    def promote(self, candidate, layout, tuple_name):
        producer = candidate.receipt(self.root / f"{tuple_name}-producer.json", "producer-verified")
        clean = candidate.receipt(self.root / f"{tuple_name}-clean.json", "clean-host-inference")
        gpu = candidate.receipt(self.root / f"{tuple_name}-gpu.json", "gpu-model-inference")
        result, output = self.resolve(candidate, producer, layout)
        self.assertEqual(result.returncode, 0, result.stderr)
        listed = output.read_text(encoding="utf-8")
        for name in candidate.names:
            self.assertIn(f"\n{name}\n", listed)
        hand = self.hand(gpu, tuple_name)
        self.assertEqual((hand.returncode, hand.stdout), (0, "1\n"), hand.stderr)
        staged = self.root / f"{tuple_name}-staged"
        result = self.stage(candidate, clean, gpu, staged)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(sorted(path.name for path in staged.iterdir()), candidate.names)
        for name in candidate.names:
            self.assertEqual((staged / name).read_bytes(), (candidate.packages / name).read_bytes())
        return clean, gpu

    def test_receipted_linux_and_windows_packages_are_promoted(self):
        self.promote(self.candidate("linux", "linux", "nvidia", LINUX), "", "linux-nvidia-x64")
        self.promote(self.candidate("windows", "windows", "amd", WINDOWS), "installers", "windows-amd-x64")

    def test_a_package_without_a_matching_receipt_is_refused(self):
        candidate = self.candidate("linux", "linux", "nvidia", LINUX)
        clean, gpu = self.promote(candidate, "", "linux-nvidia-x64")
        other = self.candidate("other", "linux", "nvidia", LINUX, salt=b"changed")
        foreign = other.receipt(self.root / "other-gpu.json", "gpu-model-inference")
        cases = {
            "no hand receipt": (clean, self.root / "missing.json", "1"),
            "a clean receipt in the GPU slot": (clean, clean, "1"),
            "a GPU receipt for other bytes": (clean, foreign, "1"),
            "a later attempt": (clean, gpu, "2"),
        }
        for label, (clean_path, gpu_path, attempt) in cases.items():
            with self.subTest(label):
                result = self.stage(candidate, clean_path, gpu_path, self.root / re.sub(r"\W", "-", label), attempt)
                self.assertNotEqual(result.returncode, 0)
        with zipfile.ZipFile(candidate.archive, "a") as archive:
            archive.writestr("extra", b"x")
        result = self.stage(candidate, clean, gpu, self.root / "changed-archive")
        self.assertNotEqual(result.returncode, 0)

    def test_hand_receipts_are_filed_only_under_their_run_and_tuple(self):
        candidate = self.candidate("linux", "linux", "nvidia", LINUX)
        gpu = candidate.receipt(self.root / "gpu.json", "gpu-model-inference")
        clean = candidate.receipt(self.root / "clean.json", "clean-host-inference")
        for label, (receipt, tuple_name, run_id) in {
            "another vendor": (gpu, "linux-amd-x64", RUN),
            "another platform": (gpu, "windows-nvidia-x64", RUN),
            "another run": (gpu, "linux-nvidia-x64", "124"),
            "not a GPU check": (clean, "linux-nvidia-x64", RUN),
            "an unknown tuple": (gpu, "linux-nvidia-arm64", RUN),
            "a malformed run id": (gpu, "linux-nvidia-x64", "1\nname=x"),
        }.items():
            with self.subTest(label):
                result = self.hand(receipt, tuple_name, run_id)
                self.assertEqual(result.returncode, 1)
                self.assertEqual(result.stdout, "")

    @unittest.skipIf(os.name == "nt" or not shutil.which("bash"), "needs a POSIX bash")
    def test_linux_receipt_profile_binds_the_profiled_bytes(self):
        if platform.machine().lower() not in ("x86_64", "amd64"):
            self.skipTest("the fake Linux packages are x64")
        arch = "x64"
        tree = self.root / "tree"
        scripts = tree / "scripts/linux"
        (scripts / "lib").mkdir(parents=True)
        shutil.copy(ROOT / "scripts/linux/gpu-receipt-profile.sh", scripts)
        shutil.copy(ROOT / "scripts/linux/lib/gpu-script-common.sh", scripts / "lib")
        shutil.copytree(SHARED, tree / "third_party/ANTfrastructure/shared/python")
        (scripts / "preflight-profile-packages.py").write_text("raise SystemExit(0)\n", encoding="utf-8")
        (scripts / "profile-gpu-packages.sh").write_text(
            'mkdir -- "$PROFILE_EVIDENCE_DIR" && echo "$2 $3 $4" > "$PROFILE_EVIDENCE_DIR/profile.txt"\n',
            encoding="utf-8",
        )
        names = list(LINUX)
        candidate = Candidate(self.root / "candidate", "linux", "nvidia", names)
        work = self.root / "work"
        (work / "archive").mkdir(parents=True)
        (work / "clean").mkdir()
        shutil.copy(candidate.archive, work / "archive")
        candidate.receipt(work / "clean/omni-clean-receipt.json", "clean-host-inference")
        env = dict(os.environ, GPU_REPOSITORY=REPOSITORY, GPU_REVISION=SHA, GPU_RUN_ID=RUN)
        env.update(GPU_RUN_ATTEMPT="1", GPU_ARTIFACT_ID=ARTIFACT, GPU_ARTIFACT_DIGEST=candidate.digest)
        env.update(GPU_ARTIFACT_FILES="\n".join(names))
        script = scripts / "gpu-receipt-profile.sh"
        result = run("bash", script.as_posix(), work.as_posix(), "nvidia", arch, "cuda", env=env)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        receipt = work / "evidence/receipt.json"
        self.assertEqual((work / "evidence/profile.txt").read_text(encoding="utf-8").split(), ["nvidia", arch, "cuda"])
        hand = self.hand(receipt, "linux-nvidia-x64")
        self.assertEqual(hand.returncode, 0, hand.stderr)
        staged = self.stage(candidate, work / "clean/omni-clean-receipt.json", receipt, self.root / "staged")
        self.assertEqual(staged.returncode, 0, staged.stderr)
        tampered = Path(shutil.copytree(work, self.root / "tampered"))
        shutil.rmtree(tampered / "evidence")
        (tampered / "clean/omni-clean-receipt.json").write_text("{}", encoding="utf-8")
        result = run("bash", script.as_posix(), tampered.as_posix(), "nvidia", arch, "cuda", env=env)
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse((tampered / "evidence/receipt.json").exists())


class OwnerReceiptTests(unittest.TestCase):
    """gpu-promote counts only a receipt run the repository owner both dispatched and triggered."""

    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)

    def pick(self, runs, owner="Kataglyphis"):
        path = self.root / "runs.json"
        path.write_text(json.dumps(runs), encoding="utf-8")
        output = self.root / "output"
        output.write_text("", encoding="utf-8")
        result = run(sys.executable, "-I", PICK, path, "--owner", owner, env=dict(os.environ, GITHUB_OUTPUT=str(output)))
        return result, output.read_text(encoding="utf-8")

    @staticmethod
    def filed(run_id, actor, triggering=None):
        return {"run_id": run_id, "artifact_id": run_id * 10, "actor": actor, "triggering_actor": triggering or actor}

    def test_the_newest_owner_receipt_wins_and_every_other_is_named(self):
        runs = [
            self.filed(7, "Kataglyphis"),
            self.filed(9, "someone-else"),
            self.filed(8, "kataglyphis"),
            self.filed(5, "Kataglyphis"),
        ]
        result, output = self.pick(runs)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(output, "run-id=8\nartifact-id=80\n")
        self.assertIn("Ignored run 9: dispatched by someone-else, triggered by someone-else, not Kataglyphis", result.stdout)
        for older in (7, 5):
            self.assertIn(f"Ignored run {older}: an older owner receipt", result.stdout)

    def test_a_receipt_from_another_actor_is_refused(self):
        for label, runs in {
            "another dispatcher": [self.filed(9, "someone-else")],
            "the owner rerunning another dispatch": [self.filed(9, "someone-else", "Kataglyphis")],
            "another actor rerunning the owner's dispatch": [self.filed(9, "Kataglyphis", "someone-else")],
            "a bot": [self.filed(9, "github-actions[bot]")],
            "no receipt": [],
        }.items():
            with self.subTest(label):
                result, output = self.pick(runs)
                self.assertEqual(result.returncode, 1)
                self.assertEqual(output, "")
                self.assertIn("no receipt filed by Kataglyphis", result.stderr)
        result, _ = self.pick([self.filed(9, "someone-else")])
        self.assertIn("ignored run 9: dispatched by someone-else", result.stderr)

    def test_malformed_run_lists_are_refused(self):
        for label, runs in {
            "a string run id": [dict(self.filed(9, "Kataglyphis"), run_id="9")],
            "a boolean artifact id": [dict(self.filed(9, "Kataglyphis"), artifact_id=True)],
            "a missing actor": [{"run_id": 9, "artifact_id": 90, "triggering_actor": "Kataglyphis"}],
            "a run listed twice": [self.filed(9, "Kataglyphis"), self.filed(9, "Kataglyphis")],
            "not a list": {"run_id": 9},
        }.items():
            with self.subTest(label):
                result, output = self.pick(runs)
                self.assertEqual((result.returncode, output), (1, ""))
        result, _ = self.pick([self.filed(9, "")], owner="")
        self.assertEqual(result.returncode, 1)

    def test_promotion_reads_the_owner_and_both_actors_from_the_run(self):
        release = (WORKFLOWS / "release.yml").read_text(encoding="utf-8")
        promote = release.split("\n  gpu-promote:\n", 1)[1].split("\n  release:\n", 1)[0]
        self.assertIn("actor: run.actor?.login", promote)
        self.assertIn("triggering_actor: run.triggering_actor?.login", promote)
        self.assertIn("OWNER: ${{ github.repository_owner }}", promote)
        self.assertIn('scripts/linux/pick-gpu-hand-receipt.py "$RUNNER_TEMP/hand-runs.json" --owner "$OWNER"', promote)
        self.assertLess(promote.index("pick-gpu-hand-receipt.py"), promote.index("Download the hand receipt"))
        self.assertIn("run-id: ${{ steps.hand.outputs.run-id }}", promote)
        self.assertIn("artifact-ids: ${{ steps.hand.outputs.artifact-id }}", promote)


class WorkflowNamingTests(unittest.TestCase):
    """release.yml must ask for exactly the names the candidate workflows and the intake upload."""

    def test_promotion_reads_the_uploads_the_candidates_write(self):
        release = (WORKFLOWS / "release.yml").read_text(encoding="utf-8")
        linux = (WORKFLOWS / "linux-gpu-candidates.yml").read_text(encoding="utf-8")
        windows = (WORKFLOWS / "windows-gpu-candidates.yml").read_text(encoding="utf-8")
        intake = (WORKFLOWS / "gpu-receipt.yml").read_text(encoding="utf-8")
        scope = "${{ needs.preflight.outputs.selection }}-${{ needs.preflight.outputs.scope }}-attempt-${{ github.run_attempt }}"
        for text, platform_name in ((linux, "linux"), (windows, "windows")):
            for kind in ("producer", "clean-host"):
                upload = f"name: unverified-omni-{kind}-${{{{ matrix.vendor }}}}-{platform_name}-"
                self.assertIn(upload, text)
            self.assertNotIn("name: omni-accelerant-gpu-", text)
        self.assertIn(f"name: unverified-omni-${{{{ matrix.vendor }}}}-linux-${{{{ matrix.arch }}}}-{scope}", linux)
        self.assertIn(f"name: unverified-omni-windows-x64-${{{{ matrix.vendor }}}}-installers-{scope}", windows)
        self.assertIn('candidate="unverified-omni-$VENDOR-linux-x64-$id"', release)
        self.assertIn('candidate="unverified-omni-windows-x64-$VENDOR-installers-$id"', release)
        self.assertIn('id="all-default-attempt-$GITHUB_RUN_ATTEMPT"', release)
        self.assertIn("gpu-hand-receipt-%s-%s-%s-%s-x64", release)
        self.assertIn("name: gpu-hand-receipt-${{ inputs.run-id }}-${{ steps.receipt.outputs.run_attempt }}-${{ inputs.tuple }}", intake)
        self.assertEqual(release.count("verify-gpu: true"), 2)
        self.assertIn("environment: gpu-receipts", release)
        self.assertIn("uses: ./third_party/ANTfrastructure/.github/actions/resolve-gpu-producer", release)
        self.assertIn("uses: ./third_party/ANTfrastructure/.github/actions/stage-gpu-artifact", release)
        self.assertIn("gpu-promote]", release)
        self.assertEqual(release.count("name: omni-accelerant-gpu-"), 1)


if __name__ == "__main__":
    unittest.main()
