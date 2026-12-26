#!/usr/bin/env bash
# Argument and target checks the Linux GPU candidate scripts share; they prove nothing about GPU execution.

GPU_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export GPU_SCRIPT_DIR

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

# gpu_deb_field_is <deb> <field> <expected>
gpu_deb_field_is() {
  if [[ "$(dpkg-deb --field "$1" "$2")" == "$3" ]]; then return 0; fi
  return 1
}

# gpu_candidate_packages <dir> <vendor> <arch>: sets the candidate's variant, provider and three package files; the caller has sourced the hub's gpu-profile-env.sh and gpu-variants.sh.
gpu_candidate_packages() {
  local machine=x86_64 deb=amd64
  GPU_PROVIDER="$(gpu_variant_fact "linux-$2-$3" provider)" || exit 2
  [[ "$3" != arm64 ]] || machine=aarch64 deb=arm64
  GPU_VARIANT="omni-accelerant-$2"
  GPU_TARBALL="$(gpu_package_only "$2 $3 tarball" "$1/$GPU_VARIANT-linux-$3.tar.gz")" || exit 1
  GPU_DEB="$(gpu_package_only "$2 $3 DEB" "$1/${GPU_VARIANT}_"*"_$deb.deb")" || exit 1
  GPU_IMAGE="$(gpu_package_only "$2 $3 AppImage" "$1/$GPU_VARIANT-"*"-$machine.AppImage")" || exit 1
  export GPU_PROVIDER GPU_VARIANT GPU_TARBALL GPU_DEB GPU_IMAGE
  gpu_deb_field_is "$GPU_DEB" Architecture "$deb" || gpu_die 1 "DEB architecture does not match $3"
  gpu_deb_field_is "$GPU_DEB" Package "$GPU_VARIANT" || gpu_die 1 "DEB package identity does not match $GPU_VARIANT"
}
