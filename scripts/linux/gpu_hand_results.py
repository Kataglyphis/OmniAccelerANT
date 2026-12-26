#!/usr/bin/env python3
"""Collect and check a GPU hand run's webcam and text results, filed beside its receipt (TP-W1.5)."""

import argparse
import importlib
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "third_party/ANTfrastructure/shared/python"))
receipt = importlib.import_module("gpu_artifact_receipt")

# The provider the plugin's test-pattern session must report, per tuple.
WEBCAM = {
    "linux-nvidia-x64": "cuda",
    "linux-nvidia-arm64": "cuda",
    "linux-amd-x64": "migraphx",
    "windows-nvidia-x64": "cuda",
    "windows-amd-x64": "directml",
}
# The GenAI provider the decode asks for first; only MIGraphX, unproven on a card, may still be refused.
TEXT = {
    "linux-nvidia-x64": "cuda",
    "linux-nvidia-arm64": "cuda",
    "linux-amd-x64": "migraphx",
    "windows-nvidia-x64": "cuda",
    "windows-amd-x64": "dml",
}
ANSWERS = ("defg", "7")  # the tiny model's own answer, and the only one its schema allows
KEYS = {
    "schema_version",
    "tuple",
    "webcam_execution_provider",
    "text_requested_provider",
    "text_execution_provider",
    "text_gpu_refusal",
}
MAX_BYTES = 16384
MAX_REFUSAL = 1000


def formats(tuple_name: str) -> tuple[str, ...]:
    if tuple_name not in WEBCAM:
        raise ValueError("unsupported GPU tuple")
    return ("msi", "msix") if tuple_name.startswith("windows-") else ("tar", "deb", "appimage")


def read_json(path: Path) -> dict:
    if path.stat().st_size > MAX_BYTES:
        raise ValueError(f"{path.name} is too large")
    data = json.loads(path.read_text(encoding="utf-8"), object_pairs_hook=receipt.unique_object)
    if not isinstance(data, dict):
        raise TypeError(f"{path.name} is not an object")
    return data


def answers(report: dict) -> tuple:
    return report.get("answer"), report.get("schema_answer")


def text_outcome(directory: Path, requested: str) -> tuple[str, str]:
    """The provider the decode ran on and, after a GPU failure, why it failed."""
    gpu = read_json(directory / "text-gpu.json")
    if gpu.get("provider") != requested:
        raise ValueError(f"{directory.name}: the GPU decode did not ask for {requested}")
    if answers(gpu) == ANSWERS:
        return requested, ""
    cpu = read_json(directory / "text-cpu.json")
    if cpu.get("provider") != "cpu" or answers(cpu) != ANSWERS:
        raise ValueError(f"{directory.name}: the CPU decode did not answer {ANSWERS}")
    why = gpu.get("error") or f"answered {answers(gpu)!r}"
    return "cpu", str(why)[:MAX_REFUSAL]


def collect(evidence: Path, tuple_name: str) -> dict:
    """One result per tuple; every format must report the expected webcam provider and the same decode provider."""
    names = formats(tuple_name)
    webcam, requested = WEBCAM[tuple_name], TEXT[tuple_name]
    outcomes = []
    for name in names:
        ran = read_json(evidence / name / "webcam.json")
        if (ran.get("backend"), ran.get("execution_provider")) != ("ort", webcam):
            raise ValueError(f"{name}: the webcam session ran {ran.get('backend')} on {ran.get('execution_provider')}, not ort on {webcam}")
        outcomes.append(text_outcome(evidence / name, requested))
    if len({provider for provider, _ in outcomes}) != 1:
        raise ValueError("the formats decoded on different providers")
    provider, refusal = outcomes[0]
    return {
        "schema_version": 1,
        "tuple": tuple_name,
        "webcam_execution_provider": webcam,
        "text_requested_provider": requested,
        "text_execution_provider": provider,
        "text_gpu_refusal": refusal,
    }


def validate(path: Path, tuple_name: str) -> dict:
    """Refuse results filed under another tuple, a webcam session off its GPU, or a CPU decode without its reason or where the GPU one works."""
    return validate_data(read_json(path), tuple_name)


def validate_data(data: dict, tuple_name: str) -> dict:
    formats(tuple_name)
    if set(data) != KEYS or type(data["schema_version"]) is not int or data["schema_version"] != 1:
        raise ValueError("invalid results schema")
    expected = {
        "tuple": tuple_name,
        "webcam_execution_provider": WEBCAM[tuple_name],
        "text_requested_provider": TEXT[tuple_name],
    }
    wrong = sorted(key for key, value in expected.items() if data[key] != value)
    if wrong:
        raise ValueError("results do not match " + ", ".join(wrong))
    refusal = data["text_gpu_refusal"]
    if not isinstance(refusal, str) or len(refusal) > MAX_REFUSAL:
        raise ValueError("invalid text refusal")
    if data["text_execution_provider"] == TEXT[tuple_name]:
        if refusal:
            raise ValueError("a GPU decode carries a refusal")
    elif data["text_execution_provider"] != "cpu" or not refusal.strip():
        raise ValueError("a CPU decode must name why the GPU one failed")
    elif TEXT[tuple_name] != "migraphx":
        raise ValueError(f"the package can run its text on {TEXT[tuple_name]}, yet it ran on the CPU: {refusal}")
    return data


def write(evidence: Path, tuple_name: str) -> dict:
    """Collect into evidence/results.json, which the hand receipt files beside the receipt; never overwrites."""
    data = validate_data(collect(evidence, tuple_name), tuple_name)
    with (evidence / "results.json").open("x", encoding="utf-8", newline="\n") as stream:
        json.dump(data, stream, indent=2, sort_keys=True)
        stream.write("\n")
    return data


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("operation", choices=("collect", "check"))
    parser.add_argument("path", type=Path, help="collect: the evidence directory; check: the results file")
    parser.add_argument("--tuple", required=True, dest="tuple_name")
    args = parser.parse_args()
    try:
        if args.operation == "collect":
            data = write(args.path, args.tuple_name)
        else:
            data = validate(args.path, args.tuple_name)
    except (OSError, KeyError, TypeError, ValueError) as exc:
        print(f"GPU hand results: {exc}", file=sys.stderr)
        return 1
    print(f"webcam ort on {data['webcam_execution_provider']}; text on {data['text_execution_provider']}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
