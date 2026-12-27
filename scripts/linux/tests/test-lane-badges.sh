#!/usr/bin/env bash
# The hub owns endpoint bytes; this pins OmniAccelerANT's labels and reusable-workflow wiring.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
python3 -I - "${root}" <<'PY'
import json
import sys
from pathlib import Path

root = Path(sys.argv[1])
sys.path.insert(0, str(root / "third_party/ANTfrastructure/linux/scripts"))
import verify_workflow_conventions as V

expected = {
    "linux-arm64": "Linux arm64",
    "windows-x64": "Windows x64",
    "windows-arm64": "Windows arm64",
    "android": "Android",
    "web": "Web",
    "gpu-lin": "Linux GPU",
    "gpu-win": "Windows GPU",
}
workflow_path = root / ".github/workflows/on-request.yml"
workflow = V.load_yaml(workflow_path)
badges = V.value(V.value(workflow, "jobs"), "badges")
assert V.value(badges, "uses") == "Kataglyphis/ANTfrastructure/.github/workflows/publish-lane-badges.yml@develop"
assert V.value(badges, "needs") == ["request", *expected]
assert V.value(badges, "if") == "${{ always() && needs.request.result == 'success' }}"
assert V.value(badges, "runs-on") is None
assert V.value(badges, "steps") is None
permissions = V.value(badges, "permissions")
assert set(permissions) == {"contents"}
assert V.value(permissions, "contents") == "write"
inputs = V.value(badges, "with")
assert V.value(inputs, "results") == "${{ toJSON(needs) }}"
lines = workflow_path.read_text(encoding="utf-8").splitlines()
start = lines.index("      labels: |") + 1
end = next(i for i in range(start, len(lines)) if lines[i].startswith("      results:"))
labels = json.loads("\n".join(lines[start:end]))
assert labels == expected, labels
manifest = json.loads((root / ".github/readme-badges.json").read_text(encoding="utf-8"))
endpoints = {
    entry["url"].rsplit("/", 1)[-1][:-5]: entry["label"]
    for entry in manifest["endpoints"]
}
assert endpoints == expected, endpoints
PY

echo "OK: seven lane labels and the reusable badge workflow match the README endpoints"
