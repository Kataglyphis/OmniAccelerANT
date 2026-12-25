#!/usr/bin/env bash
set -euo pipefail
# shellcheck source=scripts/linux/tests/fixture-common.sh
source "$(dirname "${BASH_SOURCE[0]}")/fixture-common.sh"
root="$(fixture_root)"
check="$root/scripts/linux/check-packaged-onnx-runtime.sh"
fixture_xvfb_workdir
mkdir -p "$work/bundle/lib" "$work/runner"
fixture_stub "$work/bundle/omni_accelerant" <<'STUB'
[[ $# == 1 && "$1" == --onnx-check && ${KATAGLYPHIS_ORT_DEVICE:-} == cpu && ${KATAGLYPHIS_ONNX_BACKEND:-} == ort ]]
[[ -z ${LD_LIBRARY_PATH+x} && -z ${ORT_DYLIB_PATH+x} && -z ${ONNX_ROOT+x} && -z ${ORT_AMDGPU_EP_ROOT+x} ]]
runtime="${BASH_SOURCE[0]%/*}/lib/libonnxruntime.so"
[[ ${BAD_RUNTIME:-} != outside ]] || runtime=/host/libonnxruntime.so
[[ ${BAD_RUNTIME:-} != malformed ]] || runtime=libonnxruntime.so
if [[ ${BAD_RUNTIME:-} != missing ]]; then printf 'calling init: %s\n' "$runtime" > "$LD_DEBUG_OUTPUT.fixture"; fi
if [[ ${BAD_RUNTIME:-} == mixed ]]; then printf 'calling init: /host/libonnxruntime.so\n' >> "$LD_DEBUG_OUTPUT.fixture"; fi
STUB
fixture_stub "$work/appimage" <<'STUB'
[[ $# == 1 && "$1" == --onnx-check && ${APPIMAGE_EXTRACT_AND_RUN:-} == 1 ]]
if [[ -z ${KATAGLYPHIS_ORT_DEVICE+x} ]]; then
  module="$TMPDIR/appimage_extracted_0123456789abcdef0123456789abcdef/usr/lib/omni-accelerant-nvidia/lib/libonnxruntime_providers_cuda.so"
  [[ ${BAD_CUDA:-} != outside ]] || module=/host/lib/libonnxruntime_providers_cuda.so
  echo "ONNX model inference failed: ProviderUnavailable: CUDAExecutionProvider failed to register: $module: Failed to load library $module with error: libcublasLt.so.13: cannot open shared object file: No such file or directory" >&2
  exit 1
fi
runtime="$TMPDIR/appimage_extracted_0123456789abcdef0123456789abcdef/usr/lib/omni-accelerant-nvidia/lib/libonnxruntime.so"
[[ ${BAD_RUNTIME:-} != outside ]] || runtime=/host/libonnxruntime.so
[[ ${BAD_RUNTIME:-} != malformed ]] || runtime="$TMPDIR/appimage_extracted_invalid/usr/lib/omni-accelerant-nvidia/lib/libonnxruntime.so"
if [[ ${BAD_RUNTIME:-} != missing ]]; then printf 'calling init: %s\n' "$runtime" > "$LD_DEBUG_OUTPUT.fixture"; fi
if [[ ${BAD_RUNTIME:-} == mixed ]]; then printf 'calling init: /host/libonnxruntime.so\n' >> "$LD_DEBUG_OUTPUT.fixture"; fi
STUB
chmod +x "$work/bundle/omni_accelerant" "$work/appimage"
touch "$work/bundle/lib/libonnxruntime.so"
export PATH="$work/bin:$PATH" RUNNER_TEMP="$work/runner"
export LD_LIBRARY_PATH=/host-sdk ORT_DYLIB_PATH=/host/libonnxruntime.so ONNX_ROOT=/host ORT_AMDGPU_EP_ROOT=/host/plugin-root KATAGLYPHIS_ORT_DEVICE=cpu
bash "$check" bundle "$work/bundle"
bash "$check" appimage "$work/appimage" omni-accelerant-nvidia
for fault in outside malformed missing mixed; do
  if BAD_RUNTIME=$fault bash "$check" bundle "$work/bundle" >/dev/null 2>&1; then
    echo "Bundle accepted $fault runtime trace" >&2; exit 1
  fi
  if BAD_RUNTIME=$fault bash "$check" appimage "$work/appimage" omni-accelerant-nvidia >/dev/null 2>&1; then
    echo "AppImage accepted $fault runtime trace" >&2; exit 1
  fi
done
rm "$work/bundle/lib/libonnxruntime.so"
ln -s /etc/hosts "$work/bundle/lib/libonnxruntime.so"
fixture_refuses_quiet 'Escaping runtime symlink accepted' bash "$check" bundle "$work/bundle"
rm "$work/bundle/lib/libonnxruntime.so"
rmdir "$work/bundle/lib"
mkdir "$work/external"
touch "$work/external/libonnxruntime.so"
ln -s "$work/external" "$work/bundle/lib"
fixture_refuses_quiet 'Escaping runtime directory accepted' bash "$check" bundle "$work/bundle"

# An NVIDIA package: after the CPU run, a start without a device must take CUDA and be refused by a host library it does not ship.
mkdir -p "$work/nvidia/lib"
touch "$work/nvidia/lib/libonnxruntime.so" "$work/nvidia/lib/libonnxruntime_providers_cuda.so" "$work/nvidia/lib/libonnxruntime_providers_shared.so"
fixture_stub "$work/nvidia/omni_accelerant" <<'STUB'
[[ $# == 1 && "$1" == --onnx-check && ${KATAGLYPHIS_ONNX_BACKEND:-} == ort ]]
printf '%s\n' "${KATAGLYPHIS_ORT_DEVICE-unset}" >> "$DEVICES_SEEN"
if [[ -z ${KATAGLYPHIS_ORT_DEVICE+x} ]]; then
  missing=libcublasLt.so.13
  module="$(realpath "${BASH_SOURCE[0]%/*}")/lib/libonnxruntime_providers_cuda.so"
  refused="$module: Failed to load library $module"
  case "${BAD_CUDA:-}" in
    # A core that lost the package's device runs on the CPU.
    ran) exit 0 ;;
    silent) echo 'ONNX model inference failed: ProviderUnavailable: CUDAExecutionProvider failed to register' >&2; exit 1 ;;
    shipped) missing=libonnxruntime_providers_shared.so ;;
    # The old way of loading names no path, and fails on a real card as well.
    in-tree) refused='Failed to load library libonnxruntime_providers_cuda.so' ;;
    outside) refused='/host/lib/libonnxruntime_providers_cuda.so: Failed to load library' ;;
  esac
  echo "ONNX model inference failed: ProviderUnavailable: CUDAExecutionProvider failed to register: $refused with error: $missing: cannot open shared object file: No such file or directory" >&2
  exit 1
fi
[[ ${KATAGLYPHIS_ORT_DEVICE:-} == cpu || ${KATAGLYPHIS_ORT_DEVICE:-} == auto ]]
printf 'calling init: %s\n' "${BASH_SOURCE[0]%/*}/lib/libonnxruntime.so" > "$LD_DEBUG_OUTPUT.fixture"
STUB
chmod +x "$work/nvidia/omni_accelerant"
export DEVICES_SEEN="$work/devices"
: > "$DEVICES_SEEN"
bash "$check" bundle "$work/nvidia" > "$work/nvidia-bundle.log"
[[ "$(tr '\n' ' ' < "$DEVICES_SEEN")" == 'cpu unset auto ' ]] || { echo 'The NVIDIA bundle was not started with cpu, without a device and with auto' >&2; exit 1; }
grep -Fq 'names the missing host library libcublasLt.so.13' "$work/nvidia-bundle.log"
for fault in ran silent shipped in-tree outside; do
  fixture_refuses_quiet "NVIDIA bundle accepted a $fault CUDA refusal" env BAD_CUDA=$fault bash "$check" bundle "$work/nvidia"
done
fixture_refuses_quiet 'NVIDIA AppImage accepted an outside CUDA refusal' env BAD_CUDA=outside bash "$check" appimage "$work/appimage" omni-accelerant-nvidia

# An AMD package: after the CPU run, a start without a device must be refused through the package's own plugin module and auto must run.
# shellcheck source=scripts/linux/lib/gpu-script-common.sh
source "$root/scripts/linux/lib/gpu-script-common.sh"
# shellcheck source=/dev/null
source "${ANTFRASTRUCTURE_DIR:-$root/third_party/ANTfrastructure}/linux/scripts/06-packaging/ort-runtime-bundle.sh"
[[ "$GPU_AMD_PLUGIN_MODULE" == "$ORT_AMDGPU_EP_MODULE" ]] || { echo "The module name here is not the hub's" >&2; exit 1; }
mkdir -p "$work/amd/lib"
touch "$work/amd/lib/libonnxruntime.so" "$work/amd/lib/$GPU_AMD_PLUGIN_MODULE"
amd_stub() {
  fixture_stub "$1" <<STUB
lib="$2"
package_kind=$3
STUB
  cat >> "$1" <<'STUB'
[[ $# == 1 && "$1" == --onnx-check && ${KATAGLYPHIS_ONNX_BACKEND:-} == ort ]]
[[ -z ${LD_LIBRARY_PATH+x} && -z ${ORT_DYLIB_PATH+x} && -z ${ONNX_ROOT+x} && -z ${ORT_AMDGPU_EP_ROOT+x} ]]
[[ "$package_kind" == bundle ]] || lib="$TMPDIR/$lib"
printf '%s\n' "${KATAGLYPHIS_ORT_DEVICE-unset}" >> "$DEVICES_SEEN"
case "${KATAGLYPHIS_ORT_DEVICE-unset}" in
  unset)
    module="$lib/libmigraphx-ep.so"
    case "${BAD_PLUGIN:-}" in
      ran) exit 0 ;;
      silent) exit 1 ;;
      outside) module=/host/plugin-root/lib/libmigraphx-ep.so ;;
      probe) echo 'ONNX model inference failed: ProviderUnavailable: MIGraphX cannot run: a copy to the AMD GPU took over 30 seconds' >&2; exit 1 ;;
      absent) echo 'ONNX model inference failed: ProviderUnavailable: MIGraphX has no module libmigraphx-ep.so: tried nothing' >&2; exit 1 ;;
    esac
    echo "ONNX model inference failed: detect_persons_rgba failed: ProviderUnavailable: MIGraphX failed to register: $module: libmigraphx_c.so.3: cannot open shared object file" >&2
    exit 1
    ;;
  auto) [[ ${BAD_AUTO:-} != fails ]] ;;
  cpu) ;;
  *) exit 9 ;;
esac
printf 'calling init: %s\n' "$lib/libonnxruntime.so" > "$LD_DEBUG_OUTPUT.fixture"
STUB
}
amd_stub "$work/amd/omni_accelerant" "$work/amd/lib" bundle
amd_stub "$work/amd.AppImage" appimage_extracted_0123456789abcdef0123456789abcdef/usr/lib/omni-accelerant-amd/lib appimage
: > "$DEVICES_SEEN"
bash "$check" bundle "$work/amd" > "$work/amd-bundle.log"
[[ "$(tr '\n' ' ' < "$DEVICES_SEEN")" == 'cpu unset auto ' ]] || { echo 'The AMD bundle was not started with cpu, without a device and with auto' >&2; exit 1; }
grep -Fq 'took migraphx by itself, was refused through its own plugin module' "$work/amd-bundle.log"
grep -Fq 'names the missing host library libmigraphx_c.so.3' "$work/amd-bundle.log"
: > "$DEVICES_SEEN"
bash "$check" appimage "$work/amd.AppImage" omni-accelerant-amd >/dev/null
[[ "$(tr '\n' ' ' < "$DEVICES_SEEN")" == 'cpu unset auto ' ]] || { echo 'The AMD AppImage was not started with cpu, without a device and with auto' >&2; exit 1; }
for fault in ran silent outside probe absent; do
  fixture_refuses_quiet "AMD bundle accepted a $fault plugin refusal" env BAD_PLUGIN=$fault bash "$check" bundle "$work/amd"
  fixture_refuses_quiet "AMD AppImage accepted a $fault plugin refusal" env BAD_PLUGIN=$fault bash "$check" appimage "$work/amd.AppImage" omni-accelerant-amd
done
fixture_refuses_quiet 'AMD bundle accepted a failing auto run' env BAD_AUTO=fails bash "$check" bundle "$work/amd"
fixture_refuses_quiet 'AMD AppImage accepted a failing auto run' env BAD_AUTO=fails bash "$check" appimage "$work/amd.AppImage" omni-accelerant-amd
# A package without the module is asked for the CPU only: it has no device of its own to refuse.
: > "$DEVICES_SEEN"
rm "$work/amd/lib/$GPU_AMD_PLUGIN_MODULE"
bash "$check" bundle "$work/amd" >/dev/null
[[ "$(tr '\n' ' ' < "$DEVICES_SEEN")" == 'cpu ' ]] || { echo 'A bundle without the plugin module was asked for a GPU device' >&2; exit 1; }
echo 'Packaged ONNX Runtime loader checks passed'
