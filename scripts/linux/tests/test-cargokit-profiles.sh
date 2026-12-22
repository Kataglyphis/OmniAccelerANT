#!/usr/bin/env bash
# cargokit's builder.dart per Flutter mode: its Cargo profile, its output directory and its panic strategy.
# A source check: a re-sync from upstream drops the local patches, and upstream builds a profile app as release.
set -uo pipefail

# shellcheck source=scripts/linux/tests/harness-bootstrap.sh
source "$(dirname "${BASH_SOURCE[0]}")/harness-bootstrap.sh"
builder="${KATAGLYPHIS_REPO_ROOT}/rust_builder/cargokit/build_tool/lib/src/builder.dart"
source_text="$(tr -s '[:space:]' ' ' < "${builder}")"

# profile_of <mode>: the Cargo profile rustName maps a mode to.
profile_of() {
  sed -n "s/.*BuildConfiguration\.$1 => '\([a-z]*\)'.*/\1/p" "${builder}" | head -n 1
}

t_case "each mode builds with its own Cargo profile"
t_assert_eq debug "$(profile_of debug)"
t_assert_eq release "$(profile_of release)"
t_assert_eq profile "$(profile_of profile)"

t_case "cargo gets that profile for every mode but debug, whose dev profile is the default"
t_assert_contains "${source_text}" \
  "if (!environment.configuration.isDebug) ...[ '--profile', environment.configuration.rustName, ],"

t_case "the library is read from that profile's output directory"
t_assert_contains "${source_text}" "target.rust, environment.configuration.rustName, );"

t_case "that profile unwinds a panic, so it reaches Dart"
# shellcheck disable=SC2016  # Dart's interpolation, not the shell's
t_assert_contains "${source_text}" \
  "if (!environment.configuration.isDebug) 'CARGO_PROFILE_\${environment.configuration.rustName.toUpperCase()}_PANIC': 'unwind',"

t_case "OxidANT defines the profile profile, on top of its release"
manifest="${KATAGLYPHIS_REPO_ROOT}/third_party/OxidANT/Cargo.toml"
t_assert_eq 'inherits = "release"' \
  "$(sed -n '/^\[profile\.profile\]$/,/^\[/p' "${manifest}" | grep '^inherits')"

t_summary
