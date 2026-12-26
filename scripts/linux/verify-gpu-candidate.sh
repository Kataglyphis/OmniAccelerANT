#!/usr/bin/env bash
# Prove each finished candidate's runtime and model; the hub has the checks, this script knows the layout, and nothing runs on a GPU here.
set -euo pipefail
# shellcheck source=scripts/linux/lib/gpu-script-common.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/gpu-script-common.sh"
gpu_require_argc $# 2 2 'verify-gpu-candidate.sh nvidia|amd x64|arm64'
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
hub="${ANTFRASTRUCTURE_DIR:-$repo/third_party/ANTfrastructure}/linux/scripts"
# shellcheck source=/dev/null
source "$hub/lib/gpu-profile-env.sh"
# shellcheck source=/dev/null
source "$hub/lib/gpu-variants.sh"
gpu_candidate_packages out "$1" "$2"
# ort dlopens the bare soname, the only one an NVIDIA bundle stages (rust_builder/linux/CMakeLists.txt).
exec bash "$hub/06-packaging/verify-gpu-packages.sh" \
  --at "tar=$GPU_VARIANT-bundle" --at "deb=opt/$GPU_VARIANT" --at "appimage=usr/lib/$GPU_VARIANT" \
  --lib lib --core libonnxruntime.so --notices licenses/onnxruntime --plugin-notices licenses/onnxruntime-ep-amdgpu \
  --models data/resources/models --lock "$repo/third_party/OxidANT/resources/models/models.lock" \
  "$1" "$2" "$GPU_TARBALL" "$GPU_DEB" "$GPU_IMAGE"
