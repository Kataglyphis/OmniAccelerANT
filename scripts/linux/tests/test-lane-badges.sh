#!/usr/bin/env bash
# publish-lane-badges.sh writes shields' endpoint JSON per lane, keeps a skipped lane's last result and refuses an unknown lane or result (TP-W10.7). See docs/source/ci-lanes.md#workflows
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
publish="${here}/../ci/publish-lane-badges.sh"
work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT

bash "${publish}" "${work}" web=success linux-arm64=failure gpu-win=skipped
python3 -I - "${work}/badges" <<'PY'
import json
import pathlib
import sys

badges = pathlib.Path(sys.argv[1])
web = json.loads((badges / "web.json").read_text(encoding="utf-8"))
assert web["schemaVersion"] == 1 and web["label"] == "On request · Web", web
assert web["message"].startswith("passed ") and web["color"] == "brightgreen", web
failed = json.loads((badges / "linux-arm64.json").read_text(encoding="utf-8"))
assert failed["message"].startswith("failed ") and failed["color"] == "red", failed
assert not (badges / "gpu-win.json").exists(), "a lane that was skipped gets no file"
PY

printf '{"kept": true}\n' > "${work}/badges/gpu-win.json"
bash "${publish}" "${work}" gpu-win=skipped
grep -q '"kept": true' "${work}/badges/gpu-win.json" || { echo "FAIL: a skipped lane lost its last result" >&2; exit 1; }

if bash "${publish}" "${work}" nope=success 2>/dev/null; then echo "FAIL: an unknown lane was written" >&2; exit 1; fi
if bash "${publish}" "${work}" web=weird 2>/dev/null; then echo "FAIL: an unknown result was written" >&2; exit 1; fi
echo "OK: lane badges written, a skipped lane kept, unknown lanes and results refused"
