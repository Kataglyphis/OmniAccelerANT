#!/usr/bin/env bash
# Argument and target checks the Linux GPU candidate scripts share; they prove nothing about GPU execution.

GPU_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export GPU_SCRIPT_DIR
# The hub's ORT_AMDGPU_EP_MODULE, repeated because the clean-host job checks out no hub; test-check-packaged-onnx-runtime.sh compares the two.
GPU_AMD_PLUGIN_MODULE=libmigraphx-ep.so
GPU_NVIDIA_PLUGIN_MODULE=libonnxruntime_providers_cuda.so
export GPU_AMD_PLUGIN_MODULE GPU_NVIDIA_PLUGIN_MODULE

# gpu_die <status> <message>: stops the whole script, so call it in the main shell and not inside a substitution.
gpu_die() {
  echo "$2" >&2
  exit "$1"
}

# gpu_assert_inside <path> <dir> <message>: a resolved path outside dir means the package loads someone else's bytes.
gpu_assert_inside() {
  case "$1" in "$2"/*) ;; *) gpu_die 1 "$3" ;; esac
}

# gpu_require_argc <count> <min> <max> <usage>: a wrong call stops with exit 2 before anything is touched.
gpu_require_argc() {
  if (($1 < $2 || $1 > $3)); then
    echo "usage: $4" >&2
    exit 2
  fi
}

# gpu_target_facts <vendor> <arch>: prints machine, DEB architecture and provider; an unsupported pair fails.
gpu_target_facts() {
  case "$1:$2" in
    nvidia:x64) echo 'x86_64 amd64 cuda' ;;
    nvidia:arm64) echo 'aarch64 arm64 cuda' ;;
    amd:x64) echo 'x86_64 amd64 migraphx' ;;
    *) echo 'Unsupported GPU candidate' >&2; return 2 ;;
  esac
}

# gpu_first_card: reads rocminfo and prints index, PCI device id and PCI address of the first GPU that is no processor graphics.
gpu_first_card() {
  awk '
    function report() {
      if (gpu && !apu && !found) { found = 1; printf "%d %04x 0000:%02x:%02x.%d\n", n - 1, chip, bdf / 256, (bdf % 256) / 8, bdf % 8 }
      gpu = apu = 0
    }
    /^Agent [0-9]+/ { report() }
    /^  Device Type: +GPU/ { gpu = 1; n++ }
    /^  Chip ID: / { chip = $3 + 0 }
    /^  BDFID: / { bdf = $2 + 0 }
    /^  Memory Properties: .*APU/ { apu = 1 }
    END { report(); exit !found }'
}

# gpu_deb_field_is <deb> <field> <expected>
gpu_deb_field_is() {
  if [[ "$(dpkg-deb --field "$1" "$2")" == "$3" ]]; then return 0; fi
  return 1
}

# gpu_candidate_packages <dir> <vendor> <arch>: sets the candidate's variant, provider and three package files; the caller has sourced the hub's gpu-profile-env.sh.
gpu_candidate_packages() {
  local facts machine deb
  facts="$(gpu_target_facts "$2" "$3")" || exit 2
  read -r machine deb GPU_PROVIDER <<< "$facts"
  GPU_VARIANT="omni-accelerant-$2"
  GPU_TARBALL="$(gpu_package_only "$2 $3 tarball" "$1/$GPU_VARIANT-linux-$3.tar.gz")" || exit 1
  GPU_DEB="$(gpu_package_only "$2 $3 DEB" "$1/${GPU_VARIANT}_"*"_$deb.deb")" || exit 1
  GPU_IMAGE="$(gpu_package_only "$2 $3 AppImage" "$1/$GPU_VARIANT-"*"-$machine.AppImage")" || exit 1
  export GPU_PROVIDER GPU_VARIANT GPU_TARBALL GPU_DEB GPU_IMAGE
  gpu_deb_field_is "$GPU_DEB" Architecture "$deb" || gpu_die 1 "DEB architecture does not match $3"
  gpu_deb_field_is "$GPU_DEB" Package "$GPU_VARIANT" || gpu_die 1 "DEB package identity does not match $GPU_VARIANT"
}
