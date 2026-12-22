#!/usr/bin/env bash
# run-in-container.sh <command...>: the CI image with named volumes, as Invoke-LinuxLane.ps1 mounts them, since a bind mount refuses the container user's renames.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/antfrastructure.sh
source "${SCRIPT_DIR}/lib/antfrastructure.sh"
[[ $# -gt 0 && "$1" != -h && "$1" != --help ]] || { echo "usage: run-in-container.sh <command...>" >&2; exit 2; }
# This repo's named volumes, not the runner's checkout-named default, so every clone of it shares each cache.
RUN_IN_CONTAINER_ARGS=(--volume omni-build:/workspace/build --volume omni-pub-cache:/workspace/.pub-cache --volume omni-oxidant-target:/workspace/third_party/OxidANT/target --volume omni-sccache:/var/cache/sccache)
antfrastructure_exec linux/scripts/run-in-ci-image.sh "${KATAGLYPHIS_REPO_ROOT}" "${RUN_IN_CONTAINER_ARGS[@]}" -- "$@"
