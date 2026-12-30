#!/usr/bin/env bash
# Copyright (c) 2026 Kataglyphis
# SPDX-License-Identifier: MIT
# Checks this app's license and its third-party inventory in Flutter artifacts; coverage of static code is not checked.

# flutter_license_rules <notices-member>: the project LICENSE, then each shipped inventory text beside that member, as MEMBER=FILE lines.
flutter_license_rules() {
  local notices="${1:?notices member required}" assets asset
  assets="$(python3 "${KATAGLYPHIS_REPO_ROOT}/scripts/licenses/generate-third-party-licenses.py" --list-assets)" || return $?
  [[ -n "$assets" ]] || { echo "Error: the third-party license inventory lists no assets" >&2; return 1; }
  printf '%s=%s\n' "$notices" "${KATAGLYPHIS_REPO_ROOT}/LICENSE"
  while IFS= read -r asset; do
    printf '%s=%s\n' "${notices%NOTICES*}${asset}" "${KATAGLYPHIS_REPO_ROOT}/${asset}"
  done <<< "$assets"
}

# verify_flutter_package_license <package> <notices-member>: a finished package of any format carries every one of those texts.
verify_flutter_package_license() {
  local package="${1:?package required}" lines verifier
  local -a rules
  lines="$(flutter_license_rules "${2:?license member pattern required}")" || return $?
  mapfile -t rules <<< "$lines"
  verifier="$(antfrastructure_path linux/scripts/06-packaging/verify-package-licenses.sh)" || return $?
  bash "$verifier" "$package" "${rules[@]}"
}

# Only in the image that builds the package: the list names the source of the versions that this image holds.
check_license_versions() {
  python3 "${KATAGLYPHIS_REPO_ROOT}/scripts/licenses/generate-third-party-licenses.py" --check-image
}

# <payload> <linux|windows|android>: every shipped native binary needs an entry in the inventory's native table.
check_native_license_coverage() {
  local payload="${1:?payload required}" platform="${2:?platform required}"
  check_license_versions || return $?
  python3 "${KATAGLYPHIS_REPO_ROOT}/scripts/licenses/check-native-coverage.py" --platform "$platform" "$payload"
}
