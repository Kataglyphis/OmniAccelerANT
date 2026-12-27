#!/usr/bin/env python3
"""Collect and check a GPU hand run's webcam, text and agent results, filed beside its receipt. See third_party/ANTfrastructure/docs/gpu-hand-receipts.md#what-a-repository-names"""

import argparse
import importlib
import json
import os
import sys
from pathlib import Path

HUB = Path(os.environ.get("ANTFRASTRUCTURE_DIR") or Path(__file__).resolve().parents[2] / "third_party/ANTfrastructure")
sys.path.insert(0, str(HUB / "shared/python"))
receipt = importlib.import_module("gpu_artifact_receipt")
gpu_variants = importlib.import_module("gpu_variants")

ANSWERS = ("defg", "7")  # the tiny model's own answer, and the only one its schema allows
# What --agent-check must report: the call and the act of lib/src/boot/agent_self_check.dart.
AGENT = {
    "tool_call": 'get_weather {"city":"Paris"}',
    "acts": ["set_detection_threshold"],
    "threshold": 0.4,
    "error": None,
}
KEYS = {
    "schema_version",
    "variant",
    "webcam_execution_provider",
    "text_requested_provider",
    "text_execution_provider",
    "text_gpu_refusal",
    "agent_model",
    "agent_execution_provider",
}
MAX_BYTES = 16384
MAX_REFUSAL = 1000


def providers(variant: str) -> tuple[str, str]:
    """What the webcam session must report, and what the decode asks GenAI for first."""
    provider = gpu_variants.variant(variant).provider
    # GenAI has its own word for DirectML. Only MIGraphX, unproven on a card, may still be refused.
    return provider, {"directml": "dml"}.get(provider, provider)


def formats(variant: str) -> tuple[str, ...]:
    return ("msi", "msix") if gpu_variants.variant(variant).platform == "windows" else ("tar", "deb", "appimage")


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


def agent_run(requested: str) -> dict:
    """The catalog's Qwen3 and the provider it must act on: the GPU, but the CPU for MIGraphX, which compiles it anew for each token."""
    return {
        "agent_model": "qwen3_0_6b-dml" if requested == "dml" else "qwen3_0_6b-cpu",
        "agent_execution_provider": "cpu" if requested == "migraphx" else requested,
    }


def check_agent(directory: Path, requested: str) -> None:
    """The downloaded model called the right tool and its agent acted, both on the provider the variant names."""
    report = read_json(directory / "agent.json")
    run = agent_run(requested)
    expected = {"provider": run["agent_execution_provider"], "model": run["agent_model"], **AGENT}
    if report != expected:
        wrong = {key: report.get(key) for key in expected if report.get(key) != expected[key]}
        raise ValueError(f"{directory.name}: the agent check reports {wrong or sorted(report)}")


def collect(evidence: Path, variant: str) -> dict:
    """One result per variant; every format must report the expected webcam provider and the same decode provider."""
    webcam, requested = providers(variant)
    outcomes = []
    for name in formats(variant):
        ran = read_json(evidence / name / "webcam.json")
        if (ran.get("backend"), ran.get("execution_provider")) != ("ort", webcam):
            raise ValueError(f"{name}: the webcam session ran {ran.get('backend')} on {ran.get('execution_provider')}, not ort on {webcam}")
        outcomes.append(text_outcome(evidence / name, requested))
        check_agent(evidence / name, requested)
    if len({provider for provider, _ in outcomes}) != 1:
        raise ValueError("the formats decoded on different providers")
    provider, refusal = outcomes[0]
    return {
        "schema_version": 2,
        "variant": variant,
        "webcam_execution_provider": webcam,
        "text_requested_provider": requested,
        "text_execution_provider": provider,
        "text_gpu_refusal": refusal,
        **agent_run(requested),
    }


def validate(path: Path, variant: str) -> dict:
    """Refuse results filed under another variant, a webcam session off its GPU, or a CPU decode without its reason or where the GPU one works."""
    return validate_data(read_json(path), variant)


def validate_data(data: dict, variant: str) -> dict:
    webcam, requested = providers(variant)
    if set(data) != KEYS or type(data["schema_version"]) is not int or data["schema_version"] != 2:
        raise ValueError("invalid results schema")
    expected = {
        "variant": variant,
        "webcam_execution_provider": webcam,
        "text_requested_provider": requested,
        **agent_run(requested),
    }
    wrong = sorted(key for key, value in expected.items() if data[key] != value)
    if wrong:
        raise ValueError("results do not match " + ", ".join(wrong))
    refusal = data["text_gpu_refusal"]
    if not isinstance(refusal, str) or len(refusal) > MAX_REFUSAL:
        raise ValueError("invalid text refusal")
    if data["text_execution_provider"] == requested:
        if refusal:
            raise ValueError("a GPU decode carries a refusal")
    elif data["text_execution_provider"] != "cpu" or not refusal.strip():
        raise ValueError("a CPU decode must name why the GPU one failed")
    elif requested != "migraphx":
        raise ValueError(f"the package can run its text on {requested}, yet it ran on the CPU: {refusal}")
    return data


def write(evidence: Path, variant: str) -> dict:
    """Collect into evidence/results.json, which the hand command files with the receipt; never overwrites."""
    data = validate_data(collect(evidence, variant), variant)
    with (evidence / "results.json").open("x", encoding="utf-8", newline="\n") as stream:
        json.dump(data, stream, indent=2, sort_keys=True)
        stream.write("\n")
    return data


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("operation", choices=("collect", "check"))
    parser.add_argument("path", type=Path, help="collect: the evidence directory; check: the results file")
    parser.add_argument("--variant", required=True, help="PLATFORM-VENDOR-ARCH, such as linux-nvidia-x64")
    args = parser.parse_args()
    try:
        if args.operation == "collect":
            data = write(args.path, args.variant)
        else:
            data = validate(args.path, args.variant)
    except (OSError, KeyError, TypeError, ValueError) as exc:
        print(f"GPU hand results: {exc}", file=sys.stderr)
        return 1
    print(f"webcam ort on {data['webcam_execution_provider']}; text on {data['text_execution_provider']}; {data['agent_model']} acts on {data['agent_execution_provider']}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
