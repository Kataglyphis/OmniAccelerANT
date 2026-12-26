#!/usr/bin/env bash
# Rehearse a run's GPU receipt on this machine; needs only this file and files nothing.
set -euo pipefail

usage() {
  cat <<'USAGE'
usage: gpu-rehearsal.sh RUN_ID nvidia|amd [--copy-cuda] [--work DIR] [--check-only]

Checks the tools, clones the repository at the run's commit into a new directory and starts
ANTfrastructure's gpu_hand_run.py there with --no-submit. RUN_ID is a release.yml or linux-gpu-candidates.yml run.
A log lands in the directory (default ~/.cache/omni-gpu-rehearsals/RUN-VENDOR-TIME).

On a host without a checkout, pipe the file there:
  ssh USER@HOST 'bash -s -- RUN_ID amd' < scripts/linux/gpu-rehearsal.sh

--copy-cuda is for a first NVIDIA run under WSL: it copies CUDA's and cuDNN's libraries out of an image, once.
--check-only stops once the tools, the groups and the checkout are fine.
GH_REPO overrides the repository; GPU_CUDA_LIBS (NVIDIA) and GPU_ROCDXG_LIB (AMD) are passed on under WSL.
USAGE
}
die() {
  echo "gpu-rehearsal: $*" >&2
  exit 1
}

run_id='' vendor='' work='' check_only=0 options=()
while (($#)); do
  case $1 in
    -h | --help) usage; exit 0 ;;
    --work) [[ -n "${2:-}" ]] || { usage >&2; exit 2; }; work=$2; shift 2 ;;
    --copy-cuda) options+=(--copy-cuda); shift ;;
    --check-only) check_only=1; shift ;;
    -*) usage >&2; exit 2 ;;
    *)
      if [[ -z "$run_id" ]]; then run_id=$1; elif [[ -z "$vendor" ]]; then vendor=$1; else usage >&2; exit 2; fi
      shift ;;
  esac
done
[[ "$run_id" =~ ^[1-9][0-9]{0,19}$ && "$vendor" =~ ^(nvidia|amd)$ ]] || { usage >&2; exit 2; }

missing=()
for tool in gh git python3 sha256sum dpkg-deb unsquashfs; do command -v "$tool" >/dev/null || missing+=("$tool"); done
# Under WSL the packages run in the container, which brings its own xvfb-run.
[[ -e /dev/dxg ]] || command -v xvfb-run >/dev/null || missing+=(xvfb-run)
((${#missing[@]} == 0)) || die "install first: ${missing[*]}"
gh auth token >/dev/null 2>&1 || die 'log in first: gh auth login'
if [[ "$vendor" == amd && ! -e /dev/dxg ]]; then
  for group in render video; do
    [[ " $(id -nG) " == *" $group "* ]] || die "your user is not in the group $group"
  done
fi

repository=${GH_REPO:-Kataglyphis/OmniAccelerANT}
sha=$(gh api "repos/$repository/actions/runs/$run_id" --jq .head_sha)
[[ "$sha" =~ ^[0-9a-f]{40}$ ]] || die "cannot read run $run_id"
root=${work:-"${XDG_CACHE_HOME:-$HOME/.cache}/omni-gpu-rehearsals/$run_id-$vendor-$(date +%Y%m%d-%H%M%S)"}
[[ ! -e "$root" ]] || die "$root exists; pass a new --work"
mkdir -p -- "$root"
root=$(realpath -e "$root")
# The package check keeps 15.5 GB free and unpacks beside it; it reports a full disk only after minutes.
free=$(df --output=avail -BG -- "$root" | tail -n 1 | tr -dc '0-9')
((free >= 20)) || die "20 GB must be free at $root, $free GB are"
git clone --quiet --no-checkout "https://github.com/$repository.git" "$root/checkout"
git -C "$root/checkout" checkout --quiet --detach "$sha"
git -C "$root/checkout" submodule --quiet update --init --checkout third_party/ANTfrastructure third_party/OxidANT
echo "Checkout: $sha"
if ((check_only)); then
  echo "Ready: tools and checkout are fine. $root"
  exit 0
fi
rc=0
# stdin is this script when it came through ssh, so the child must not read it.
python3 "$root/checkout/third_party/ANTfrastructure/shared/python/gpu_hand_run.py" "$run_id" "linux-$vendor-x64" \
  --repository "$repository" --root "$root/checkout" --no-submit --work "$root/receipt" "${options[@]}" \
  </dev/null 2>&1 | tee "$root/rehearsal.log" || rc=$?
if ((rc)); then echo "FAILED with exit code $rc. Log: $root/rehearsal.log"; else echo "PASSED. Log: $root/rehearsal.log"; fi
exit "$rc"
