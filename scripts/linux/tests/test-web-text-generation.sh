#!/usr/bin/env bash
# The playground's browser model in Chrome through the app's worker: the hub's tiny GenAI model mirrored as the site mirrors SmolLM2, planned without a download, a streamed chat round, cancel, a refused schema, a cached reload; the CPU build on a software adapter unless WebGPU is asked for. See docs/source/browser-port.md#tests

# suite-runner: scripts/linux/ci/ci-container-run-web-linux.sh
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/linux/lib/antfrastructure.sh
source "$SCRIPT_DIR/../lib/antfrastructure.sh"
cd "$KATAGLYPHIS_REPO_ROOT"
# The built app with web/text in it, and the image's ORT Web output.
app="${1:-build/web}"
ort_source="${OMNI_ORT_WEB_SOURCE:-/usr/local/lib/onnxruntime-web}"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

if [ ! -f "$ort_source/ort-wasm-simd-threaded.wasm" ]; then
  echo "SKIP: $ort_source has no ORT Web CPU build"
  exit 0
fi
src="$ort_source"
# The image builds the ort.*.mjs bundles on amd64 only; elsewhere ORT_WEB_JS_DIR may name the npm package's JS of the same version.
if ! compgen -G "$ort_source/ort.wasm*.mjs" >/dev/null; then
  if [ -z "${ORT_WEB_JS_DIR:-}" ]; then
    echo "SKIP: $ort_source has no ort.*.mjs bundles (the image builds them on amd64 only) and no ORT_WEB_JS_DIR"
    exit 0
  fi
  src="$work/ort-source"
  mkdir -p "$src" && cp "$ort_source"/* "$src/" && cp "$ORT_WEB_JS_DIR"/ort.{jspi,webgpu,wasm}*.mjs "$src/"
fi
for need in inference/inference_worker.mjs javascript/ort-web-generate.mjs text/kataglyphis_text_web_bg.wasm; do
  [ -s "$app/$need" ] || { echo "FAIL: $app/$need is missing: build the app first (omni_web_app_build)" >&2; exit 1; }
done
cp -R "$app" "$work/app"
rm -rf "$work/app/ort" "$work/app/models"
python3 -I "$(antfrastructure_path linux/scripts/lib/stage-ort-web.py)" --source "$src" --out "$work/app" >/dev/null

# The tiny model packed and locked as ModelANT releases SmolLM2, so the hub's mirror writes the tree the site serves.
mkdir -p "$work/release" "$work/pack"
python3 -I "$(antfrastructure_path linux/scripts/lib/tiny-genai-model.py)" --out "$work/pack/tiny-web" >/dev/null
tar -cJf "$work/release/tiny-web.tar.xz" -C "$work/pack" tiny-web
printf 'MIT, the test model\n' > "$work/release/tiny_web.LICENSE"
printf 'The hub tiny GenAI model\n' > "$work/release/tiny_web.NOTICE"
(cd "$work/release" && sha256sum tiny-web.tar.xz tiny_web.LICENSE tiny_web.NOTICE) |
  awk -v p="file://$work/release/" '{ print $1 "  " $2 "  " p $2 }' > "$work/tiny.lock"
models=(--genai "$work/tiny.lock" tiny-web.tar.xz tiny_web)
want_name=tiny_web prompt=abc budget=4 expect=defg
# Opt-in: the released SmolLM2 from this repo's lock, 89 MB to fetch and slow on the CPU build.
if [ "${OMNI_WEB_TEXT_LLM:-0}" = 1 ]; then
  models=(--genai scripts/web/text-models.lock smollm2_135m_instruct-web.tar.xz smollm2_135m_instruct_web)
  want_name=smollm2_135m_instruct_web prompt='What is the capital of France?' budget=12 expect=Paris
fi
python3 -I "$(antfrastructure_path linux/scripts/lib/mirror-app-models.py)" --out "$work/app" --root / --cache "${OMNI_MODEL_CACHE:-$work/cache}" "${models[@]}" >/dev/null

failed=0
runs=(cpu software-adapter)
# Advanced's WebGPU on the software adapter: the tiny model only, since SmolLM2 on SwiftShader takes minutes.
[ "${OMNI_WEB_TEXT_LLM:-0}" = 1 ] || runs+=(forced-webgpu)
for run in "${runs[@]}"; do
  gpu=() backend=auto
  [ "$run" != cpu ] && gpu=(--gpu)
  [ "$run" = forced-webgpu ] && backend=webgpu
  node "$SCRIPT_DIR/web-text-worker.js" "$work/app" "$work/$run.json" "${gpu[@]}" --backend "$backend" --prompt "$prompt" --budget "$budget"
  node -e '
    const fs = require("fs");
    const [file, run, name, budget, expect] = process.argv.slice(1);
    const r = JSON.parse(fs.readFileSync(file, "utf8"));
    const bad = [];
    const check = (ok, what) => { if (!ok) bad.push(what); };
    if (r.error) { console.error(`FAIL ${run}: ${r.error}`); process.exit(1); }
    const model = (p) => /^\/models\/[0-9a-f]{64}\//.test(p);
    const at = (mark) => r.requests.indexOf(`/mark/${mark}`);
    check(r.plan.ok && r.plan.text.name === name, `plan: ${JSON.stringify(r.plan.error || r.plan.text)}`);
    const gpuBuild = run === "forced-webgpu";
    check((r.plan.provenance.build !== "cpu") === gpuBuild, `plan chose ${r.plan.provenance.build}, want ${gpuBuild ? "a WebGPU build" : "the CPU build"} here`);
    check(!r.requests.slice(0, at("planned")).some(model), "a model file was fetched before loadText");
    check(r.load.ok && r.load.parts.some((p) => p.progress), `load: ${JSON.stringify(r.load.error)} or no progress`);
    check(r.load.ok && r.load.provenance.model.cached === false, "the first load came from the cache");
    const pieces = r.round.parts.filter((p) => p.token !== null);
    const text = r.round.parts.map((p) => p.text).join("");
    check(r.round.ok && pieces.length === r.round.completion_tokens && pieces.length > 1, `round: ${pieces.length} streamed tokens, ${JSON.stringify(r.round.error)}`);
    check(text.includes(expect), `round text ${JSON.stringify(text)} lacks ${expect}`);
    check(r.second.ok, `second turn: ${JSON.stringify(r.second.error)}`);
    check(r.cancel.ok && r.cancel.stop_reason === "cancelled" && r.cancel.completion_tokens < Number(budget) * 8, `cancel: ${r.cancel.stop_reason}, ${r.cancel.completion_tokens} tokens`);
    check(!r.schema.ok && r.schema.error.code === "json_schema_unsupported", `schema: ${JSON.stringify(r.schema.error)}`);
    check(r.reload.ok && r.reload.provenance.model.cached === true, "the reload fetched again instead of Cache Storage");
    check(!r.requests.slice(at("reloading")).some(model), "a model file was fetched on the reload");
    const caps = r.plan.provenance.capabilities || {};
    if (run !== "cpu") check(caps.adapter && caps.adapter.is_fallback, "no software adapter answered, so the case proves nothing");
    const files = r.requests.filter(model).length;
    console.log(`${run}: ${r.load.provenance.build} (${r.plan.provenance.reason}), ${r.plan.text.files} files, ${files} model fetches,`
      + ` ${pieces.length} streamed tokens ${JSON.stringify(text)}, ${r.round.decode_tokens_per_s ? r.round.decode_tokens_per_s.toFixed(1) : "?"} tok/s,`
      + ` cancel after ${r.cancel.completion_tokens}, schema ${r.schema.error && r.schema.error.code}, reload cached ${r.reload.provenance && r.reload.provenance.model.cached}`);
    for (const b of bad) console.error(`FAIL ${run}: ${b}`);
    process.exit(bad.length ? 1 : 0);
  ' "$work/$run.json" "$run" "$want_name" "$budget" "$expect" || failed=1
done
exit "$failed"
