#!/usr/bin/env bash
# omni_web_app_build hands the app OxidANT's default score, every tool stubbed; not covered: a finished build, which the web lane makes.
set -uo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
# shellcheck source=scripts/linux/tests/harness-bootstrap.sh
source "$(dirname "${BASH_SOURCE[0]}")/harness-bootstrap.sh"
# shellcheck source=scripts/linux/lib/web-app-build.sh
source "${repo}/scripts/linux/lib/web-app-build.sh"
t_workdir

# The steps before the app's own build do nothing here.
omni_web_toolchain() { OMNI_WEB_NIGHTLY=nightly; }
omni_vision_core_web() { :; }
omni_text_web() { :; }
omni_esp32_proto_web() { :; }
flutter() { :; }
flutter_rust_bridge_codegen() { :; }
# It fails once it has noted its arguments, since what follows reads a real build.
flutter_build_web() {
  printf '%s\n' "$@" > "${work}/args"
  return 1
}

# _build <line of OxidANT's config.rs>: a build in a tree with that line, its flutter arguments in work/args.
_build() {
  mkdir -p "${work}/tree/third_party/OxidANT/crates/core/src" && rm -f "${work}/args"
  printf '%s\n' "$1" > "${work}/tree/third_party/OxidANT/crates/core/src/config.rs"
  (cd "${work}/tree" && omni_web_app_build --base-href /app/) 2>&1
}

t_case "the app is built with the score OxidANT names, and the caller's own arguments"
_build 'pub const DEFAULT_SCORE_THRESHOLD: f32 = 0.35;' >/dev/null
t_assert_eq "--wasm
--no-web-resources-cdn
--dart-define=OMNI_START_SCORE=0.35
--base-href
/app/" "$(cat "${work}/args")"

t_case "without that constant the build stops before it starts, and says what is missing"
output="$(_build 'pub const START: f32 = 0.35;')" && rc=0 || rc=$?
t_assert_eq 1 "${rc}"
t_assert_contains "${output}" 'no DEFAULT_SCORE_THRESHOLD in third_party/OxidANT/crates/core/src/config.rs'
t_assert_rc 1 test -e "${work}/args"

t_case "the pinned OxidANT names one"
t_assert_ok grep -qE '^0\.[0-9]+$' <<<"$(cd "${repo}" && omni_start_score)"

t_case "the app reads the name that the build writes"
t_assert_ok grep -qF "String.fromEnvironment('OMNI_START_SCORE')" "${repo}/lib/src/inference/start_score.dart"

t_summary
