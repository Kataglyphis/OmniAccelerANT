#!/usr/bin/env bash
# One hand GPU run on this machine: fetch a run's Linux GPU candidate, profile it on the GPU and file its receipt.
set -euo pipefail
# shellcheck source=scripts/linux/lib/gpu-script-common.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/gpu-script-common.sh"

usage() {
  cat <<'EOF'
usage: gpu-hand-receipt.sh RUN_ID nvidia|amd [--selection all] [--scope default] [--work DIR] [--no-submit]

Run from a checkout at the run's commit, on the machine with that vendor's GPU,
on native Linux or under WSL. It downloads the run's candidate (release.yml, or
linux-gpu-candidates.yml with verify-gpu), checks the archive digest and the
clean-host receipt, runs profile-gpu-packages.sh on the tar, DEB and AppImage
with the CPU and the GPU, runs the webcam test pattern and a GenAI decode on
the GPU, and writes a gpu-model-inference receipt and its results.json. Unless
--no-submit, it files both through gpu-receipt.yml, where release.yml's
promotion finds the receipt.

--selection and --scope name the candidate upload (release.yml: all, default).
--work is a new directory (default ~/.cache/omni-gpu-receipts/RUN-ATTEMPT-linux-VENDOR);
its evidence/ keeps the profiles and parity outputs.
GH_REPO overrides the repository (default Kataglyphis/OmniAccelerANT).

Under WSL the packages run in a family image. For nvidia, GPU_CUDA_LIBS names a
folder with CUDA's and cuDNN's libraries, copied out of the :latest-nvidia image.
amd runs in :latest-rocm on the first graphics card that is no processor
graphics. GPU_ROCDXG_LIB may name a newer librocdxg.so than the image has.
EOF
}

die_usage() {
  usage >&2
  exit 2
}

[[ "${1:-}" != --help ]] || { usage; exit 0; }
[[ $# -ge 2 ]] || die_usage
run_id=$1 vendor=$2
shift 2
selection=all scope=default work='' submit=1
while [[ $# -gt 0 ]]; do
  case "$1" in
    --selection) [[ $# -ge 2 ]] || die_usage; selection=$2; shift 2 ;;
    --scope) [[ $# -ge 2 ]] || die_usage; scope=$2; shift 2 ;;
    --work) [[ $# -ge 2 ]] || die_usage; work=$2; shift 2 ;;
    --no-submit) submit=0; shift ;;
    *) die_usage ;;
  esac
done
[[ "$run_id" =~ ^[1-9][0-9]{0,19}$ ]] || gpu_die 2 'RUN_ID must be a workflow run id'
[[ "$selection" =~ ^[a-z0-9-]{1,32}$ && "$scope" =~ ^[a-z][a-z0-9-]{0,31}$ ]] || gpu_die 2 'Invalid --selection or --scope'
facts=$(gpu_target_facts "$vendor" x64) || exit 2
read -r _ _ provider <<< "$facts"
for tool in gh git python3 sha256sum dpkg-deb unsquashfs; do
  command -v "$tool" >/dev/null || gpu_die 1 "Required tool missing: $tool"
done
engine='' wsl=()
if [[ -e /dev/dxg ]]; then
  if [[ "$vendor" == nvidia ]]; then
    cuda_libs=$(realpath -e "${GPU_CUDA_LIBS:-/nonexistent}" 2>/dev/null) ||
      gpu_die 1 'Under WSL, GPU_CUDA_LIBS must name a folder with the libraries of CUDA and cuDNN'
    wsl=(-v "$cuda_libs:/cuda:ro" -e LD_LIBRARY_PATH=/cuda:/usr/lib/wsl/lib)
  else
    # ROCm 10.2 takes the first long kernel after 30 idle seconds, here a model compile, for a hang.
    wsl=(-e LD_LIBRARY_PATH=/usr/lib/wsl/lib -e ROCR_DISABLE_WAIT_TIMEOUT=1)
    if [[ -n "${GPU_ROCDXG_LIB:-}" ]]; then
      [[ -f "$GPU_ROCDXG_LIB" ]] || gpu_die 1 "GPU_ROCDXG_LIB is no file: $GPU_ROCDXG_LIB"
      # ROCm finds the library through its RPATH, so only a mount over the image's file replaces it.
      wsl+=(-v "$(realpath -e "$GPU_ROCDXG_LIB"):/opt/rocm/lib/librocdxg.so.1:ro")
    fi
  fi
  engine=$(command -v nerdctl || command -v docker) || gpu_die 1 'Required tool missing: nerdctl or docker'
fi
repository=${GH_REPO:-Kataglyphis/OmniAccelerANT}
repo=$(cd "$GPU_SCRIPT_DIR/../.." && pwd)

IFS=$'\t' read -r sha attempt < <(gh api "repos/$repository/actions/runs/$run_id" --jq '[.head_sha, (.run_attempt | tostring)] | @tsv')
[[ "$sha" =~ ^[0-9a-f]{40}$ && "$attempt" =~ ^[1-9][0-9]*$ ]] || gpu_die 1 "Cannot read run $run_id"
# The scripts that check the bytes must be the ones the run built them with.
[[ "$(git -C "$repo" rev-parse HEAD)" == "$sha" && -z "$(git -C "$repo" status --porcelain)" ]] ||
  gpu_die 1 "Check out $sha first: git checkout --detach $sha && git submodule update --init --checkout third_party/ANTfrastructure third_party/OxidANT"

id="$selection-$scope-attempt-$attempt"
candidate="unverified-omni-$vendor-linux-x64-$id"
root=${work:-"${XDG_CACHE_HOME:-$HOME/.cache}/omni-gpu-receipts/$run_id-$attempt-linux-$vendor"}
[[ ! -e "$root" ]] || gpu_die 1 "$root exists; pass a new --work"
mkdir -p -- "$(dirname -- "$root")"
mkdir -- "$root"
root=$(realpath -e "$root")
gh run download "$run_id" -R "$repository" -n "unverified-omni-metadata-$vendor-linux-x64-$id" -D "$root/metadata"
gh run download "$run_id" -R "$repository" -n "unverified-omni-clean-host-$vendor-linux-x64-$id" -D "$root/clean"

export GITHUB_REPOSITORY=$repository GITHUB_SHA=$sha GITHUB_RUN_ID=$run_id GITHUB_RUN_ATTEMPT=$attempt
export GPU_VENDOR=$vendor GPU_ARCH=x64 GITHUB_OUTPUT="$root/metadata.out"
python3 -I "$GPU_SCRIPT_DIR/gpu-profile-metadata.py" resolve "$root/metadata/omni-gpu-metadata.json"
artifact_id=$(sed -n 's/^artifact_id=//p' "$GITHUB_OUTPUT")
artifact_digest=$(sed -n 's/^artifact_digest=//p' "$GITHUB_OUTPUT")
files=$(sed -n '/^files<<GPU_PACKAGE_FILES$/,/^GPU_PACKAGE_FILES$/{/GPU_PACKAGE_FILES$/d;p}' "$GITHUB_OUTPUT")
unset GITHUB_OUTPUT
listed=$(gh api "repos/$repository/actions/runs/$run_id/artifacts?per_page=100&name=$candidate" \
  --jq '.artifacts[] | select(.expired | not) | [(.id | tostring), .digest, .workflow_run.head_sha] | @tsv')
[[ "$listed" == "$artifact_id"$'\t'"sha256:${artifact_digest#sha256:}"$'\t'"$sha" ]] ||
  gpu_die 1 "The run's $candidate does not match its recorded identity"

GH_TOKEN=$(gh auth token) python3 -I "$GPU_SCRIPT_DIR/preflight-profile-packages.py" download --artifact-id "$artifact_id" --root "$root"
mkdir -- "$root/archive"
gh api "repos/$repository/actions/artifacts/$artifact_id/zip" > "$root/archive/candidate.zip"
[[ "$(sha256sum "$root/archive/candidate.zip" | cut -d' ' -f1)" == "${artifact_digest#sha256:}" ]] ||
  gpu_die 1 'The downloaded archive does not match the artifact digest'

export GPU_REPOSITORY=$repository GPU_REVISION=$sha GPU_RUN_ID=$run_id GPU_RUN_ATTEMPT=$attempt
export GPU_ARTIFACT_ID=$artifact_id GPU_ARTIFACT_DIGEST=$artifact_digest GPU_ARTIFACT_FILES=$files
profile=(bash "$GPU_SCRIPT_DIR/gpu-receipt-profile.sh" "$root" "$vendor" x64 "$provider")
if [[ -n "$engine" ]]; then
  image=$(bash "$repo/third_party/ANTfrastructure/linux/scripts/ci-image-ref.sh")
  wsl+=(--device /dev/dxg -v /usr/lib/wsl:/usr/lib/wsl:ro)
  if [[ "$vendor" == amd ]]; then
    image+=-rocm
    card=$("$engine" run --rm --user 0 --entrypoint rocminfo "${wsl[@]}" "$image" | gpu_first_card) ||
      gpu_die 1 'rocminfo shows no graphics card'
    read -r index chip address <<< "$card"
    echo "Graphics card $index: PCI 1002:$chip at $address"
    # WSL hides the card's PCI entry, where ONNX Runtime looks for devices; this one repeats what ROCm reads from the card.
    mkdir -p -- "$root/pci/$address"
    printf '0x030000\n' > "$root/pci/$address/class"
    printf '0x1002\n' > "$root/pci/$address/vendor"
    printf '0x%s\n' "$chip" > "$root/pci/$address/device"
    # The image's own ONNX Runtime must not stand in for the package's.
    wsl+=(-v "$root/pci:/sys/bus/pci/devices:ro" -e "ROCR_VISIBLE_DEVICES=$index" -e ORT_DYLIB_PATH=)
  fi
  # The checkout and the work folder keep their paths, so the receipt's evidence reads the same as on a native host.
  container=("$engine" run --rm --user 0 "${wsl[@]}" -v "$repo:$repo:ro" -v "$root:$root" -w "$repo")
  for name in GPU_{REPOSITORY,REVISION,RUN_ID,RUN_ATTEMPT,ARTIFACT_ID,ARTIFACT_DIGEST,ARTIFACT_FILES,VENDOR,ARCH}; do container+=(-e "$name"); done
  profile=("${container[@]}" "$image" "${profile[@]}")
fi
"${profile[@]}"
receipt="$root/evidence/receipt.json" results="$root/evidence/results.json"
python3 -I "$GPU_SCRIPT_DIR/check-gpu-hand-receipt.py" "$receipt" --tuple "linux-$vendor-x64" --run-id "$run_id" \
  --repository "$repository" --results "$results" >/dev/null
if ((submit)); then
  gh workflow run gpu-receipt.yml -R "$repository" --ref develop -f run-id="$run_id" -f tuple="linux-$vendor-x64" \
    -f receipt="$(cat -- "$receipt")" -f results="$(cat -- "$results")"
  echo "Filed $receipt for run $run_id; evidence stays in $root/evidence"
else
  echo "Receipt (not filed): $receipt; evidence in $root/evidence"
fi
