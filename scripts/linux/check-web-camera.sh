#!/usr/bin/env bash
# The browser camera's Chrome suite twice: with Chrome's fake camera, then with no camera and no grant.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
# The camera itself, then the Stream page's browser camera filtering its boxes by class and threshold (TP-W5.2).
if [[ $# -gt 0 ]]; then
  suites=("$@")
else
  suites=(test/local_camera_web_test.dart test/browser_camera_web_test.dart)
fi
real="${CHROME_EXECUTABLE:?CHROME_EXECUTABLE names the Chrome the web suite runs}"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

# flutter test takes no browser flags, so a wrapper adds them; the fake device draws a moving test pattern.
cat > "$work/chrome-fake-camera" <<EOF
#!/usr/bin/env bash
exec "$real" --use-fake-device-for-media-stream --use-fake-ui-for-media-stream "\$@"
EOF
chmod +x "$work/chrome-fake-camera"

cd "$REPO_ROOT"
CHROME_EXECUTABLE="$work/chrome-fake-camera" flutter test --platform chrome --dart-define=OMNI_FAKE_CAMERA=true "${suites[@]}"
flutter test --platform chrome "${suites[@]}"
