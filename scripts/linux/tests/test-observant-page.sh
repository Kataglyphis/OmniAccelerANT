#!/usr/bin/env bash
# omni_observant_page on a stand-in web build, the mirror and the licence list stubbed; not covered: a finished package, which web.yml builds.
set -uo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
# shellcheck source=scripts/linux/tests/harness-bootstrap.sh
source "$(dirname "${BASH_SOURCE[0]}")/harness-bootstrap.sh"
# shellcheck source=scripts/linux/lib/web-app-build.sh
source "${repo}/scripts/linux/lib/web-app-build.sh"
t_workdir

# _page <loader config>: a fresh web build in work/web.
_page() {
  rm -rf "${work}/web" && mkdir -p "${work}/web/canvaskit/webparagraph"
  printf '<head>\n    <meta charset="UTF-8">\n</head>\n' > "${work}/web/index.html"
  printf 'x wimp x\n_flutter.loader.load(%s);\n' "$1" > "${work}/web/flutter_bootstrap.js"
  touch "${work}/web/.last_build_id" "${work}/web/canvaskit/"{skwasm.wasm,wimp.wasm,skwasm.js.symbols}
}
# shellcheck disable=SC2317  # both replace what omni_observant_page calls
omni_web_app_mirror() { printf 'mirror %s\n' "$*" >> "${work}/calls"; return "${MIRROR_RC:-0}"; }
# shellcheck disable=SC2317
python3() { printf 'python3 %s\n' "$*" >> "${work}/calls"; }

t_case "the page gets its marker and its models before the licence list, and loses what no board fetches"
_page '{}'
t_assert_ok omni_observant_page "${work}/web" "${work}/out" the.lock
t_assert_ok omni_is_observant_page "${work}/out"
t_assert_eq "mirror ${work}/out the.lock scripts/web/text-models.lock
python3 -I scripts/licenses/web-license-inventory.py --write --app ${work}/out" "$(cat "${work}/calls")"
t_assert_eq "./.last_build_id
./canvaskit/skwasm.wasm
./flutter_bootstrap.js
./index.html" "$(cd "${work}/out" && find . -type f | LC_ALL=C sort)"

t_case "the web build itself stays as it was"
t_assert_rc 1 omni_is_observant_page "${work}/web"
t_assert_ok test -f "${work}/web/canvaskit/wimp.wasm"

t_case "a loader that asks for a renderer the page leaves out is refused"
_page '{enableWimp: true}'
t_assert_rc 1 omni_observant_page "${work}/web" "${work}/out" the.lock

t_case "a page without the charset line, and a mirror that fails, stop it"
_page '{}'
printf '<head></head>\n' > "${work}/web/index.html"
t_assert_rc 1 omni_observant_page "${work}/web" "${work}/out" the.lock
_page '{}'
MIRROR_RC=1
t_assert_rc 1 omni_observant_page "${work}/web" "${work}/out" the.lock

t_case "both package jobs take the lane's finished page, and no release carries it"
workflow="${repo}/.github/workflows/web.yml"
t_assert_ok grep -q '^omni_observant_page build/web build/observant-web ' "${repo}/scripts/linux/ci/ci-container-run-web-linux.sh"
t_assert_eq 2 "$(grep -c 'name: observant-web$' "${workflow}")"
t_assert_ok grep -qx '            --web-root /workspace/build/observant-web' "${workflow}"
t_assert_ok grep -qx '        --skip observant-web' "${repo}/.github/workflows/release.yml"

t_summary
