#!/usr/bin/env bash
# The built app without a connection, in Chrome and Firefox: it starts, finds two cats, and never mixes two builds. See docs/source/browser-port.md#offline

# suite-runner: scripts/linux/ci/ci-container-run-web-linux.sh
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/linux/lib/antfrastructure.sh
source "$SCRIPT_DIR/../lib/antfrastructure.sh"
cd "$KATAGLYPHIS_REPO_ROOT"
app="${1:-build/web}"
ort_source="${OMNI_ORT_WEB_SOURCE:-/usr/local/lib/onnxruntime-web}"
lock="third_party/OxidANT/resources/models/models.lock"
photo="third_party/OxidANT/third_party/ModelANT/contracts/fixtures/two_cats.jpg"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

if ! compgen -G "$ort_source/ort.wasm*.mjs" >/dev/null; then
  echo "SKIP: $ort_source has no ort.*.mjs bundles (the image builds them on amd64 only)"
  exit 0
fi
cp -R "$app" "$work/app"
rm -rf "$work/app/ort" "$work/app/models"
python3 -I "$(antfrastructure_path linux/scripts/lib/stage-ort-web.py)" --source "$ort_source" --out "$work/app"
# shellcheck source=scripts/linux/observant/lib/locked-model.sh
source "$SCRIPT_DIR/../observant/lib/locked-model.sh"
python3 -I "$(antfrastructure_path linux/scripts/lib/mirror-app-models.py)" --out "$work/app" \
  --model "$lock" "$(locked_model_name "$lock")" >/dev/null
cp web/offline_worker.js "$work/app/"
# This test serves the app at /app/ like the hosted one; the web lane builds it for /.
sed -i 's|<base href="[^"]*">|<base href="/app/">|' "$work/app/index.html"
grep -q '<base href="/app/">' "$work/app/index.html" || { echo "ERROR: $app/index.html names no base address" >&2; exit 1; }
cp -R "$work/app" "$work/next"
sed -i 's|<meta charset="UTF-8">|<meta charset="UTF-8"><meta name="next-build" content="1">|' "$work/next/index.html"
for build in app next; do python3 -I scripts/linux/web-offline-files.py --app "$work/$build"; done

for engine in chrome firefox; do
  node "$SCRIPT_DIR/web-offline.js" "$work/app" "$work/next" "$photo" "$engine"
done
echo "OK: the app works offline in Chrome and Firefox"
