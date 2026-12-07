#!/usr/bin/env bash
# The web endpoint reader replays the hub's tool-call contract, shared/contracts/openai-tool-calls.json (CON308). See docs/source/browser-port.md#tests

# suite-runner: scripts/linux/ci/ci-container-run-web-linux.sh
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
node "$SCRIPT_DIR/test-endpoint-tool-calls.mjs"
