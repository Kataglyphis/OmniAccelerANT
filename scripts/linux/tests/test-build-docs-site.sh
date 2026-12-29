#!/usr/bin/env bash
# build-docs-site.sh: the hosted app's settings carry no STUN server, the app lands at /app/ on the assistant with ORT Web staged and its models mirrored beside it, and docs.yml isolates and live-checks it.
set -uo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
# shellcheck source=scripts/linux/tests/harness-bootstrap.sh
source "$(dirname "${BASH_SOURCE[0]}")/harness-bootstrap.sh"
script="${BUILD_DOCS_SITE_SCRIPT:-${repo}/scripts/linux/build-docs-site.sh}"
t_workdir

eval "$(t_fn_src "${script}" hosted_webrtc_settings)"
# _field <file> <python expression over s>: one value of the JSON file, printed by Python.
_field() { python3 -I -c "import json, sys; s = json.load(open(sys.argv[1])); print($2)" "$1"; }

t_case "the hosted settings drop every STUN server and keep everything else"
cp "${repo}/assets/settings/webrtc_settings.json" "${work}/settings.json"
t_assert_ok hosted_webrtc_settings "${work}/settings.json"
t_assert_eq "[]" "$(_field "${work}/settings.json" 's["stunServers"]')"
t_assert_eq "$(_field "${repo}/assets/settings/webrtc_settings.json" '{k: v for k, v in s.items() if k != "stunServers"}')" \
  "$(_field "${work}/settings.json" '{k: v for k, v in s.items() if k != "stunServers"}')"

t_case "the app is built for /app/ and copied into the site's app/, the checkout's settings restored on exit"
t_assert_ok grep -qx 'BASE_HREF=/app/' "${script}"
t_assert_ok grep -qx 'APP_DEFINES=(--dart-define=OMNI_START_ROUTE=/aiPlayground)' "${script}"
t_assert_ok grep -qx 'omni_web_app_build --base-href "${BASE_HREF}" "${APP_DEFINES\[@\]}"' "${script}"
t_assert_ok grep -qx 'APP_DIR="${SITE_DIR}/app"' "${script}"
t_assert_ok grep -q '^trap .*cp "${settings_backup}" "${WEBRTC_SETTINGS}"' "${script}"
t_assert_ok grep -q 'names ${built_stun} STUN server(s)' "${script}"

t_case "the image's ORT Web builds are staged into the app by the shared mirror, after its models"
lib="${repo}/scripts/linux/lib/web-app-build.sh"
mirror_body="$(sed -n '/^omni_web_app_mirror() {$/,/^}$/p' "${lib}")"
t_assert_ok grep -qx '  python3 -I "$(antfrastructure_path linux/scripts/lib/stage-ort-web.py)" --out "${app}"' <<<"${mirror_body}"
t_assert_eq 1 "$(grep -c 'stage-ort-web.py' <<<"${mirror_body}")"

t_case "the web license inventory and then the offline worker's file list end the site build, and the web build alike"
t_assert_eq 'python3 -I scripts/licenses/web-license-inventory.py --write --app "${APP_DIR}"
python3 -I scripts/linux/web-offline-files.py --app "${APP_DIR}"' "$(grep -v '^[[:space:]]*\(#.*\)\?$' "${script}" | tail -n 2)"
t_assert_eq '  python3 -I scripts/licenses/web-license-inventory.py --write --app build/web || return 1
  python3 -I scripts/linux/web-offline-files.py --app build/web || return 1' \
  "$(sed -n '/^omni_web_app_build() {$/,/^}$/p' "${lib}" | grep -v '^ *#' | tail -n 3 | head -n 2)"

t_case "the web build refuses profiling code, for the lane and the public site alike"
t_assert_ok grep -qx '  bash scripts/linux/check-no-profiling.sh build/web/main.dart.js build/web/main.dart.wasm || return 1' "${lib}"

# job <workflow> <id>: that job's lines.
job() { awk -v id="  $2:" '$0 == id { on = 1; next } on && /^  [a-z]/ { exit } on' "${repo}/.github/workflows/$1.yml"; }

t_case "docs.yml and release.yml build through it, have the hub isolate app/, and publish nothing on the way"
for site in "$(job docs docs)" "$(job release docs-site)"; do
  for line in 'command: bash scripts/linux/build-docs-site.sh' 'isolated-apps: app' 'publish: false'; do
    t_assert_ok grep -qx "      ${line}" <<<"${site}"
  done
done

t_case "release.yml publishes the site that it or its candidate built, and the hub checks /app/ live"
t_assert_contains "$(job release release)" "needs.docs-site.result == 'success'"
# shellcheck disable=SC2016
t_assert_contains "$(job release take-site)" 'run-id: ${{ needs.finished.outputs.run || github.run_id }}'
t_assert_contains "$(job release take-site)" "needs.finished.outputs.run != ''"
publish_site="$(job release publish-site)"
t_assert_contains "${publish_site}" "!cancelled() && needs.take-site.result == 'success'"
t_assert_ok grep -qx '      isolated-apps: app' <<<"${publish_site}"
t_assert_ok grep -qx '      live-url: https://kataglyphisinferenceengine.jonasheinle.de' <<<"${publish_site}"

t_case "develop's demo is its own site under /develop/, with its own saved data, published from develop alone"
develop_body="$(sed -n '/^--develop)$/,/^\t;;$/p' "${script}")"
t_assert_contains "${develop_body}" 'BASE_HREF=/develop/app/'
t_assert_contains "${develop_body}" 'APP_DEFINES+=(--dart-define=OMNI_STORAGE_SCOPE=.develop)'
t_assert_eq 2 "$(bash "${script}" --other >/dev/null 2>&1; echo $?)" "an unknown argument is refused"
demo="$(sed -n '/^  develop-demo:$/,$p' "${repo}/.github/workflows/docs.yml")"
t_assert_contains "${demo}" 'command: bash scripts/linux/build-docs-site.sh --develop'
t_assert_contains "${demo}" 'server-dir: develop'
t_assert_contains "${demo}" 'site-name: develop-demo'
t_assert_contains "${demo}" 'link-allow: docs/develop-demo-links.allow'
# docs.yml runs after a merge only, so a file new to the page would turn develop red.
page="$(grep -oE '(src|href)="[^"$:]+"' "${repo}/web/index.html" | cut -d'"' -f2 | sort -u)"
allowed="$(sed -n 's#^missing\tdevelop/app/##p' "${repo}/docs/develop-demo-links.allow" | sort -u)"
t_assert_eq "${page}" "${allowed}" "docs/develop-demo-links.allow names each file web/index.html loads, and no other"
t_assert_contains "${demo}" "if: github.ref != 'refs/heads/main' && github.event_name != 'schedule'"
t_assert_contains "${demo}" 'live-url: https://kataglyphisinferenceengine.jonasheinle.de/develop'

t_case "the native app's locked detector is mirrored into the copied app, before anything after the copy can list it"
t_assert_ok grep -qx 'MODELS_LOCK="third_party/OxidANT/resources/models/models.lock"' "${script}"
copied="$(grep -nx 'cp -R build/web "${APP_DIR}"' "${script}" | cut -d: -f1)"
mirrored="$(grep -nx 'omni_web_app_mirror "${APP_DIR}" "${MODELS_LOCK}" "${TEXT_MODELS_LOCK}"' "${script}" | cut -d: -f1)"
t_assert_eq "$((copied + 2))" "${mirrored:-none}" "the mirror runs right after the copy, which would delete an earlier models/"
t_assert_ok grep -qxF '    --model "${models_lock}" "$(locked_model_name "${models_lock}")" \' <<<"${mirror_body}"
t_assert_eq 0 "$(grep -c '^  *omni_web_app_mirror ' "${lib}")" "ObservANT's page hides the pages that would use the mirror, so its packages go without"

t_case "the playground's browser models are mirrored in the same call, SmolLM2 first, unpacked from their lock with their release's texts"
t_assert_ok grep -qx 'TEXT_MODELS_LOCK="scripts/web/text-models.lock"' "${script}"
smollm2="$(grep -nxF '    --genai "${text_lock}" smollm2_135m_instruct-web.tar.xz smollm2_135m_instruct_web \' <<<"${mirror_body}" | cut -d: -f1)"
qwen3="$(grep -nxF '    --genai "${text_lock}" qwen3_0_6b-cpu.tar.xz qwen3_0_6b || return 1' <<<"${mirror_body}" | cut -d: -f1)"
t_assert_eq "$((${smollm2:-0} + 1))" "${qwen3:-none}" "Qwen3 right after SmolLM2, the worker's default as the manifest's first text model"
t_assert_eq 3 "$(grep -c 'smollm2_135m_instruct_web-v1/' "${repo}/scripts/web/text-models.lock")" "the archive, its LICENSE and its NOTICE from one ModelANT release"
t_assert_eq 3 "$(grep -c 'qwen3_0_6b-v1/' "${repo}/scripts/web/text-models.lock")" "Qwen3's archive, LICENSE and NOTICE from one ModelANT release"

t_summary
