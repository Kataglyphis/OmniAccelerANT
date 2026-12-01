#!/usr/bin/env python3
"""Pick the newest gpu-receipt.yml run the repository owner dispatched; name every run it ignores."""

import argparse
import json
import os
import sys
from pathlib import Path

MAX_BYTES = 1048576


def validate(runs: list) -> None:
    """Raise unless every run has positive integer ids, string logins and a unique run id."""
    for run in runs:
        for key in ("run_id", "artifact_id"):
            if type(run.get(key)) is not int or run[key] <= 0:
                raise ValueError(f"invalid {key}")
        for key in ("actor", "triggering_actor"):
            if not isinstance(run.get(key), str):
                raise TypeError(f"invalid {key}")
    if len({run["run_id"] for run in runs}) != len(runs):
        raise ValueError("a run is listed twice")


def is_owner(run: dict, owner: str) -> bool:
    """A rerun by the owner keeps the original dispatcher's inputs, so both logins must be the owner's."""
    return run["actor"].casefold() == owner.casefold() and run["triggering_actor"].casefold() == owner.casefold()


def why_ignored(run: dict, owner: str) -> str:
    """One log line for a run that does not promote."""
    if is_owner(run, owner):
        return f"run {run['run_id']}: an older owner receipt"
    return f"run {run['run_id']}: dispatched by {run['actor']}, triggered by {run['triggering_actor']}, not {owner}"


def pick(runs: list, owner: str) -> tuple[dict, list[str]]:
    """Return the owner's newest run and one line per ignored run, or raise when the owner filed none."""
    if not owner:
        raise ValueError("no repository owner given")
    validate(runs)
    owned = [run for run in runs if is_owner(run, owner)]
    chosen = max(owned, key=lambda run: run["run_id"]) if owned else None
    ordered = sorted(runs, key=lambda run: run["run_id"], reverse=True)
    ignored = [why_ignored(run, owner) for run in ordered if run is not chosen]
    if chosen is None:
        raise ValueError(f"no receipt filed by {owner}" + "".join(f"; ignored {line}" for line in ignored))
    return chosen, ignored


def main() -> int:
    """Print the choice and, inside a job, write run-id and artifact-id to GITHUB_OUTPUT."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("runs", type=Path, help="JSON list of {run_id, artifact_id, actor, triggering_actor}")
    parser.add_argument("--owner", required=True)
    args = parser.parse_args()
    try:
        if args.runs.stat().st_size > MAX_BYTES:
            raise ValueError("run list is too large")
        runs = json.loads(args.runs.read_text(encoding="utf-8"))
        if not isinstance(runs, list) or not all(isinstance(run, dict) for run in runs):
            raise TypeError("run list is not a list of objects")
        chosen, ignored = pick(runs, args.owner)
    except (OSError, TypeError, ValueError) as exc:
        print(f"GPU hand receipt: {exc}", file=sys.stderr)
        return 1
    for line in ignored:
        print(f"Ignored {line}")
    print(f"Using run {chosen['run_id']}, artifact {chosen['artifact_id']}, filed by {chosen['actor']}")
    if "GITHUB_OUTPUT" in os.environ:
        with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as stream:
            stream.write(f"run-id={chosen['run_id']}\nartifact-id={chosen['artifact_id']}\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
