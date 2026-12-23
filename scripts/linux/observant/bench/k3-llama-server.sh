#!/usr/bin/env bash
# On a SpacemiT K3: run llama.cpp's server on the A100 or the X100 cores, until Ctrl+C.
set -euo pipefail

if [[ $# -lt 3 || ! "$1" =~ ^[AX]100$ ]]; then
  printf 'usage: %s A100|X100 LLAMA_SERVER MODEL.gguf [llama-server options]\n' "$0"
  exit 2
fi
cores="$1"
llama_server="$2"
model="$3"
shift 3

export SPACEMIT_PERFER_CORE_ARCH=5064
if [[ "${cores}" == A100 ]]; then
  export SPACEMIT_PERFER_CORE_ARCH=a064
  # The kernel keeps a program on the X100 cores until its process asks for the others.
  echo $$ > /proc/set_ai_thread
fi
exec "${llama_server}" -m "${model}" --host 127.0.0.1 --port "${BENCH_PORT:-8391}" -c 8192 -t 8 -np 1 --no-ui "$@"
