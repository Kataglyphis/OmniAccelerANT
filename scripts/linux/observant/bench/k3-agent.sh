#!/usr/bin/env bash
# On a SpacemiT K3: ask ObservANT's agent all questions with each of the three models, on each kind of cores.
set -euo pipefail

if [[ $# -lt 3 || "$1" == "-h" || "$1" == "--help" ]]; then
  printf 'usage: %s MODELS_FOLDER FILE.csv A100+TCM|A100|X100...  (env: OBSERVANT, LLAMA_SERVER, PLUG, BENCH_LOG)\n' "$0"
  exit 2
fi
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
models="$1"
csv="$2"
shift 2
llama_server="${LLAMA_SERVER:-${here}/llama/llama-ai/llama-server}"
port="${LLAMA_PORT:-8391}"
url="http://127.0.0.1:${port}"
log="$(mktemp)"
server=""
failed=0
stop() {
  if [[ -n "${server}" ]]; then
    kill "${server}" 2> /dev/null || true
    wait "${server}" 2> /dev/null || true
  fi
  server=""
}
trap 'stop; rm -f "${log}"' EXIT

if curl -s -m 5 -o /dev/null "${url}/"; then
  printf 'Port %s is in use: name a free one in LLAMA_PORT.\n' "${port}" >&2
  exit 1
fi

ask_model() { # NAME FILE LABEL [llama-server options]
  local name="$1" file="$2" label="$3" library=""
  shift 3
  [[ "${label}" != *+TCM ]] || library="${here}/plugin/tcm"
  LD_LIBRARY_PATH="${library}" BENCH_PORT="${port}" "${here}/k3-llama-server.sh" "${label%+TCM}" "${llama_server}" "${models}/${file}" "$@" > "${log}" 2>&1 &
  server=$!
  # llama.cpp rearranges a model for the A100 cores first, which takes minutes.
  for _ in $(seq 420); do
    curl -sf -m 2 -o /dev/null "${url}/health" && break
    kill -0 "${server}" 2> /dev/null || break
    sleep 1
  done
  if ! curl -sf -m 5 -o /dev/null "${url}/health"; then
    tail -n 20 "${log}" >&2
    failed=1
  elif ! "${here}/agent.sh" "${url}" --model "${name}" --cores "${label}" --csv "${csv}" --plug "${PLUG:-}" --rest "${REST:-3}"; then
    failed=1
  fi
  stop
}

for label in "$@"; do
  ask_model "Qwen3 4B" Qwen3-4B-Instruct-2507-Q4_0.gguf "${label}"
  ask_model "Qwen3.5 2B" Qwen3.5-2B-Q4_0.gguf "${label}" --reasoning off
  ask_model "LFM2.5 8B-A1B" LFM2.5-8B-A1B-Q4_0.gguf "${label}" --reasoning-budget 0
done
exit "${failed}"
