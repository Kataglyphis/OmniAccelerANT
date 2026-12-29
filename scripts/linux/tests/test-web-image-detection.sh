#!/usr/bin/env bash
# The photo page's worker on two_cats.jpg in Chrome and Firefox: two cats at 0.4 or more on the CPU build, one box per cat on the app's example picture, nothing on a blank frame, JSPI on WebGPU within the hub's parity tolerances of it, and the photo as Chrome's camera. See docs/source/browser-port.md#tests

# suite-runner: scripts/linux/ci/ci-container-run-web-linux.sh
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/linux/lib/antfrastructure.sh
source "$SCRIPT_DIR/../lib/antfrastructure.sh"
cd "$KATAGLYPHIS_REPO_ROOT"
# The built app with web/vision in it, the image's ORT Web output, and the lock the model comes from.
app="${1:-build/web}"
ort_source="${OMNI_ORT_WEB_SOURCE:-/usr/local/lib/onnxruntime-web}"
lock="third_party/OxidANT/resources/models/models.lock"
photo="third_party/OxidANT/third_party/ModelANT/contracts/fixtures/two_cats.jpg"
check="$(antfrastructure_path linux/scripts/ort-web-loader-check.js)"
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
model="$(locked_model_name "$lock")"
python3 -I "$(antfrastructure_path linux/scripts/lib/mirror-app-models.py)" --out "$work/app" --model "$lock" "$model" >/dev/null

# The camera view's path: the photo as a one-frame video Chrome plays as its camera, grabbed and sent by detectFrame.
ffmpeg -loglevel error -i "$photo" -vf 'scale=trunc(iw/2)*2:trunc(ih/2)*2' -pix_fmt yuv420p -frames:v 1 "$work/cats.y4m"
for build in cpu example jspi camera firefox; do
  source_args=(--build "$build" --image "$photo")
  [ "$build" = example ] && source_args=(--build cpu --image assets/images/two-cats.jpg)
  [ "$build" = camera ] && source_args=(--build cpu --camera "$work/cats.y4m")
  if [ "$build" = firefox ]; then
    node "$SCRIPT_DIR/web-firefox-detect.js" "$work/app" "$photo" 0.25 "$work/$build.json"
  else
    node "$check" --site "$work/app" --case jspi --worker inference/inference_worker.mjs "${source_args[@]}" \
      --threshold 0.25 --out "$work/$build.json" >/dev/null
  fi
  # The comparator's format: the image's size and each detection's class, score and box.
  node -e '
    const fs = require("fs");
    const r = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
    const d = r.steps.detect;
    if (!d || !d.ok) { console.error(`FAIL ${process.argv[3]}: ${JSON.stringify((d && d.error) || r.error)}`); process.exit(1); }
    fs.writeFileSync(process.argv[2], JSON.stringify({ schema_version: 1, width: d.width, height: d.height,
      detections: d.detections.map((x) => ({ class: x.class, score: x.score, box: x.box })) }));
    const cats = d.detections.filter((x) => x.class === 15 && x.score >= 0.4).length;
    const ms = Math.round(Object.values(d.ms).reduce((a, b) => a + b, 0));
    console.log(`${process.argv[3]}: ${d.detections.length} detections, ${cats} cats at 0.4 or more, ${ms} ms, ${d.provenance.provider}, model ${d.provenance.model.sha256.slice(0, 12)}`);
    // Without an origin this is the time since the worker started: longer than its steps, and less than an hour.
    if (!(d.ended > ms && d.ended < 3600000)) { console.error(`FAIL ${process.argv[3]}: the worker ended at ${d.ended} ms, its steps took ${ms}`); process.exit(1); }
    if (cats < 2) { console.error(`FAIL ${process.argv[3]}: fewer than two cats at 0.4 or more`); process.exit(1); }
    if (process.argv[3] === "example" && d.detections.length !== 2) { console.error(`FAIL ${process.argv[3]}: ${d.detections.length} boxes for two cats`); process.exit(1); }
  ' "$work/$build.json" "$work/$build-detections.json" "$build"
done
python3 -I "$(antfrastructure_path shared/python/compare_detector_parity.py)" "$work/cpu-detections.json" "$work/jspi-detections.json"
python3 -I "$(antfrastructure_path shared/python/compare_detector_parity.py)" "$work/cpu-detections.json" "$work/firefox-detections.json"
# The contract's other half (TP-W1.9): a blank frame finds nothing, as the desktop's --onnx-check frame does.
ffmpeg -loglevel error -f lavfi -i color=c=gray:s=640x480 -frames:v 1 "$work/blank.png"
node "$check" --site "$work/app" --case jspi --worker inference/inference_worker.mjs --build cpu --image "$work/blank.png" \
  --threshold 0.25 --out "$work/blank.json" >/dev/null
node -e '
  const r = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
  const d = r.steps.detect;
  if (!d || !d.ok) { console.error(`FAIL blank: ${JSON.stringify((d && d.error) || r.error)}`); process.exit(1); }
  const found = d.detections.filter((x) => x.score >= 0.4);
  console.log(`blank: ${d.detections.length} detections, ${found.length} at 0.4 or more`);
  if (found.length) { console.error(`FAIL blank: a blank frame found ${JSON.stringify(found)}`); process.exit(1); }
' "$work/blank.json"
