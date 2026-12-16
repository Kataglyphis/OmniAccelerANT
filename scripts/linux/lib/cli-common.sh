#!/usr/bin/env bash

detect_arch() {
  local machine
  machine="$(uname -m)"
  case "$machine" in
    x86_64|amd64) echo "x64" ;;
    aarch64|arm64) echo "arm64" ;;
    # Passed through for validate_arch to reject; an x64 default would package amd64 on riscv64.
    *) echo "$machine" ;;
  esac
}

validate_arch() {
  local arch="${1:-}"
  case "$arch" in
    x64|arm64) return 0 ;;
    *)
      echo "Error: --arch must be x64 or arm64 (got: ${arch:-<empty>})" >&2
      return 1
      ;;
  esac
}

validate_build_mode() {
  local mode="${1:-}"
  case "$mode" in
    debug|profile|release) return 0 ;;
    *)
      printf 'Error: --build-mode must be debug, profile or release (got: %s)\n' "${mode:-<empty>}" >&2
      return 1
      ;;
  esac
}

require_cmd() {
  local cmd="$1"
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Error: required command not found: $cmd" >&2
    return 1
  fi
}

validate_non_empty() {
  local flag_name="${1:?flag name required}"
  local value="${2:-}"
  if [[ -z "$value" ]]; then
    echo "Error: ${flag_name} is required" >&2
    return 1
  fi
}

ensure_flutter_bin_on_path() {
  local flutter_dir="${1:-}"
  if [[ -n "$flutter_dir" && -x "${flutter_dir}/bin/flutter" ]]; then
    export PATH="${flutter_dir}/bin:$PATH"
  fi
}

resolve_strict_checks() {
  local strict_checks_value="${1:-}"
  if [[ -n "$strict_checks_value" ]]; then
    echo "$strict_checks_value"
    return 0
  fi

  if [[ "${CI:-}" == "true" ]]; then
    echo "1"
  else
    echo "0"
  fi
}

resolve_repo_root() {
  local preferred_root="${1:-/workspace}"
  if [[ -d "$preferred_root" ]]; then
    echo "$preferred_root"
  else
    pwd
  fi
}

# pubspec.yaml's package name is the single source of truth — docs/source/project-operations.md § The Linux lanes, run locally.
resolve_app_name() {
  local lib_dir pubspec name
  lib_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  for pubspec in "$(resolve_repo_root "${1:-}")/pubspec.yaml" "${lib_dir}/../../../pubspec.yaml"; do
    [[ -f "$pubspec" ]] || continue
    name="$(awk -F':[[:space:]]*' '/^name:[[:space:]]/{print $2; exit}' "$pubspec")"
    [[ -n "$name" ]] || continue
    echo "${name//_/-}"
    return 0
  done
  echo "[Error] could not read 'name:' from pubspec.yaml" >&2
  return 1
}

# Lanes run in the CI image: run-in-container.sh, Invoke-LinuxLane.ps1 and the workflows set the marker, a host run stops here.
require_container_run() {
  if [[ "${KATAGLYPHIS_IN_CONTAINER:-}" == 1 ]]; then
    return 0
  fi
  local root script
  root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
  script="$(cd "$(dirname "$0")" && pwd)/${0##*/}"
  printf 'Error: %s runs in the CI image only: scripts/linux/run-in-container.sh bash %s ...\n' \
    "${0##*/}" "${script#"${root}/"}" >&2
  exit 2
}
