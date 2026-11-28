#!/usr/bin/env bash
# The Images page's worker on two_cats.jpg in Chrome: two cats at 0.4 or more on the CPU build, JSPI on WebGPU within the hub's parity tolerances of it, and the photo as Chrome's camera. See docs/source/browser-port.md#tests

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
python3 -I "$(antfrastructure_path linux/scripts/lib/fetch-data-lock.py)" --lock "$lock" --dest "$work/fetched" \
  --only deim_dfine_n_coco.onnx --only deim_dfine_n_coco.LICENSE --only deim_dfine_n_coco.NOTICE
# The hub mirror's tree and web manifest (docs-sites.md § The web manifest), written here until Omni's hub pin has mirror-app-models.py.
python3 -I - "$work/fetched" "$work/app" <<'PY'
import hashlib, json, shutil, sys
from pathlib import Path
src, app = Path(sys.argv[1]), Path(sys.argv[2])
def place(name):
    data = (src / name).read_bytes()
    digest = hashlib.sha256(data).hexdigest()
    (app / "models" / digest).mkdir(parents=True, exist_ok=True)
    shutil.copyfile(src / name, app / "models" / digest / name)
    return {"file": name, "path": f"models/{digest}/{name}", "sha256": digest, "size": len(data)}
model = place("deim_dfine_n_coco.onnx")
model.update(name="deim_dfine_n_coco", release={"repository": "Kataglyphis/ModelANT", "tag": "deim_dfine_n_coco-v2"},
             licenses=[place("deim_dfine_n_coco.LICENSE"), place("deim_dfine_n_coco.NOTICE")])
(app / "models" / "manifest.json").write_text(json.dumps({"schema_version": 1, "models": [model]}, indent=2) + "\n")
PY

# The camera view's path: the photo as a one-frame video Chrome plays as its camera, grabbed and sent by detectFrame.
ffmpeg -loglevel error -i "$photo" -vf 'scale=trunc(iw/2)*2:trunc(ih/2)*2' -pix_fmt yuv420p -frames:v 1 "$work/cats.y4m"
for build in cpu jspi camera; do
  source_args=(--build "$build" --image "$photo")
  [ "$build" = camera ] && source_args=(--build cpu --camera "$work/cats.y4m")
  node "$check" --site "$work/app" --case jspi --worker inference/inference_worker.mjs "${source_args[@]}" \
    --threshold 0.25 --out "$work/$build.json" >/dev/null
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
    if (cats < 2) { console.error(`FAIL ${process.argv[3]}: fewer than two cats at 0.4 or more`); process.exit(1); }
  ' "$work/$build.json" "$work/$build-detections.json" "$build"
done
python3 -I "$(antfrastructure_path shared/python/compare_detector_parity.py)" "$work/cpu-detections.json" "$work/jspi-detections.json"
