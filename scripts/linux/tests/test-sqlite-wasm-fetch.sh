#!/usr/bin/env bash
# The wasm stays out of git and both lanes fetch it before grading it; the web lane's run proves the fetch itself.
set -uo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
# shellcheck source=scripts/linux/tests/harness-bootstrap.sh
source "$(dirname "${BASH_SOURCE[0]}")/harness-bootstrap.sh"
native="${SQLITE_WASM_NATIVE_LANE:-${repo}/scripts/linux/ci/lane-native-linux.sh}"
web="${SQLITE_WASM_WEB_LANE:-${repo}/scripts/linux/ci/ci-container-run-web-linux.sh}"
web_build="${SQLITE_WASM_WEB_BUILD:-${repo}/scripts/linux/lib/web-app-build.sh}"

# first_line <file> <fixed-text>: the first line holding the text, or nothing.
first_line() { grep -nF -e "$2" "$1" | head -1 | cut -d: -f1; }

t_case "the wasm is ignored and untracked"
# The checkout belongs to the host's user, and the harness hides the container's own git settings.
t_assert_ok git -c safe.directory='*' -C "${repo}" check-ignore -q web/sqlite3.wasm
t_assert_eq "" "$(git -c safe.directory='*' -C "${repo}" ls-files web/sqlite3.wasm)"

for lane in "${native}" "${web}"; do
  t_case "${lane##*/} fetches before it grades"
  fetch="$(first_line "${lane}" 'setup-sqlite3-wasm.sh')"
  grade="$(first_line "${lane}" 'check_flutter_launcher_artifacts')"
  t_assert_ok test -n "${fetch}"
  t_assert_ok test -n "${grade}"
  t_assert_ok test "${fetch:-0}" -lt "${grade:-0}"
done

t_case "the web build fails a build that lost the wasm, in the lane and the docs site's /app/ alike"
t_assert_ok grep -qE '^[[:space:]]*for artefact in .* sqlite3\.wasm' "${web_build}"
t_assert_ok grep -qE '^omni_web_app_build' "${web}"

t_summary
