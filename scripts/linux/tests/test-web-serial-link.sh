#!/usr/bin/env bash
# The Devices page's Web Serial link (web/esp32/esp32-serial.mjs) over a stand-in port, with OxidANT's protocol as wasm. See docs/source/browser-port.md#the-esp32-over-web-serial

# suite-runner: scripts/linux/ci/ci-container-run-web-linux.sh
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/linux/lib/antfrastructure.sh
source "$SCRIPT_DIR/../lib/antfrastructure.sh"
cd "$KATAGLYPHIS_REPO_ROOT"
pkg="web/esp32"
# The web lane's build stages the module; a run on its own builds it through OxidANT's replay check.
if [[ ! -s "$pkg/kataglyphis_esp32_proto_web_bg.wasm" ]]; then
  # shellcheck source=scripts/linux/lib/web-app-build.sh
  source "$SCRIPT_DIR/../lib/web-app-build.sh"
  omni_esp32_proto_web "$pkg"
fi
node "$SCRIPT_DIR/test-web-serial-link.mjs" "$pkg"
