#!/usr/bin/env bash
# Linux hosts' lane runner; the hub's runner adds the S3 sccache level, RUSTC_WRAPPER and KATAGLYPHIS_IN_CONTAINER.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/linux/lib/antfrastructure.sh
source "${SCRIPT_DIR}/lib/antfrastructure.sh"

usage() {
  cat <<'EOF'
Usage: scripts/linux/run-in-container.sh <command...>

Runs <command> in the CI image with the checkout at /workspace, through ANTfrastructure's
run-in-ci-image.sh, e.g.:
  scripts/linux/run-in-container.sh bash scripts/linux/run-lint-gates.sh
EOF
}

[[ $# -gt 0 && "$1" != -h && "$1" != --help ]] || { usage >&2; exit 2; }
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"

# Named volumes, as Invoke-LinuxLane.ps1 mounts them: a bind mount refuses the container user's renames there.
antfrastructure_exec linux/scripts/run-in-ci-image.sh "${REPO_ROOT}" \
  --volume omni-build:/workspace/build \
  --volume omni-pub-cache:/workspace/.pub-cache \
  --volume omni-oxidant-target:/workspace/third_party/OxidANT/target \
  --volume omni-sccache:/var/cache/sccache \
  -- "$@"
