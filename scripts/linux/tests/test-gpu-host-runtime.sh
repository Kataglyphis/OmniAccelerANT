#!/usr/bin/env bash
# Exercises the app's host-runtime integration; actual GPU inference needs hardware.
set -euo pipefail
# shellcheck source=scripts/linux/tests/fixture-common.sh
source "$(dirname "${BASH_SOURCE[0]}")/fixture-common.sh"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
source "$root/scripts/linux/lib/antfrastructure.sh"
source "$root/scripts/linux/lib/bundle-runtime.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/cpu/lib" "$work/gpu/lib" "$work/old"
[[ "$(gpu_package_name omni-accelerant cuda)" == omni-accelerant-nvidia ]]
[[ "$(gpu_package_name omni-accelerant migraphx)" == omni-accelerant-amd ]]
[[ "$(gpu_package_name omni-accelerant-nvidia cuda)" == omni-accelerant-nvidia ]]
fixture_refuses 'An unknown GPU package name unexpectedly succeeded' gpu_package_name omni-accelerant unsupported >/dev/null

# host_runtime <hub> <provider> <bundle>: prepares in a subshell, so one case's exports and results stay out of the next.
host_runtime() { ( export ANTFRASTRUCTURE_DIR="$1" KATAGLYPHIS_ORT_PROVIDER="$2"; prepare_gpu_host_runtime "$3" ); }
host_runtime_quiet() { host_runtime "$@" 2>/dev/null; }
host_runtime "$work/old" cpu "$work/cpu"
fixture_refuses 'A missing requested GPU provider unexpectedly passed' host_runtime_quiet "$work/old" cuda "$work/cpu"
printf 'void fixture(void) {}\n' > "$work/fixture.c"
"${CC:-cc}" -shared -fPIC -Wl,-soname,libcuda.so.1 "$work/fixture.c" -o "$work/libcuda.so.1"
"${CC:-cc}" -shared -fPIC -Wl,--no-as-needed "$work/fixture.c" "$work/libcuda.so.1" \
  -o "$work/gpu/lib/libonnxruntime_providers_cuda.so"
: > "$work/gpu/lib/libonnxruntime_providers_shared.so"
fixture_refuses 'A GPU bundle unexpectedly passed with an old hub' host_runtime_quiet "$work/old" cuda "$work/gpu"
: > "$work/gpu/lib/libmigraphx-ep.so"
fixture_refuses_logged "$work/both.log" 'bundle contains both CUDA and MIGraphX providers' \
  'A bundle containing both GPU providers unexpectedly passed' host_runtime "$ANTFRASTRUCTURE_DIR" '' "$work/gpu"
rm "$work/gpu/lib/libmigraphx-ep.so"
# The in-tree MIGraphX provider is no AMD bundle any more: without the plugin module the bundle reads as CPU.
: > "$work/cpu/lib/libonnxruntime_providers_migraphx.so"
fixture_refuses_logged "$work/in-tree.log" 'requested ORT provider migraphx does not match the bundled provider cpu' \
  'The in-tree MIGraphX provider was taken for an AMD bundle' host_runtime "$ANTFRASTRUCTURE_DIR" migraphx "$work/cpu"
rm "$work/cpu/lib/libonnxruntime_providers_migraphx.so"

fixture_gpu_launcher "$work/gpu/omni_accelerant"
: > "$work/gpu/omni_accelerant.bin"
verify_gpu_host_launchers "$work/gpu"
sed -i 's/export LD_LIBRARY_PATH=/export BROKEN_PATH=/' "$work/gpu/omni_accelerant"
fixture_refuses 'A broken GPU launcher unexpectedly passed' verify_gpu_host_launchers "$work/gpu" 2>/dev/null
sed -i 's/export BROKEN_PATH=/export LD_LIBRARY_PATH=/' "$work/gpu/omni_accelerant"
printf '\177ELF' > "$work/gpu/unwrapped"
chmod +x "$work/gpu/unwrapped"
fixture_refuses_logged "$work/unwrapped.log" 'GPU bundle executable is not an external-runtime launcher' \
  'An unwrapped GPU bundle executable unexpectedly passed' verify_gpu_host_launchers "$work/gpu"
rm "$work/gpu/unwrapped"

hub="${ORT_TEST_SHARED_HUB:-$root/third_party/ANTfrastructure}"
helper="$hub/linux/scripts/06-packaging/ort-runtime-bundle.sh"
if [[ -f "$helper" ]] && grep -q '^ort_host_runtime_needed()' "$helper"; then
  ( export ANTFRASTRUCTURE_DIR="$hub" KATAGLYPHIS_ORT_PROVIDER=cuda
    prepare_gpu_host_runtime "$work/gpu"
    [[ "$GPU_RUNTIME_KIND" == cuda ]]
    [[ " ${GPU_RUNTIME_SONAMES[*]} " == *' libcuda.so.1 '* ]]
  )
  cp "$work/libcuda.so.1" "$work/gpu/lib/libcuda.so.1"
  fixture_refuses 'A bundled host GPU runtime unexpectedly passed' host_runtime_quiet "$hub" cuda "$work/gpu"
  rm "$work/gpu/lib/libcuda.so.1"
  fixture_refuses_logged "$work/flatpak.log" 'GPU packages require the host runtime and do not support Flatpak' \
    'GPU packaging unexpectedly accepted Flatpak' \
    env ANTFRASTRUCTURE_DIR="$hub" KATAGLYPHIS_ORT_PROVIDER=cuda APP_PACKAGING_BUNDLE_DIR="$work/gpu" \
    bash "$root/scripts/linux/package-linux.sh" --arch x64 --app-name omni-accelerant --formats flatpak
  mkdir -p "$work/actual/lib"
  cat > "$work/launcher.c" <<'EOF'
#include <stdio.h>
#include <stdlib.h>
int main(void) { const char *path = getenv("LD_LIBRARY_PATH"); puts(path ? path : ""); return 0; }
EOF
  "${CC:-cc}" "$work/launcher.c" -o "$work/actual/omni_accelerant"
  bash "$hub/linux/scripts/06-packaging/bundle-loader.sh" --beside --external-library-path \
    "$work/actual" "$work/actual/lib" omni_accelerant >/dev/null
  verify_gpu_host_launchers "$work/actual"
  [[ "$(LD_LIBRARY_PATH=/sdk "$work/actual/omni_accelerant")" == "$work/actual/lib:/sdk" ]]
  [[ "$(KATAGLYPHIS_BUNDLED_GLIBC=1 LD_LIBRARY_PATH=/sdk "$work/actual/omni_accelerant")" == "$work/actual/lib:/sdk" ]]
  fixture_refuses 'An AMD launcher without the GCC unwinder passed' env GPU_RUNTIME_KIND=migraphx bash -c \
    'source "$1" && verify_gpu_host_launchers "$2"' _ "$root/scripts/linux/lib/bundle-runtime.sh" "$work/actual"
  mkdir -p "$work/amd-launch/lib"
  "${CC:-cc}" "$work/launcher.c" -o "$work/amd-launch/omni_accelerant"
  cp -L "$("${CC:-cc}" -print-file-name=libgcc_s.so.1)" "$work/amd-launch/lib/libgcc_s.so.1"
  bash "$hub/linux/scripts/06-packaging/bundle-loader.sh" --beside --external-library-path --gcc-unwinder \
    "$work/amd-launch" "$work/amd-launch/lib" omni_accelerant >/dev/null
  GPU_RUNTIME_KIND=migraphx verify_gpu_host_launchers "$work/amd-launch"
  [[ "$(LD_LIBRARY_PATH=/sdk "$work/amd-launch/omni_accelerant")" == "$work/amd-launch/lib:/sdk" ]]
  grep -Fxq '  if [[ "$GPU_RUNTIME_KIND" == migraphx ]]; then loader_args+=(--gcc-unwinder); fi' "$root/scripts/linux/bundle-runtime-closure.sh"
  # AMD's plugin module: the hub names it, and the three libraries it imports are the bundle's core and the host's ROCm.
  mkdir -p "$work/amd/lib" "$work/stubs"
  for soname in libonnxruntime.so.1 libmigraphx_c.so.3 libamdhip64.so.7; do
    "${CC:-cc}" -shared -fPIC "-Wl,-soname,$soname" "$work/fixture.c" -o "$work/stubs/$soname"
  done
  "${CC:-cc}" -shared -fPIC -Wl,--no-as-needed "$work/fixture.c" "$work"/stubs/lib*.so.* -o "$work/amd/lib/libmigraphx-ep.so"
  cp "$work/stubs/libonnxruntime.so.1" "$work/amd/lib/"
  ( export ANTFRASTRUCTURE_DIR="$hub" KATAGLYPHIS_ORT_PROVIDER=migraphx
    prepare_gpu_host_runtime "$work/amd"
    [[ "$GPU_RUNTIME_KIND" == migraphx && "$GPU_RUNTIME_MODULE" == "lib/$ORT_AMDGPU_EP_MODULE" ]]
    [[ ${#GPU_RUNTIME_SONAMES[@]} -eq 2 && " ${GPU_RUNTIME_SONAMES[*]} " == *' libmigraphx_c.so.3 '* && " ${GPU_RUNTIME_SONAMES[*]} " == *' libamdhip64.so.7 '* ]]
    is_gpu_ort_file "$work/amd/lib/libmigraphx-ep.so"
    is_gpu_ort_file "$work/amd/lib/libonnxruntime.so.1"
    fixture_refuses 'An unrelated library was exempted from the bundle RUNPATH' is_gpu_ort_file "$work/amd/lib/liboxidant.so"
  )
  [[ "$(gpu_package_name omni-accelerant migraphx)" == omni-accelerant-amd ]]
  : > "$work/amd/lib/libonnxruntime_providers_shared.so"
  fixture_refuses_logged "$work/amd-in-tree.log" 'an AMD bundle carries the in-tree ONNX Runtime provider libonnxruntime_providers_shared.so' \
    'An AMD bundle with an in-tree provider unexpectedly passed' host_runtime "$hub" migraphx "$work/amd"
  rm "$work/amd/lib/libonnxruntime_providers_shared.so"
  cp "$work/stubs/libamdhip64.so.7" "$work/amd/lib/"
  fixture_refuses 'A bundled ROCm runtime unexpectedly passed' host_runtime_quiet "$hub" migraphx "$work/amd"
  rm "$work/amd/lib/libamdhip64.so.7"
  # The closure script's last block, run as the script runs it: a fixture root stands in for the rocm image.
  mkdir -p "$work/image-ep/lib" "$work/image-ep/licenses/onnxruntime-ep-amdgpu"
  cp "$work/amd/lib/libmigraphx-ep.so" "$work/image-ep/lib/"
  printf 'plugin license\n' > "$work/image-ep/licenses/onnxruntime-ep-amdgpu/LICENSE"
  printf 'onnxruntime-ep-amdgpu fixture\n' > "$work/image-ep/provenance.txt"
  closure_tail="$(sed -n '/^if \[\[ "\$GPU_RUNTIME_KIND" == migraphx \]\]; then$/,/^fi$/p' "$root/scripts/linux/bundle-runtime-closure.sh")"
  [[ -n "$closure_tail" ]] || { echo 'The closure script has no AMD block to test' >&2; exit 1; }
  # Its own process: under fixture_refuses a function body runs with errexit off, and the block relies on it as the script does.
  cat > "$work/closure-tail.sh" <<TAIL
set -euo pipefail
source "$root/scripts/linux/lib/bundle-script-env.sh"
REPO_ROOT="\$KATAGLYPHIS_REPO_ROOT" BUNDLE_DIR="$work/amd"
prepare_gpu_host_runtime "\$BUNDLE_DIR"
$closure_tail
TAIL
  amd_closure_tail() {
    env ANTFRASTRUCTURE_DIR="$hub" KATAGLYPHIS_ORT_PROVIDER=migraphx ORT_AMDGPU_EP_ROOT="$work/image-ep" bash "$work/closure-tail.sh"
  }
  amd_closure_tail
  cmp "$work/image-ep/provenance.txt" "$work/amd/licenses/onnxruntime-ep-amdgpu/provenance.txt"
  cmp "$work/image-ep/licenses/onnxruntime-ep-amdgpu/LICENSE" "$work/amd/licenses/onnxruntime-ep-amdgpu/licenses/onnxruntime-ep-amdgpu/LICENSE"
  touch "$work/amd/licenses/onnxruntime-ep-amdgpu/licenses/stale"
  amd_closure_tail
  [[ ! -e "$work/amd/licenses/onnxruntime-ep-amdgpu/licenses/stale" ]] || { echo 'A second closure run kept a stale plugin text' >&2; exit 1; }
  printf x >> "$work/amd/lib/libmigraphx-ep.so"
  fixture_refuses_logged "$work/patched.log" "is not the image's" 'A patched plugin module passed the closure' amd_closure_tail
  cp "$work/image-ep/lib/libmigraphx-ep.so" "$work/amd/lib/"
  if [[ -n "${ORT_TEST_REAL_PROVIDER:-}" ]]; then
    real_dir="$(fixture_real_provider_dir)" || exit $?
    mkdir -p "$work/real/lib"
    case "$ORT_TEST_REAL_PROVIDER" in
      cuda) cp "$real_dir/libonnxruntime_providers_shared.so" "$real_dir/libonnxruntime_providers_cuda.so" "$work/real/lib/" ;;
      migraphx) cp "${ORT_AMDGPU_EP_ROOT:?the real plugin root is required}/lib/libmigraphx-ep.so" "$work/real/lib/" ;;
    esac
    ( export ANTFRASTRUCTURE_DIR="$hub" KATAGLYPHIS_ORT_PROVIDER="$ORT_TEST_REAL_PROVIDER"
      prepare_gpu_host_runtime "$work/real"
      [[ "$GPU_RUNTIME_KIND" == "$ORT_TEST_REAL_PROVIDER" && ${#GPU_RUNTIME_SONAMES[@]} -gt 0 ]]
    )
  fi
else
  echo 'Info: pinned hub lacks GPU host-runtime helpers; the missing-helper refusal was tested.'
fi
echo 'GPU host-runtime selection checks passed'
