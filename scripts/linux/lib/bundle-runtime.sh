#!/usr/bin/env bash
# Shared by bundle-runtime-closure.sh and the bundle gates; sourced, never run.
# shellcheck source=scripts/linux/lib/antfrastructure.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/antfrastructure.sh"
antfrastructure_source linux/scripts/06-packaging/glibc-sonames.sh || return 1
glibc_sonames GLIBC_SONAMES || return 1

# What the .deb's Depends provide, only what every GTK desktop has; not libstdc++, whose GCC 16.2 build no distro ships.
SYSTEM_SONAME_ALLOWLIST=(
  # The bundled loader finds glibc through --library-path, never through a RUNPATH.
  "${GLIBC_SONAMES[@]}"
  'libglib-2.0.so.0' 'libgobject-2.0.so.0' 'libgio-2.0.so.0'
  'libgmodule-2.0.so.0' 'libgthread-2.0.so.0' 'libz.so.1'
  'libgtk-3.so.0' 'libgdk-3.so.0' 'libatk-1.0.so.0'
  'libcairo.so.2' 'libcairo-gobject.so.2' 'libgdk_pixbuf-2.0.so.0'
  'libpango-1.0.so.0' 'libpangocairo-1.0.so.0' 'libharfbuzz.so.0'
  'libepoxy.so.0' 'libfontconfig.so.1'
)

select_gpu_runtime() {
  local lib="${1:?library directory required}" requested="${KATAGLYPHIS_ORT_PROVIDER:-}" helper
  GPU_RUNTIME_KIND=""
  if [[ -e "$lib/libonnxruntime_providers_cuda.so" ]]; then GPU_RUNTIME_KIND=cuda; fi
  # The hub names AMD's plugin module; a CPU bundle still has to pass with a pin that has no such helper.
  helper="$(antfrastructure_path linux/scripts/06-packaging/ort-runtime-bundle.sh 2>/dev/null)" || helper=""
  if [[ -n "$helper" ]]; then
    # shellcheck disable=SC1090
    source "$helper"
  fi
  if [[ -n "${ORT_AMDGPU_EP_MODULE:-}" && -e "$lib/$ORT_AMDGPU_EP_MODULE" ]]; then
    [[ -z "$GPU_RUNTIME_KIND" ]] || { echo 'Error: bundle contains both CUDA and MIGraphX providers' >&2; return 1; }
    GPU_RUNTIME_KIND=migraphx
  fi
  if [[ -n "$requested" && "$requested" != "${GPU_RUNTIME_KIND:-cpu}" ]]; then
    printf 'Error: requested ORT provider %s does not match the bundled provider %s\n' "$requested" "${GPU_RUNTIME_KIND:-cpu}" >&2
    return 1
  fi
}

load_gpu_runtime_helpers() {
  local helper closure loader
  helper="$(antfrastructure_path linux/scripts/06-packaging/ort-runtime-bundle.sh)" || return 1
  closure="$(antfrastructure_path linux/scripts/06-packaging/elf-closure.sh)" || return 1
  loader="$(antfrastructure_path linux/scripts/06-packaging/bundle-loader.sh)" || return 1
  # shellcheck disable=SC1090
  source "$helper"
  if ! declare -F ort_host_runtime_needed >/dev/null || ! declare -F ort_assert_no_bundled_host_runtime >/dev/null ||
    ! declare -F ort_python_provider_file >/dev/null || ! declare -F ort_assert_plugin_module >/dev/null ||
    ! grep -Fq -- '--direct-only' "$closure" || ! grep -Fq -- '--reject-source-root' "$closure" ||
    ! grep -Fq -- '--external-library-path' "$loader" || ! grep -Fq -- '--gcc-unwinder' "$loader"; then
    echo 'Error: GPU bundles require ANTfrastructure host-runtime packaging support' >&2
    return 1
  fi
}

# require_gpu_module_set <lib-dir>: CUDA loads through ORT's shared provider; AMD's plugin replaces every in-tree provider.
require_gpu_module_set() {
  local lib="${1:?library directory required}" file
  if [[ "$GPU_RUNTIME_KIND" == cuda ]]; then
    [[ -f "$lib/libonnxruntime_providers_shared.so" ]] || { echo 'Error: shared ORT provider is missing' >&2; return 1; }
    if [[ -f "$lib/libonnxruntime-genai.so" && ! -f "$lib/$GENAI_CUDA_MODULE" ]]; then
      printf 'Error: a CUDA bundle carries GenAI without %s, so its text would run on the CPU\n' "$GENAI_CUDA_MODULE" >&2
      return 1
    fi
    return 0
  fi
  for file in "$lib"/libonnxruntime_providers_*; do
    [[ ! -e "$file" ]] || { printf 'Error: an AMD bundle carries the in-tree ONNX Runtime provider %s\n' "${file##*/}" >&2; return 1; }
  done
  return 0
}

# GenAI's CUDA half, which it dlopens from beside itself.
GENAI_CUDA_MODULE=libonnxruntime-genai-cuda.so

# The GPU modules load vendor libraries from the user's host SDK.
prepare_gpu_host_runtime() {
  local bundle="${1:?bundle required}" lib="$1/lib" module needed genai_needed
  GPU_RUNTIME_SONAMES=()
  GPU_RUNTIME_MODULE=""
  select_gpu_runtime "$lib" || return 1
  [[ -n "$GPU_RUNTIME_KIND" ]] || return 0
  load_gpu_runtime_helpers || return 1
  require_gpu_module_set "$lib" || return 1
  module="$(ort_python_provider_file "$lib" "$GPU_RUNTIME_KIND")" || return 1
  # shellcheck disable=SC2034  # read by bundle-runtime-closure.sh
  GPU_RUNTIME_MODULE="lib/${module##*/}"
  needed="$(ort_host_runtime_needed "$module" "$GPU_RUNTIME_KIND")" || return 1
  [[ -n "$needed" ]] || { echo 'Error: GPU provider has no host-runtime dependencies' >&2; return 1; }
  if [[ -f "$lib/$GENAI_CUDA_MODULE" ]]; then
    genai_needed="$(ort_host_runtime_needed "$lib/$GENAI_CUDA_MODULE" cuda)" || return 1
    needed="$(printf '%s\n' "$needed" "$genai_needed" | sort -u)"
  fi
  while IFS= read -r needed; do
    [[ -n "$needed" ]] || continue
    GPU_RUNTIME_SONAMES+=("$needed")
    SYSTEM_SONAME_ALLOWLIST+=("$needed")
  done <<< "$needed"
  ort_assert_no_bundled_host_runtime "$bundle" "$GPU_RUNTIME_KIND"
}

# is_gpu_ort_file <file>: ORT files stay their wheel's bytes and AMD's module the image's; the GPU launcher supplies their lib path.
is_gpu_ort_file() {
  local name="${1##*/}"
  [[ -n "$GPU_RUNTIME_KIND" ]] || return 1
  if [[ "$name" == libonnxruntime* || "$name" == "${ORT_AMDGPU_EP_MODULE:-}" ]]; then return 0; fi
  return 1
}

# gst_bundle <step> <arg>...: the hub's script that puts the image's GStreamer into a bundle.
gst_bundle() {
  local bundler
  bundler="$(antfrastructure_path linux/scripts/06-packaging/gstreamer-bundle.sh)" || return 1
  bash "$bundler" "$@"
}

# gst_copy_bundle_plugins <dest> <copy-arg>... -- <plugin>...: the hub copies them and fails on a missing required one.
gst_copy_bundle_plugins() {
  local dest="$1"
  local -a args=()
  shift
  while [[ "$1" != -- ]]; do args+=("$1"); shift; done
  shift
  while (($#)); do args+=(--plugin "$1"); shift; done
  gst_bundle copy --dest "$dest" "${args[@]}"
}

# bundle_lib_files <lib-dir>: its shared objects without glibc, which the loader takes from --library-path byte for byte.
bundle_lib_files() {
  local file
  for file in "$1"/*.so*; do
    [[ -f "$file" ]] || continue
    is_system_soname "$(basename "$file")" || printf '%s\n' "$file"
  done
}

# bundle_root_programs <bundle>: its executable top-level files without the system loader and libc, which stay byte for byte.
bundle_root_programs() {
  local file
  for file in "$1"/*; do
    [[ -f "$file" && -x "$file" ]] || continue
    is_system_soname "$(basename "$file")" || printf '%s\n' "$file"
  done
}

# Both loader branches must see the bundled libraries and the caller's host SDK path.
verify_gpu_host_launchers() {
  local bundle="${1:?bundle required}" launcher count=0
  for launcher in "$bundle"/*; do
    [[ -f "$launcher" && -x "$launcher" ]] || continue
    case "${launcher##*/}" in *.bin|ld-linux*.so*) continue ;; esac
    if [[ "$(head -c 2 -- "$launcher")" != '#!' ]] || [[ ! -f "${launcher}.bin" ]]; then
      echo 'FAIL GPU bundle executable is not an external-runtime launcher' >&2
      return 1
    fi
    count=$((count + 1))
    if ! grep -Fxq 'export LD_LIBRARY_PATH="$here/lib${external_library_path}"' "$launcher" ||
      ! grep -Fq -- '--library-path "$here/lib/glibc:$here/lib${external_library_path}"' "$launcher"; then
      echo 'FAIL GPU bundle launcher does not preserve its bundled and host library paths' >&2
      return 1
    fi
    if [[ "${GPU_RUNTIME_KIND:-}" == migraphx ]] && ! grep -Fxq '# The bundled libgcc_s unwinder is preloaded.' "$launcher"; then
      echo 'FAIL AMD bundle launcher does not preload the bundled libgcc_s unwinder' >&2
      return 1
    fi
  done
  if [[ "$count" -eq 0 ]]; then
    echo 'FAIL GPU bundle has no external-runtime launcher' >&2
    return 1
  fi
}

gpu_package_name() {
  local name="${1:?name required}" kind="${2:?GPU provider required}" suffix
  case "$kind" in cuda) suffix=nvidia ;; migraphx) suffix=amd ;; *) return 2 ;; esac
  if [[ "$name" != *"-${suffix}" ]]; then name="${name}-${suffix}"; fi
  printf '%s\n' "$name"
}

is_system_soname() {
  local soname="$1" pattern
  for pattern in "${SYSTEM_SONAME_ALLOWLIST[@]}"; do
    # shellcheck disable=SC2254  # the glob is the point: ld-linux*.so*
    case "$soname" in $pattern) return 0 ;; esac
  done
  return 1
}

# Every plugin the Rust capture uses, the app's only pipeline on Linux; shared so none silently stops travelling.
# shellcheck disable=SC2034  # read by bundle-runtime-closure.sh and check-bundle-closure.sh
GST_BUNDLED_PLUGIN_NAMES=(
  coreelements app videoconvertscale videotestsrc autodetect video4linux2
)

# The elements OxidANT's capture.rs names (pinned_artefacts_test.dart reads it).
# shellcheck disable=SC2034  # read by check-bundle-gst-elements.sh
GST_PIPELINE_ELEMENTS=(
  appsink autovideosrc v4l2src videoconvert videoscale videotestsrc
)

# The image's libcamera build, whose GStreamer plugin dir the arm64 bundle takes libcamerasrc from.
# shellcheck disable=SC2034  # read by bundle-runtime-closure.sh
LIBCAMERA_PLUGIN_DIR="${LIBCAMERA_PREFIX:-/opt/libcamera}/lib/gstreamer-1.0"

# with_libcamera <arch>: arm64 bundles libcamerasrc for a Pi's CSI camera (TP-W5.4); libcamera stays the host's, as ObservANT's, for its IPA and tuning.
with_libcamera() {
  [[ "$1" == arm64 ]] || return 0
  GST_BUNDLED_PLUGIN_NAMES+=(libcamera)
  GST_PIPELINE_ELEMENTS+=(libcamerasrc)
  SYSTEM_SONAME_ALLOWLIST+=('libcamera.so.*' 'libcamera-base.so.*')
}

# Exact token match: `$ORIGIN/lib` must not count as `$ORIGIN`.
runpath_has_token() {
  local file="$1" wanted="$2" dir
  local -a dirs=()
  IFS=':' read -r -a dirs <<< "$(elf_runpath "$file")"
  for dir in "${dirs[@]}"; do
    if [[ "$dir" == "$wanted" ]]; then
      return 0
    fi
  done
  return 1
}

# One DT_NEEDED soname per line.
elf_needed() {
  readelf -d "$1" 2>/dev/null | awk '/\(NEEDED\)/ {gsub(/[][\n]/,""); print $NF}'
}

elf_runpath() {
  readelf -d "$1" 2>/dev/null | awk '/\(RUNPATH\)/ {gsub(/[][\n]/,""); print $NF}'
}

# The chain's ORT_SRC_DIR, embedded via __FILE__; it only picks the directory, the verdict is G6's.
ORT_CHAIN_SOURCE_MARKER='/opt/onnxruntime/onnxruntime/core/'

# True when $1 (symlinks followed) was compiled from the chain's ORT checkout.
is_chain_ort_file() {
  grep -aqF -e "$ORT_CHAIN_SOURCE_MARKER" -- "$(readlink -f -- "$1")" 2>/dev/null
}

# The only dir a bundle may take ORT from; rc 1 unless its libonnxruntime.so is the chain's.
chain_ort_lib_dir() {
  local dir="${ORT_LIB_LOCATION:-/usr/local/lib/onnxruntime-cpu/lib}"
  if ! is_chain_ort_file "$dir/libonnxruntime.so"; then
    printf 'Error: %s/libonnxruntime.so is missing or not the chain-built ONNX Runtime (no %s in it)\n' \
      "$dir" "$ORT_CHAIN_SOURCE_MARKER" >&2
    return 1
  fi
  printf '%s\n' "$dir"
}

# Asks the GStreamer that built the plugin; the plugin's build already requires pkg-config.
gst_pkgconfig_var() {
  pkg-config --variable="$1" gstreamer-1.0 2>/dev/null
}
