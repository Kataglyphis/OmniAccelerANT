#!/usr/bin/env bash
# build-docs-site.sh [--develop]: the docs site with the browser app in app/; --develop builds only the app, for /develop/. See docs/source/browser-port.md#hosting
set -euo pipefail

_docs_site_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/linux/lib/ci-lane-libs.sh
source "${_docs_site_dir}/lib/ci-lane-libs.sh"
# shellcheck source=scripts/linux/lib/web-app-build.sh
source "${_docs_site_dir}/lib/web-app-build.sh"
# shellcheck source=scripts/linux/observant/lib/locked-model.sh
source "${_docs_site_dir}/observant/lib/locked-model.sh"

SITE_DIR=".docs-markdown/html"
BASE_HREF=/app/
APP_DEFINES=(--dart-define=OMNI_START_ROUTE=/aiPlayground)
case "${1:-}" in
'') ;;
--develop)
	SITE_DIR=".docs-markdown/develop"
	BASE_HREF=/develop/app/
	# Both demos share one origin: develop's saved data must never reach the released app.
	APP_DEFINES+=(--dart-define=OMNI_STORAGE_SCOPE=.develop)
	;;
*)
	echo "Usage: build-docs-site.sh [--develop]" >&2
	exit 2
	;;
esac
APP_DIR="${SITE_DIR}/app"
MODELS_LOCK="third_party/OxidANT/resources/models/models.lock"
TEXT_MODELS_LOCK="scripts/web/text-models.lock"
WEBRTC_SETTINGS="assets/settings/webrtc_settings.json"

# hosted_webrtc_settings <file>: the settings without STUN servers; the public app asks no third party for a visitor's address.
hosted_webrtc_settings() {
	python3 -I - "$1" <<'PY'
import json
import sys

path = sys.argv[1]
with open(path, encoding="utf-8") as f:
    settings = json.load(f)
settings["stunServers"] = []
with open(path, "w", encoding="utf-8") as f:
    json.dump(settings, f, indent="\t")
    f.write("\n")
PY
}

if [[ "${BASE_HREF}" == /app/ ]]; then
	bash "${_docs_site_dir}/generate-docs.sh"
else
	mkdir -p "${SITE_DIR}"
	cp "${_docs_site_dir}/../web/develop-demo.html" "${SITE_DIR}/index.html"
fi

omni_ci_enter_workspace
flutter_lane_prepare_env "${FLUTTER_DIR:-/opt/flutter}"
export_toolchain_env
bash "$(antfrastructure_path linux/scripts/05-frameworks/flutter/setup-sqlite3-wasm.sh)" "$PWD"

# Before the build, so the service worker's hash list names the bytes the site serves; the checkout's file comes back after.
settings_backup="$(mktemp)"
cp "${WEBRTC_SETTINGS}" "${settings_backup}"
trap 'cp "${settings_backup}" "${WEBRTC_SETTINGS}"; rm -f "${settings_backup}"' EXIT
hosted_webrtc_settings "${WEBRTC_SETTINGS}"

# The static host has no ObservANT, so the showcase opens on the local-AI page instead of the camera.
omni_web_app_build --base-href "${BASE_HREF}" "${APP_DEFINES[@]}"

built_stun="$(python3 -I -c 'import json, sys; print(len(json.load(open(sys.argv[1]))["stunServers"]))' \
	"build/web/assets/${WEBRTC_SETTINGS}")"
if [[ "${built_stun}" != 0 ]]; then
	echo "Error: build/web/assets/${WEBRTC_SETTINGS} names ${built_stun} STUN server(s); the hosted app sets none." >&2
	exit 1
fi

rm -rf "${APP_DIR}"
cp -R build/web "${APP_DIR}"
# The models and ORT Web, before anything lists the app's files.
omni_web_app_mirror "${APP_DIR}" "${MODELS_LOCK}" "${TEXT_MODELS_LOCK}"
echo "[Info] The web app is in ${APP_DIR}, served at ${BASE_HREF}"

# After everything else: the licences page lists every file the app ships, so anything staged into the app goes above this line.
python3 -I scripts/licenses/web-license-inventory.py --write --app "${APP_DIR}"
# Last: the offline worker lists the inventory's files too.
python3 -I scripts/linux/web-offline-files.py --app "${APP_DIR}"
