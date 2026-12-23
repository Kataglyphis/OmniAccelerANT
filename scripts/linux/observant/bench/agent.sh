#!/usr/bin/env bash
# On an ObservANT board: ask a test copy's agent about an invented visit log. The live service is untouched.
set -euo pipefail

if [[ $# -lt 1 || "$1" == "-h" || "$1" == "--help" ]]; then
  printf 'usage: %s MODEL_SERVER [agent_bench.py options]  (MODEL_SERVER: such as http://127.0.0.1:8391, without /v1)\n' "$0"
  exit 2
fi
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
observant="${OBSERVANT:-/opt/omni-observant/observant}"
port="${BENCH_PORT:-18080}"
model_server="$1"
shift

# Never ask another ObservANT on this port: the questions change settings.
if curl -s -m 5 -o /dev/null "http://127.0.0.1:${port}/"; then
  printf 'Port %s is in use: name a free one in BENCH_PORT.\n' "${port}" >&2
  exit 1
fi

work="$(mktemp -d)"
pid=""
stop() {
  if [[ -n "${pid}" ]]; then
    kill "${pid}" 2> /dev/null || true
    wait "${pid}" 2> /dev/null || true
  fi
  rm -rf "${work}"
}
trap stop EXIT

mkdir "${work}/state"
python3 "${here}/agent_bench.py" --write-log "${work}/state"
printf 'name = "Camera"\nhttp_host = "127.0.0.1"\nhttp_port = %s\nsignalling_port = %s\ninference = "off"\n' "${port}" "$((port + 1))" > "${work}/agent.toml"
printf 'llm_base_url = "%s"\nllm_model = "local"\nllm_max_new_tokens = 256\nllm_timeout_s = 600\n' "${model_server}" >> "${work}/agent.toml"
STATE_DIRECTORY="${work}/state" "${observant}" --config "${work}/agent.toml" --camera test > "${work}/observant.log" 2>&1 &
pid=$!
for _ in $(seq 60); do
  curl -sf -m 2 "http://127.0.0.1:${port}/healthz" > /dev/null && break
  kill -0 "${pid}" 2> /dev/null || break
  sleep 1
done
if ! kill -0 "${pid}" 2> /dev/null || ! curl -sf -m 5 "http://127.0.0.1:${port}/healthz" > /dev/null; then
  tail -n 20 "${work}/observant.log" >&2
  exit 1
fi
python3 "${here}/agent_bench.py" --observant "http://127.0.0.1:${port}" "$@"
