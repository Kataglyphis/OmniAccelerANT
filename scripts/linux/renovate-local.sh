#!/usr/bin/env bash
# Keep behavior in the hub driver; see third_party/ANTfrastructure/docs/dependency-updates.md.
set -euo pipefail

_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/linux/lib/antfrastructure.sh
source "${_SCRIPT_DIR}/lib/antfrastructure.sh"

# No option takes a value with a leading slash, so an absolute path names another repository.
_root="$KATAGLYPHIS_REPO_ROOT" _args=()
for _arg in "$@"; do
  if [[ "$_arg" == /* ]]; then _root="$_arg"; else _args+=("$_arg"); fi
done
antfrastructure_renovate_exec linux/scripts/renovate-local.sh "$_root" "${_args[@]}"
