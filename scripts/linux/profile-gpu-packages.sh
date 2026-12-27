#!/usr/bin/env bash
# Check each finished Linux candidate format on the CPU and requested GPU. third_party/ANTfrastructure/docs/gpu-hand-receipts.md starts it.
set -euo pipefail
# shellcheck source=scripts/linux/lib/gpu-script-common.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/gpu-script-common.sh"
gpu_require_argc $# 4 4 'profile-gpu-packages.sh PACKAGE_DIR nvidia|amd x64|arm64 cuda|migraphx'
unset LD_PRELOAD LD_AUDIT
repo=$(cd "$GPU_SCRIPT_DIR/../.." && pwd)
hub="$repo/third_party/ANTfrastructure/linux/scripts/lib"
# shellcheck source=/dev/null
source "$hub/gpu-profile-env.sh"
# shellcheck source=/dev/null
source "$hub/gpu-variants.sh"
packages=$(realpath -e "$1")
gpu_candidate_packages "$packages" "$2" "$3"
[[ "$4" == "$GPU_PROVIDER" ]] || gpu_die 2 'Unsupported GPU candidate'
fixture="$repo/third_party/OxidANT/crates/inference/tests/fixtures/two_cats.jpg"
work=$(mktemp -d "${RUNNER_TEMP:-${TMPDIR:-/tmp}}/omni-gpu-packages.XXXXXXXX")
work=$(realpath -e "$work")
trap 'rm -rf -- "$work"' EXIT
evidence=${GPU_EVIDENCE_DIR:-"$work/evidence"}
mkdir -p -- "$evidence"
evidence=$(realpath -e "$evidence")
preflight="$GPU_SCRIPT_DIR/preflight-profile-packages.py"
python3 -I "$hub/tiny-genai-model.py" --out "$work/text-model" >/dev/null
export PROFILE_TEXT_MODEL="$work/text-model"
# The first format downloads the catalog's model, the others find it.
mkdir -- "$work/downloaded-models"
export PROFILE_TEXT_MODELS="$work/downloaded-models"
export PROFILE_DISK_PLAN="$work/space-plan.json" PROFILE_DISK_ROOT="$work"
python3 -I "$preflight" create --tar "$GPU_TARBALL" --deb "$GPU_DEB" --image "$GPU_IMAGE" \
  --plan "$PROFILE_DISK_PLAN" --root "$PROFILE_DISK_ROOT"

# profile_format tar|deb|appimage <package> <bundle>: bundle is the app's directory inside the package; the next format gets this one's space.
profile_format() {
  python3 -I "$preflight" check --plan "$PROFILE_DISK_PLAN" --root "$PROFILE_DISK_ROOT" --stage "$1"
  gpu_package_open "$1" "$2" "$work"
  env "${GPU_PACKAGE_ENV[@]}" bash "$GPU_SCRIPT_DIR/profile-gpu-candidate.sh" "$GPU_PACKAGE_ROOT/$3" "$GPU_PROVIDER" \
    "$fixture" "$evidence/$1" ${GPU_PACKAGE_IMAGE:+"$GPU_PACKAGE_IMAGE"}
  rm -rf -- "$GPU_PACKAGE_ROOT"
}

profile_format tar "$GPU_TARBALL" "$GPU_VARIANT-bundle"
profile_format deb "$GPU_DEB" "opt/$GPU_VARIANT"
profile_format appimage "$GPU_IMAGE" "usr/lib/$GPU_VARIANT"
python3 -I "$GPU_SCRIPT_DIR/gpu_hand_results.py" collect "$evidence" --variant "linux-$2-$3"
echo 'CPU/GPU detector parity, provider profiles and the webcam, text and agent checks passed for all candidate formats'
