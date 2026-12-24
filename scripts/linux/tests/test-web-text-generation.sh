#!/usr/bin/env bash
# The playground's browser model in Chrome and Firefox through the app's worker: the agent on a fake endpoint before any model loads (an approved act, then words), the hub's tiny GenAI model mirrored as the site mirrors SmolLM2, planned without a download, a streamed chat round, cancel, a schema answered under llguidance, the agent loop (an approved act, a denied one, a read tool), a cached reload, a changed byte refused by its SHA-256, a quota too small refused before the download; the CPU build on a software adapter unless WebGPU is asked for. See docs/source/browser-port.md#tests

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
# Off amd64 the image has no ort.*.mjs bundles; ORT_WEB_JS_DIR may name the npm package's JS of the same version.
js=()
if ! compgen -G "$ort_source/ort.wasm*.mjs" >/dev/null; then
  [ -n "${ORT_WEB_JS_DIR:-}" ] || { echo "SKIP: $ort_source has no ort.*.mjs bundles and no ORT_WEB_JS_DIR"; exit 0; }
  js=(--js-dir "$ORT_WEB_JS_DIR")
fi
for need in inference/inference_worker.mjs javascript/ort-web-generate.mjs text/kataglyphis_text_web_bg.wasm; do
  [ -s "$app/$need" ] || { echo "FAIL: $app/$need is missing: build the app first (omni_web_app_build)" >&2; exit 1; }
done
cp -R "$app" "$work/app"
rm -rf "$work/app/ort" "$work/app/models"
python3 -I "$(antfrastructure_path linux/scripts/lib/stage-ort-web.py)" --source "$ort_source" ${js[@]+"${js[@]}"} --out "$work/app" >/dev/null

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
tool=(--agent)
# Opt-in, slow on the CPU build: 1 is SmolLM2 (89 MB), qwen3 is Qwen3-0.6B (320 MB) by name with a tool round.
case "${OMNI_WEB_TEXT_LLM:-0}" in
  1)
    models=(--genai scripts/web/text-models.lock smollm2_135m_instruct-web.tar.xz smollm2_135m_instruct_web)
    want_name=smollm2_135m_instruct_web prompt='What is the capital of France?' budget=12 expect=Paris tool=() ;;
  qwen3)
    models=(--genai scripts/web/text-models.lock qwen3_0_6b-cpu.tar.xz qwen3_0_6b)
    want_name=qwen3_0_6b prompt='What is the capital of France? Answer in one word. /no_think' budget=8 expect=Paris
    tool=(--model qwen3_0_6b --tool-city Paris) ;;
esac
python3 -I "$(antfrastructure_path linux/scripts/lib/mirror-app-models.py)" --out "$work/app" --root / --cache "${OMNI_MODEL_CACHE:-$work/cache}" "${models[@]}" >/dev/null

failed=0
runs=(cpu software-adapter)
# Firefox takes the CPU build: the tiny model, then SmolLM2; Qwen3 adds only minutes there.
[ "${OMNI_WEB_TEXT_LLM:-0}" = qwen3 ] || runs+=(firefox)
# Advanced's WebGPU on the software adapter: the tiny model only, since SmolLM2 on SwiftShader takes minutes.
[ "${OMNI_WEB_TEXT_LLM:-0}" != 0 ] || runs+=(forced-webgpu)
for run in "${runs[@]}"; do
  gpu=() backend=auto
  case "$run" in cpu) ;; firefox) gpu=(--firefox) ;; *) gpu=(--gpu) ;; esac
  [ "$run" = forced-webgpu ] && backend=webgpu
  node "$SCRIPT_DIR/web-text-worker.js" "$work/app" "$work/$run.json" ${gpu[@]+"${gpu[@]}"} ${tool[@]+"${tool[@]}"} --backend "$backend" --prompt "$prompt" --budget "$budget"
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
    const schemaText = r.schema.parts.map((p) => p.text).join("");
    check(r.schema.ok && schemaText === "7" && r.schema.stop_reason === "stop", `schema: ${JSON.stringify(schemaText)}, ${r.schema.stop_reason}, ${JSON.stringify(r.schema.error)}`);
    // Local first, the endpoint second: with no model loaded the loop asks the endpoint, and only an approved act runs.
    if (r.endpoint) {
      const e = r.endpoint;
      const order = e.events.map((x) => x.kind).join(">");
      const words = e.events.filter((x) => x.kind === "piece").map((x) => x.text).join("");
      const call = e.events.find((x) => x.kind === "tool_call") || {};
      check(e.ok && e.answered_by === "endpoint" && e.model === "fake-model", `endpoint run: ${JSON.stringify(e.error || e.answered_by)}`);
      check(order === "step>tool_call>approval_needed>tool_result>step>piece>piece>done", `endpoint order: ${order}`);
      check(call.name === "pick" && call.needs_approval === true && words === "Seven." && e.events.at(-1).finish === "stop", `endpoint call ${JSON.stringify(call)}, words ${JSON.stringify(words)}`);
      check(r.requests.filter((p) => p === "/endpoint/v1/chat/completions").length === 2, "the endpoint was not asked twice");
    }
    // The tiny model calls pick only under the forced call mask; an act runs after its approval, a read tool at once.
    if (r.approved) {
      const kinds = (run) => run.events.map((e) => e.kind);
      const of = (run, kind) => run.events.find((e) => e.kind === kind) || {};
      const call = of(r.approved, "tool_call");
      const order = kinds(r.approved);
      check(r.approved.ok && call.name === "pick" && call.needs_approval === true && JSON.parse(call.arguments_json || "null")?.n === 7,
        `approved call: ${JSON.stringify(call)}, ${JSON.stringify(r.approved.error)}`);
      check(order.indexOf("approval_needed") >= 0 && order.indexOf("approval_needed") < order.indexOf("tool_result"), `approved order: ${order}`);
      check(of(r.approved, "tool_result").ok === true && of(r.approved, "tool_result").content_json === "{\"picked\":7}", `approved result: ${JSON.stringify(of(r.approved, "tool_result"))}`);
      check(of(r.approved, "done").finish === "budget", `approved end: ${order}`);
      check(r.denied.ok && of(r.denied, "tool_result").ok === false, `denied run: ${JSON.stringify(of(r.denied, "tool_result"))}`);
      const read = of(r.read, "tool_call");
      const answer = of(r.read, "tool_result");
      check(r.read.ok && read.name === "webcam_status" && read.needs_approval === false && !kinds(r.read).includes("approval_needed"), `read call: ${kinds(r.read)}`);
      check(answer.ok === true && JSON.parse(answer.content_json || "{}").available === false, `read answer: ${JSON.stringify(answer)}`);
    }
    check(r.reload.ok && r.reload.provenance.model.cached === true, "the reload fetched again instead of Cache Storage");
    check(!r.requests.slice(at("reloading")).some(model), "a model file was fetched on the reload");
    // The tool round wants the call get_weather(Paris) as the turn reads it back, never token ids: the ORT Web wasm parts from native at token 85.
    if (r.tool) {
      const call = (r.tool.tool_calls || [])[0] || null;
      const args = call ? (() => { try { return JSON.parse(call.arguments); } catch { return null; } })() : null;
      check(r.tool.ok && call && call.name === "get_weather" && args && args.city === "Paris",
        `tool round: ${JSON.stringify(r.tool.tool_calls)}, ${JSON.stringify(r.tool.error)}`);
      console.log(`${run}: tool round, ${r.tool.prompt_tokens} prompt tokens, ${r.tool.completion_tokens} new, ${r.tool.decode_tokens_per_s ? r.tool.decode_tokens_per_s.toFixed(1) : "?"} tok/s, call ${call ? `${call.name}(${call.arguments})` : "none"}`);
    }
    const caps = r.plan.provenance.capabilities || {};
    if (!["cpu", "firefox"].includes(run)) check(caps.adapter && caps.adapter.is_fallback, "no software adapter answered, so the case proves nothing");
    const files = r.requests.filter(model).length;
    console.log(`${run}: ${r.load.provenance.build} (${r.plan.provenance.reason}), ${r.plan.text.files} files, ${files} model fetches,`
      + ` ${pieces.length} streamed tokens ${JSON.stringify(text)}, ${r.round.decode_tokens_per_s ? r.round.decode_tokens_per_s.toFixed(1) : "?"} tok/s,`
      + ` cancel after ${r.cancel.completion_tokens}, schema ${JSON.stringify(schemaText)}, endpoint agent ${r.endpoint ? r.endpoint.events.map((e) => e.kind).join(">") : "skipped"}, agent ${r.approved ? r.approved.events.map((e) => e.kind).join(">") : "skipped"},`
      + ` reload cached ${r.reload.provenance && r.reload.provenance.model.cached}`);
    for (const b of bad) console.error(`FAIL ${run}: ${b}`);
    process.exit(bad.length ? 1 : 0);
  ' "$work/$run.json" "$run" "$want_name" "$budget" "$expect" || failed=1
done

# One changed byte in a served model file fails its SHA-256 check before ORT sees it, as the native download does.
cp -R "$work/app" "$work/changed"
victim="$(find "$work/changed/models" -name genai_config.json | head -n 1)"
python3 -I -c 'import sys; p = sys.argv[1]; b = bytearray(open(p, "rb").read()); b[len(b) // 2] ^= 1; open(p, "wb").write(b)' "$victim"
node "$SCRIPT_DIR/web-text-worker.js" "$work/changed" "$work/changed.json" --backend cpu --prompt "$prompt" --budget "$budget"
node -e '
  const r = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
  const code = r.load && r.load.error && r.load.error.code;
  if (r.load && !r.load.ok && code === "model-hash-mismatch") { console.log(`changed byte: refused, ${r.load.error.message}`); process.exit(0); }
  console.error(`FAIL changed byte: load ${JSON.stringify(r.load || r.error)}`);
  process.exit(1);
' "$work/changed.json" || failed=1
# TP-W8.4: under a 1 KB quota, smaller than the tiny model, the load is refused before its first model byte, and the page gets the reason.
node "$SCRIPT_DIR/web-text-worker.js" "$work/app" "$work/quota.json" --backend cpu --prompt "$prompt" --budget "$budget" --quota 1024
node -e '
  const r = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
  const code = r.load && r.load.error && r.load.error.code;
  const fetched = r.requests.filter((p) => /^\/models\/[0-9a-f]{64}\//.test(p)).length;
  if (r.load && !r.load.ok && code === "storage-quota" && fetched === 0) { console.log(`small quota: refused before any model fetch, ${r.load.error.message}`); process.exit(0); }
  console.error(`FAIL small quota: load ${JSON.stringify(r.load || r.error)}, ${fetched} model fetches`);
  process.exit(1);
' "$work/quota.json" || failed=1
exit "$failed"
