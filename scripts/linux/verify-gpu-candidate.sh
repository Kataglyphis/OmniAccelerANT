#!/usr/bin/env bash
# Prove each finished candidate's runtime against the image's wheel and plugin, and its model against the lock; nothing runs on a GPU here.
set -euo pipefail
# shellcheck source=scripts/linux/lib/gpu-script-common.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/gpu-script-common.sh"
gpu_require_argc $# 2 2 'verify-gpu-candidate.sh nvidia|amd x64|arm64'
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
hub="${ANTFRASTRUCTURE_DIR:-$repo/third_party/ANTfrastructure}/linux/scripts"
# shellcheck source=/dev/null
source "$hub/06-packaging/ort-runtime-bundle.sh"
# shellcheck source=/dev/null
source "$hub/06-packaging/ort-package-proof.sh"
# shellcheck source=/dev/null
source "$hub/lib/gpu-profile-env.sh"
gpu_candidate_packages out "$1" "$2"
# ort dlopens the bare soname, the only one an NVIDIA bundle stages (rust_builder/linux/CMakeLists.txt); AMD's plugin module imports the versioned one too.
cores=(libonnxruntime.so)
[[ "$GPU_PROVIDER" == cuda ]] || cores+=(libonnxruntime.so.1)
work="$(mktemp -d)"
trap 'rm -rf -- "$work"' EXIT

# verify_format tar|deb|appimage <package> <bundle>: bundle is the app's directory inside the package.
verify_format() {
  gpu_package_open "$1" "$2" "$work"
  local bundle="$GPU_PACKAGE_ROOT/$3"
  ort_package_verify_gpu_tree --plugin-notices "$bundle/licenses/onnxruntime-ep-amdgpu" \
    "$GPU_PROVIDER" "$GPU_PACKAGE_ROOT" "$bundle/lib" "$bundle/licenses/onnxruntime" "${cores[@]}"
  python3 -I "$repo/scripts/windows/verify_detector_model.py" "$hub/lib/fetch-data-lock.py" \
    "$repo/third_party/OxidANT/resources/models/models.lock" "$bundle/data/resources/models" --root "$GPU_PACKAGE_ROOT"
  rm -rf -- "$GPU_PACKAGE_ROOT"
}

verify_format tar "$GPU_TARBALL" "$GPU_VARIANT-bundle"
verify_format deb "$GPU_DEB" "opt/$GPU_VARIANT"
verify_format appimage "$GPU_IMAGE" "usr/lib/$GPU_VARIANT"
echo 'PASS: unverified GPU candidates carry the wheel-matched runtime and locked model'
