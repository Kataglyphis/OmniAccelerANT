#!/usr/bin/env bash
# The built web app's Playwright console capture in each engine: Chromium (the image's Chrome for Testing), then Firefox and WebKit, Playwright's own builds (TP-W8.2). See docs/source/browser-port.md#tests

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

# The image carries Playwright from CON137 on; until a rebuild with it, the capture cannot run, and the lane says so.
if ! python3 -c 'import playwright' >/dev/null 2>&1; then
    echo "SKIP: this image has no Playwright yet; the three-engine capture is proved at the next image rebuild (CON137, CON312)"
    exit 0
fi
: "${CHROME_EXECUTABLE:?CHROME_EXECUTABLE names the Chrome for Testing of the image}"

for engine in chromium firefox webkit; do
    echo "=== console capture of ${build_dir} in ${engine} ==="
    python3 -I "$capture" --build-dir "$build_dir" --port 8092 --engine "$engine" \
        --chromium-bin "$CHROME_EXECUTABLE" --screenshot-path "build/capture-${engine}.png" "${args[@]}"
done
echo "OK: the console capture ran in Chromium, Firefox and WebKit"
