#!/usr/bin/env bash
# Run the CPU self-check through the package's own ORT; a GPU package must also take its GPU by default and name the missing host library.
set -euo pipefail
# shellcheck source=scripts/linux/lib/gpu-script-common.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/gpu-script-common.sh"
gpu_require_argc $# 2 3 'check-packaged-onnx-runtime.sh bundle BUNDLE | appimage APPIMAGE PACKAGE_NAME'
unset LD_PRELOAD LD_AUDIT LD_DEBUG LD_DEBUG_OUTPUT
script_dir=$GPU_SCRIPT_DIR
# shellcheck source=/dev/null
source "$script_dir/lib/verify-onnx-loader-trace.sh"
kind=$1
target=$(realpath -e "$2")
work=$(mktemp -d "${RUNNER_TEMP:-${TMPDIR:-/tmp}}/omni-ort-check.XXXXXXXX")
# A packaged app's helper can still be writing its loader log when the launcher returns.
cleanup() { for _ in 1 2 3 4 5; do rm -rf -- "$work" 2>/dev/null && return 0; sleep 1; done; rm -rf -- "$work" || true; }
trap cleanup EXIT
work=$(realpath -e "$work")
mkdir "$work/logs"
case "$kind" in
  bundle)
    [[ $# -eq 2 && -x "$target/omni_accelerant" && -f "$target/lib/libonnxruntime.so" ]] || gpu_die 1 'Missing bundle app or runtime'
    runtime_root=$(realpath -e "$target/lib")
    gpu_assert_inside "$runtime_root" "$target" 'Runtime directory escapes bundle'
    resolved=$(realpath -e "$target/lib/libonnxruntime.so")
    gpu_assert_inside "$resolved" "$runtime_root" 'Runtime escapes bundle'
    launcher="$target/omni_accelerant"
    gpu=''
    [[ ! -e "$runtime_root/libonnxruntime_providers_cuda.so" ]] || gpu=cuda
    [[ ! -e "$runtime_root/$GPU_AMD_PLUGIN_MODULE" ]] || gpu=migraphx
    ;;
  appimage)
    [[ $# -eq 3 && -x "$target" && "$3" =~ ^omni-accelerant(-(nvidia|amd))?$ ]] || gpu_die 1 'Invalid AppImage or package name'
    variant=$3
    runtime_root=$work
    launcher=$target
    # An AppImage shows its files only while it runs, so its name says which GPU provider it carries.
    case "$variant" in omni-accelerant-nvidia) gpu=cuda ;; omni-accelerant-amd) gpu=migraphx ;; *) gpu='' ;; esac
    export APPIMAGE_EXTRACT_AND_RUN=1 TMPDIR="$work"
    ;;
  *) gpu_die 2 'Unsupported package type' ;;
esac
# ORT_AMDGPU_EP_ROOT too: a set root would hand the image's or a host's plugin module to the package under test.
clean=(env -u LD_PRELOAD -u LD_AUDIT -u LD_LIBRARY_PATH -u LD_DEBUG -u LD_DEBUG_OUTPUT
  -u KATAGLYPHIS_ONNX_MODEL -u KATAGLYPHIS_DIRECTML_DEVICE_ID -u ORT_DYLIB_PATH
  -u ORT_LIB_LOCATION -u ONNX_ROOT -u ORT_AMDGPU_EP_ROOT -u KATAGLYPHIS_ORT_DEVICE -u KATAGLYPHIS_ONNX_BACKEND)
"${clean[@]}" KATAGLYPHIS_ORT_DEVICE=cpu KATAGLYPHIS_ONNX_BACKEND=ort \
  LD_DEBUG=libs LD_DEBUG_OUTPUT="$work/logs/loader" xvfb-run -a timeout 90 "$launcher" --onnx-check
omni_verify_ort_loader_trace "$kind" "$runtime_root" "${variant:-}" "$work/logs/loader"
echo 'Packaged CPU inference loaded the bundle ONNX Runtime'
[[ -n "$gpu" ]] || exit 0
# No device is named, so the one built into the package applies. These hosts have no GPU runtime: it must be refused, by the host library it lacks.
if "${clean[@]}" KATAGLYPHIS_ONNX_BACKEND=ort \
  xvfb-run -a timeout 90 "$launcher" --onnx-check > "$work/logs/named.log" 2>&1; then
  cat "$work/logs/named.log" >&2
  gpu_die 1 "the $gpu package ran without a GPU runtime: it does not know its own device, or this host has one"
fi
cat "$work/logs/named.log"
omni_verify_missing_host_library "$runtime_root" "$work/logs/named.log"
# The package's own plugin module must be the one refused, and auto must go on to the CPU.
omni_verify_plugin_refusal "$kind" "$runtime_root" "${variant:-}" "$work/logs/named.log" "$gpu"
"${clean[@]}" KATAGLYPHIS_ORT_DEVICE=auto KATAGLYPHIS_ONNX_BACKEND=ort \
  LD_DEBUG=libs LD_DEBUG_OUTPUT="$work/logs/auto" xvfb-run -a timeout 90 "$launcher" --onnx-check
omni_verify_ort_loader_trace "$kind" "$runtime_root" "${variant:-}" "$work/logs/auto"
echo "The package took $gpu by itself, was refused through its own plugin module, and auto ran on the CPU"
