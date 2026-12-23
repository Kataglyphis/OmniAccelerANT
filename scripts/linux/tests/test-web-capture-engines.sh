#!/usr/bin/env bash
# The built web app's Playwright console capture in Chromium (the image's Chrome for Testing) and Firefox, Playwright's own build (TP-W8.2); the image has no WebKit (hub CON312). See docs/source/browser-port.md#tests

# suite-runner: scripts/linux/ci/ci-container-run-web-linux.sh
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/linux/lib/antfrastructure.sh
source "$SCRIPT_DIR/../lib/antfrastructure.sh"

build_dir="${1:-build/web}"
capture="$(antfrastructure_path linux/webserver/scripts/flutter_capture_console_errors.py)"
# The app's web pages (app_pages.dart's routes for the web target).
routes=(/ /stream /cameraSettings /device /aiPlayground /landingPage /aboutMe)
args=()
for route in "${routes[@]}"; do args+=(--route "$route"); done

: "${CHROME_EXECUTABLE:?CHROME_EXECUTABLE names the Chrome for Testing of the image}"

# The capture serves files only, so no signalling server answers the Stream page; Firefox gives that error no text.
for engine in chromium firefox; do
    echo "=== console capture of ${build_dir} in ${engine} ==="
    python3 -I "$capture" --build-dir "$build_dir" --port 8092 --engine "$engine" \
        --chromium-bin "$CHROME_EXECUTABLE" --screenshot-path "build/capture-${engine}.png" \
        --expect-error /webrtc-ws --expect-error "WebSocket error Error" "${args[@]}"
done
echo "OK: the console capture ran in Chromium and Firefox"
