#!/usr/bin/env python3
"""gpu_hand_results.py collects what a hand run found in every package format, and refuses results that prove less."""

import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
SCRIPT = ROOT / "scripts/linux/gpu_hand_results.py"
LINUX = ("tar", "deb", "appimage")
VALID = {
    "schema_version": 2,
    "variant": "linux-nvidia-x64",
    "webcam_execution_provider": "cuda",
    "text_requested_provider": "cuda",
    "text_execution_provider": "cuda",
    "text_gpu_refusal": "",
    "agent_model": "qwen3_0_6b-cpu",
    "agent_execution_provider": "cuda",
}


class HandResultsTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)

    @staticmethod
    def script(operation, path, variant, script=SCRIPT, **env):
        return subprocess.run(
            [sys.executable, "-I", str(script), operation, str(path), "--variant", variant],
            capture_output=True, text=True, check=False, env=os.environ | env,
        )

    def evidence(self, name, formats, webcam, gpu_answer, cpu_answer="defg", provider="cuda", refused="", no_webcam="", schema_answer="7", agent=None):
        """What the app writes for each format: its webcam session, and a CPU decode only after a refused GPU one."""
        root = self.root / name
        for fmt in formats:
            (root / fmt).mkdir(parents=True)
            if fmt != no_webcam:
                (root / fmt / "webcam.json").write_text(json.dumps({"backend": "ort", "execution_provider": webcam}), encoding="utf-8")
            answer = None if fmt == refused else gpu_answer
            error = None if answer else "providerUnavailable: no route"
            gpu = {"provider": provider, "answer": answer, "schema_answer": schema_answer if answer else None, "error": error}
            (root / fmt / "text-gpu.json").write_text(json.dumps(gpu), encoding="utf-8")
            if (answer, schema_answer) != ("defg", "7") and cpu_answer is not None:
                cpu = {"provider": "cpu", "answer": cpu_answer, "schema_answer": "7", "error": None}
                (root / fmt / "text-cpu.json").write_text(json.dumps(cpu), encoding="utf-8")
            acted = {
                "provider": "cpu" if provider == "migraphx" else provider,
                "model": "qwen3_0_6b-dml" if provider == "dml" else "qwen3_0_6b-cpu",
                "tool_call": 'get_weather {"city":"Paris"}',
                "acts": ["set_detection_threshold"],
                "threshold": 0.4,
                "error": None,
            }
            (root / fmt / "agent.json").write_text(json.dumps(acted | (agent or {})), encoding="utf-8")
        return root

    def test_collected_results_pass_the_receipt_check(self):
        for label, (root, variant, decoded) in {
            "a CUDA decode": (self.evidence("cuda", LINUX, "cuda", "defg"), "linux-nvidia-x64", "cuda"),
            "MIGraphX refused, the CPU decodes": (
                self.evidence("amd", LINUX, "migraphx", None, provider="migraphx"), "linux-amd-x64", "cpu"),
            "DirectML on both payloads": (
                self.evidence("dml", ("msi", "msix"), "directml", "defg", provider="dml"), "windows-amd-x64", "dml"),
        }.items():
            with self.subTest(label):
                result = self.script("collect", root, variant)
                self.assertEqual(result.returncode, 0, result.stderr)
                data = json.loads((root / "results.json").read_text(encoding="utf-8"))
                self.assertEqual(data["text_execution_provider"], decoded)
                self.assertEqual(bool(data["text_gpu_refusal"]), decoded == "cpu")
                checked = self.script("check", root / "results.json", variant)
                self.assertEqual(checked.returncode, 0, checked.stderr)
                self.assertNotEqual(self.script("collect", root, variant).returncode, 0, "results.json was overwritten")

    def test_a_webcam_off_the_gpu_or_a_failed_decode_is_refused(self):
        for label, (root, variant) in {
            "a webcam session on the CPU": (self.evidence("cpu-webcam", LINUX, "cpu", "defg"), "linux-nvidia-x64"),
            "no decode at all": (self.evidence("no-decode", LINUX, "cuda", None, cpu_answer="xxxx"), "linux-nvidia-x64"),
            "an NVIDIA package that decodes on the CPU": (self.evidence("cpu-text", LINUX, "cuda", None), "linux-nvidia-x64"),
            "an NVIDIA package that leaves the schema": (self.evidence("off-schema", LINUX, "cuda", "defg", schema_answer="h"), "linux-nvidia-x64"),
            "a DirectML package that decodes on the CPU": (
                self.evidence("cpu-dml", ("msi", "msix"), "directml", None, provider="dml"), "windows-amd-x64"),
            "no CPU decode after a refusal": (self.evidence("no-cpu", LINUX, "cuda", None, cpu_answer=None), "linux-nvidia-x64"),
            "formats on different providers": (self.evidence("mixed", LINUX, "cuda", "defg", refused="deb"), "linux-nvidia-x64"),
            "a format without its webcam result": (self.evidence("missing", LINUX, "cuda", "defg", no_webcam="appimage"), "linux-nvidia-x64"),
            "another variant's provider": (self.evidence("other", LINUX, "cuda", "defg"), "linux-amd-x64"),
            "an agent on the CPU": (self.evidence("cpu-agent", LINUX, "cuda", "defg", agent={"provider": "cpu"}), "linux-nvidia-x64"),
            "the DirectML export on CUDA": (self.evidence("dml-agent", LINUX, "cuda", "defg", agent={"model": "qwen3_0_6b-dml"}), "linux-nvidia-x64"),
            "a wrong tool": (self.evidence("wrong-tool", LINUX, "cuda", "defg", agent={"tool_call": "set_thermostat {}"}), "linux-nvidia-x64"),
            "an agent that did not act": (self.evidence("no-act", LINUX, "cuda", "defg", agent={"acts": []}), "linux-nvidia-x64"),
            "an act that changed nothing": (self.evidence("no-change", LINUX, "cuda", "defg", agent={"threshold": 0.25}), "linux-nvidia-x64"),
            "an agent that failed": (self.evidence("agent-error", LINUX, "cuda", "defg", agent={"error": "aborted"}), "linux-nvidia-x64"),
            "an unknown variant": (self.evidence("unknown", LINUX, "cuda", "defg"), "linux-nvidia-x86"),
        }.items():
            with self.subTest(label):
                result = self.script("collect", root, variant)
                self.assertEqual(result.returncode, 1, result.stdout)
                self.assertFalse((root / "results.json").exists())

    def test_the_check_refuses_results_that_prove_less(self):
        results = self.root / "results.json"
        for label, changes, accepted in (
            ("a GPU decode", {}, True),
            ("a webcam session on the CPU", {"webcam_execution_provider": "cpu"}, False),
            ("another variant's results", {"variant": "linux-amd-x64"}, False),
            ("a CPU decode of an NVIDIA package", {"text_execution_provider": "cpu", "text_gpu_refusal": "no library"}, False),
            ("a GPU decode with a refusal", {"text_gpu_refusal": "no library"}, False),
            ("a decode on another provider", {"text_execution_provider": "dml"}, False),
            ("another requested provider", {"text_requested_provider": "dml"}, False),
            ("the schema without an agent", {"schema_version": 1}, False),
            ("an agent on the CPU", {"agent_execution_provider": "cpu"}, False),
            ("another agent model", {"agent_model": "qwen3_0_6b-dml"}, False),
            ("an extra field", {"note": "x"}, False),
        ):
            with self.subTest(label):
                results.write_text(json.dumps(VALID | changes), encoding="utf-8")
                result = self.script("check", results, "linux-nvidia-x64")
                self.assertEqual(result.returncode, 0 if accepted else 1, result.stderr)
        self.assertEqual(self.script("check", self.root / "missing.json", "linux-nvidia-x64").returncode, 1)

    def test_only_migraphx_may_decode_on_the_cpu_and_must_say_why(self):
        results = self.root / "results.json"
        amd = {"variant": "linux-amd-x64", "webcam_execution_provider": "migraphx", "text_requested_provider": "migraphx", "text_execution_provider": "cpu", "agent_execution_provider": "cpu"}
        for reason, code in (("providerUnavailable: no route", 0), (" ", 1)):
            with self.subTest(reason):
                results.write_text(json.dumps(VALID | amd | {"text_gpu_refusal": reason}), encoding="utf-8")
                result = self.script("check", results, "linux-amd-x64")
                self.assertEqual(result.returncode, code, result.stderr)

    def test_the_receipt_job_has_no_submodule_and_names_the_hub(self):
        alone = self.root / "app/scripts/linux" / SCRIPT.name
        alone.parent.mkdir(parents=True)
        shutil.copy(SCRIPT, alone)
        (self.root / "results.json").write_text(json.dumps(VALID), encoding="utf-8")
        hub = os.environ.get("ANTFRASTRUCTURE_DIR") or str(ROOT / "third_party/ANTfrastructure")
        checked = self.script("check", self.root / "results.json", "linux-nvidia-x64", alone, ANTFRASTRUCTURE_DIR=hub)
        self.assertEqual(checked.returncode, 0, checked.stderr)


if __name__ == "__main__":
    unittest.main()
