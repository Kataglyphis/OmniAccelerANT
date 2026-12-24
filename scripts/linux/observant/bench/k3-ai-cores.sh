#!/usr/bin/env bash
# On a SpacemiT K3 with ObservANT: time detectors on the X100 and the A100 cores. Installs nothing.
set -euo pipefail

if [[ $# -lt 2 || "$1" == "-h" || "$1" == "--help" ]]; then
  printf 'usage: %s PICTURE MODEL.onnx... [-- --threads 1 2 4 8]  (PICTURE: .npy, or an image with python3-pil)\n' "$0"
  printf '       PLUGIN_FOLDER=FOLDER %s ...  (with the plugin of k3-plugin.sh)\n' "$0"
  printf '       %s --python SCRIPT.py [ARGUMENTS]  (any script, with SpacemiT'"'"'s ONNX Runtime)\n' "$0"
  exit 2
fi
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
our_library="${ORT_LIBRARY:-/opt/omni-observant/lib/libonnxruntime.so.1}"
first="$1"
shift
models=()
while [[ "${first}" != --python && $# -gt 0 && "$1" != "--" ]]; do
  models+=("$1")
  shift
done
[[ "${first}" == --python || $# -eq 0 ]] || shift

stop() {
  printf '%s\n' "$1" >&2
  exit 1
}
[[ "$(uname -m)" == riscv64 && -e /proc/set_ai_thread ]] || stop 'This is no SpacemiT K3: /proc/set_ai_thread is missing.'
plugin="${PLUGIN_FOLDER:+${PLUGIN_FOLDER}/lib/libonnxruntime_ep_spacemit.so}"
[[ -z "${plugin}" || -r "${plugin}" ]] || stop "No ${plugin}: build it with k3-plugin.sh."
[[ -r "${our_library}" ]] || stop "No ${our_library}: install ObservANT, or name a library in ORT_LIBRARY."
python3 -c 'import sys, numpy; sys.exit(sys.version_info[:2] != (3, 14))' && command -v cc > /dev/null \
  || stop 'Python 3.14 with NumPy and a C compiler are needed: sudo apt install python3-numpy gcc'

work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT
fetch() {
  curl -fsSL --retry 3 -o "${work}/$2" "$1"
  printf '%s  %s\n' "$3" "${work}/$2" | sha256sum --quiet -c -
}
# One set: this provider loads into no other ONNX Runtime. See docs/source/camera-performance.md § The K3's AI cores.
index="https://git.spacemit.com/api/v4/projects/33/packages/pypi/files"
ort_sha=16606b4e3b9cd731b1c5c15d264667544fd52a7a2ba21e955521bb3c966519dc
provider_sha=a39c41fbb828645227b3167f5f9e55c084143ca276476daa789586b554761965
runtime="spine-runtime.riscv64.0.7.6"
if [[ -n "${plugin}" ]]; then
  ort_sha=1174533d53afc3636365c4669553c06305d2ab343d39ac5a69a61cf28e14a691
  fetch "${index}/${ort_sha}/onnxruntime-1.31.1+spacemit.a0-cp314-cp314-linux_riscv64.whl" ort.whl "${ort_sha}"
else
  fetch "${index}/${ort_sha}/onnxruntime-1.24.2+spacemit.a2-cp314-cp314-linux_riscv64.whl" ort.whl "${ort_sha}"
  fetch "${index}/${provider_sha}/spacemit_ort-2.0.9-py3-none-linux_riscv64.whl" provider.whl "${provider_sha}"
  python3 -m zipfile -e "${work}/provider.whl" "${work}/site"
fi
fetch "https://github.com/spacemit-com/spine-runtime/releases/download/0.7.6/${runtime}.tar.gz" runtime.tar.gz \
  deb7757884089a4e263799f57acdcc87b3f1cbf95c7ad9e75d0422cae9beefea
fetch https://raw.githubusercontent.com/microsoft/onnxruntime/v1.20.1/include/onnxruntime/core/session/onnxruntime_c_api.h \
  onnxruntime_c_api.h 573a117ae6b83ead7f53da6cedaa0d7b7d9cdb45c0ba4726bac9081e67696a82
python3 -m zipfile -e "${work}/ort.whl" "${work}/site"
tar -xzf "${work}/runtime.tar.gz" -C "${work}"
libraries="${work}/${runtime}/lib"
if [[ -n "${plugin}" ]]; then
  libraries="${plugin%/*}:${libraries}"
  [[ "${first}" == --python ]] || set -- --plugin "${plugin}" --runtime 'ours, X100' 'plugin, A100' "$@"
fi
export PYTHONPATH="${work}/site${PYTHONPATH:+:${PYTHONPATH}}" LD_LIBRARY_PATH="${libraries}${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"
if [[ "${first}" == --python ]]; then
  python3 "$@"
  exit
fi
cc -O2 -Wall -I "${work}" -o "${work}/ort_cores" "${here}/ort_cores.c" -ldl -lpthread
python3 "${here}/k3_ai_cores.py" "${models[@]}" --picture "${first}" --ort-cores "${work}/ort_cores" --our-library "${our_library}" "$@"
