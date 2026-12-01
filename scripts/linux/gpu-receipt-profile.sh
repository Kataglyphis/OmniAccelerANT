#!/usr/bin/env bash
# Profile one downloaded Linux GPU candidate on the CPU and the GPU and write its gpu-model-inference receipt.
set -euo pipefail
# shellcheck source=scripts/linux/lib/gpu-script-common.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/gpu-script-common.sh"

usage() {
  cat <<'EOF'
usage: gpu-receipt-profile.sh ROOT nvidia|amd x64|arm64 cuda|migraphx

ROOT holds archive/ (the candidate's raw artifact ZIP, alone) and
clean/omni-clean-receipt.json. The identity comes from GPU_REPOSITORY,
GPU_REVISION, GPU_RUN_ID, GPU_RUN_ATTEMPT, GPU_ARTIFACT_ID, GPU_ARTIFACT_DIGEST
and GPU_ARTIFACT_FILES (one package name per line).

Writes ROOT/packages, ROOT/before.json and ROOT/evidence, whose receipt.json
binds the profiled package bytes to the check gpu-model-inference.
EOF
}

[[ "${1:-}" != --help ]] || { usage; exit 0; }
gpu_require_argc $# 4 4 'gpu-receipt-profile.sh ROOT nvidia|amd x64|arm64 cuda|migraphx'
unset LD_PRELOAD LD_AUDIT
root=$(realpath -e "$1") vendor=$2 arch=$3 provider=$4
gpu_target_facts "$vendor" "$arch" >/dev/null || exit 2
case "$arch:$(uname -m)" in x64:x86_64|arm64:aarch64) ;; *) gpu_die 1 'This host does not match the candidate architecture' ;; esac
repo=$(cd "$GPU_SCRIPT_DIR/../.." && pwd)
shared="$repo/third_party/ANTfrastructure/shared/python"
shopt -s nullglob dotglob
archives=("$root/archive"/*)
[[ ${#archives[@]} -eq 1 && -f "${archives[0]}" && ! -L "${archives[0]}" ]] || gpu_die 1 'Expected one immutable archive'
python3 -I "$GPU_SCRIPT_DIR/preflight-profile-packages.py" stage --archive "${archives[0]}" --root "$root"
mapfile -t files <<< "$GPU_ARTIFACT_FILES"
file_args=()
for file in "${files[@]}"; do [[ -z "$file" ]] || file_args+=(--file "$file"); done
identity=(--repository "$GPU_REPOSITORY" --revision "$GPU_REVISION" --run-id "$GPU_RUN_ID"
  --run-attempt "$GPU_RUN_ATTEMPT" --artifact-id "$GPU_ARTIFACT_ID" --artifact-digest "$GPU_ARTIFACT_DIGEST"
  --platform linux --vendor "$vendor" --arch "$arch" "${file_args[@]}")
python3 -I "$shared/prepare_gpu_artifact.py" --archive "${archives[0]}" --output "$root/packages" \
  --before-receipt "$root/before.json" --max-uncompressed-bytes 42949672960 --max-compression-ratio 1000 "${identity[@]}"
python3 -I "$shared/gpu_artifact_receipt.py" verify --directory "$root/packages" --receipt "$root/clean/omni-clean-receipt.json" \
  --check clean-host-inference "${identity[@]}"
PROFILE_EVIDENCE_DIR="$root/evidence" bash "$GPU_SCRIPT_DIR/profile-gpu-packages.sh" "$root/packages" "$vendor" "$arch" "$provider"
python3 -I "$shared/gpu_artifact_receipt.py" verify --directory "$root/packages" --receipt "$root/before.json" \
  --check before-check "${identity[@]}"
cp -- "$root/before.json" "$root/evidence/before.json"
cp -- "$root/clean/omni-clean-receipt.json" "$root/evidence/clean-host-receipt.json"
python3 -I "$shared/gpu_artifact_receipt.py" create --directory "$root/packages" --receipt "$root/evidence/receipt.json" \
  --check gpu-model-inference "${identity[@]}"
echo "GPU receipt: $root/evidence/receipt.json"
