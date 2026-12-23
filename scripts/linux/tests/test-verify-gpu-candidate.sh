#!/usr/bin/env bash
# verify-gpu-candidate.sh names the right places of the app's packages; the checks behind it are the hub's, with tests of their own.
set -euo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
# shellcheck source=third_party/ANTfrastructure/linux/scripts/tests/gpu-package-fixture.sh
source "${ANTFRASTRUCTURE_DIR:-$repo/third_party/ANTfrastructure}/linux/scripts/tests/gpu-package-fixture.sh"
GPU_FIXTURE_PLACE=([lib]=lib [notices]=licenses/onnxruntime [plugin]=licenses/onnxruntime-ep-amdgpu [models]=data/resources/models)
GPU_FIXTURE_CORES=(libonnxruntime.so)
gpu_fixture_start
gpu_fixture_repo "$repo" third_party/OxidANT/resources/models/models.lock
ln -s packages "$GPU_FIXTURE/out"
verify() { (cd "$GPU_FIXTURE" && bash repo/scripts/linux/verify-gpu-candidate.sh "$@"); }
check() { verify "$vendor" x64; }

# candidate nvidia|amd: the names that the lane gives this candidate's packages.
candidate() {
  local name="omni-accelerant-$1"
  vendor="$1"
  GPU_FIXTURE_AT=([tar]="$name-bundle" [deb]="opt/$name" [appimage]="usr/lib/$name")
  GPU_FIXTURE_FILE=([tar]="$name-linux-x64.tar.gz" [deb]="${name}_1.0_amd64.deb" [appimage]="$name-1.0-x86_64.AppImage")
  GPU_FIXTURE_DEB=([Package]="$name" [Version]=1.0 [Architecture]=amd64)
}

t_case 'complete AMD packages pass, and every place of the layout counts'
candidate amd
GPU_FIXTURE_FORMATS=(deb)
gpu_fixture_places_count amd

t_case 'complete NVIDIA packages pass, and every place counts in every format'
candidate nvidia
GPU_FIXTURE_FORMATS=(tar deb appimage)
gpu_fixture_places_count nvidia

t_case 'the app loads the bare name of the core'
GPU_FIXTURE_FORMATS=(tar)
gpu_fixture_refused 'Missing GPU ORT library: libonnxruntime.so' mv "$GPU_FIXTURE/app/lib/libonnxruntime.so" "$GPU_FIXTURE/app/lib/libonnxruntime.so.1"

t_case 'the DEB is this candidate, for this architecture'
for field in Package=omni-accelerant-amd Architecture=arm64; do
  gpu_fixture_pack deb "$field"
  t_assert_fails check
done
gpu_fixture_pack deb
t_assert_ok check

t_case 'a wrong call and an AMD candidate for arm64 are refused'
t_assert_rc 2 verify nvidia
t_assert_rc 2 verify amd arm64
t_summary
