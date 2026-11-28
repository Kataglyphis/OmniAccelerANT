#!/usr/bin/env bash
# The inference worker in Chrome under each browser condition, through the hub's loader check with a stand-in ORT: each fallback reason. See docs/source/browser-port.md#tests

# suite-runner: scripts/linux/ci/ci-container-run-web-linux.sh
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/linux/lib/antfrastructure.sh
source "$SCRIPT_DIR/../lib/antfrastructure.sh"
cd "$KATAGLYPHIS_REPO_ROOT"
check="$(antfrastructure_path linux/scripts/ort-web-loader-check.js)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

# case: the build and reason the worker's plan must name, and what its load must answer.
declare -A expected=(
  [jspi]='jspi jspi-webgpu ok'
  [asyncify]='asyncify no-jspi ok'
  [no-adapter]='cpu no-adapter ok'
  [no-webgpu]='cpu no-webgpu ok'
  [insecure]='cpu no-secure-context unverifiable'
  [not-isolated]='jspi jspi-webgpu ok'
)
failed=0
for case in jspi asyncify no-adapter no-webgpu insecure not-isolated; do
  report="$work/$case.json"
  node "$check" --site web --case "$case" --worker inference/inference_worker.mjs --fake-ort --out "$report" >/dev/null || {
    echo "FAIL $case: the check did not run" >&2
    failed=1
    continue
  }
  got="$(node -e '
    const r = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
    const plan = (r.steps.plan || {}).provenance || {};
    const load = r.steps.load || {};
    const threads = load.provenance ? ` threads=${load.provenance.threads}` : "";
    process.stdout.write(`${plan.build} ${plan.reason} ${load.ok ? "ok" : (load.error || {}).code}${threads}`);
  ' "$report")"
  want="${expected[$case]}"
  [[ "$case" == not-isolated ]] && want+=' threads=1'
  if [[ "$got" == "$want"* ]]; then
    echo "ok $case: $got"
  else
    echo "FAIL $case: got '$got', want '$want'" >&2
    failed=1
  fi
done
exit "$failed"
