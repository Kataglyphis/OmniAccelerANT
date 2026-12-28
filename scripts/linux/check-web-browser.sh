#!/usr/bin/env bash
# The built web app in the hub's real Chrome check, with an idle ObservANT fixture instead of a physical camera.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/linux/lib/web-smoke-env.sh
source "$SCRIPT_DIR/lib/web-smoke-env.sh"

# Hash paths are GoRouter's URL strategy; the pages of the web build's table, on the rail or off it, and the footer's.
rail="$(bash "$SCRIPT_DIR/app-page-routes.sh" "" web)"
# A release build has no profiling page, and the error page in its place would pass.
rail="$(grep -vxF -e /profiling <<<"$rail")"
routes=(/)
while IFS= read -r route; do routes+=("/#${route}"); done <<<"$rail"
routes+=(/#/imprint /#/contact /#/privacyPolicy /#/cookieDeclaration /#/declarationOnAccessibility
  /#/copyright /#/openSourceLicenses /#/errorPage)
# The blog's addresses, from when it was part of the app; links to them still arrive.
former_blog=(/#/landingPage /#/aiBlog /#/aiBlog2 /#/rendering /#/blockEntries)

# --routes: the list alone, for the check of the other browsers.
if [[ "${1:-}" == "--routes" ]]; then
  printf '%s\n' "${routes[@]}"
  exit 0
fi

# --remote: the Live page's explicit ObservANT address against a fixture camera; it serves the build itself.
if [[ "${1:-}" == "--remote" ]]; then
  exec node "$SCRIPT_DIR/tests/web-remote-observant.js" "$(antfrastructure_path linux/scripts/check-docs-sidebars.js)" "${2:-build/web}"
fi

# --empty: the Live page with nothing behind it, as on the hosted site, must back off its polls and socket.
server_args=()
if [[ "${1:-}" == "--empty" ]]; then
  server_args=(--empty)
  shift
fi
build_dir="${1:-build/web}"
port="${OMNI_WEB_SMOKE_PORT:-8081}"
base="http://127.0.0.1:${port}"
log="$(mktemp)"
node "$SCRIPT_DIR/tests/web-smoke-server.js" "$build_dir" "$port" "${server_args[@]}" >"$log" 2>&1 &
server=$!
trap 'kill "$server" 2>/dev/null || true; wait "$server" 2>/dev/null || true; cat "$log"; rm -f "$log"' EXIT
wait_for_http "$base/" "web smoke fixture (pid $server)"

if ((${#server_args[@]})); then
  # On a Pi 5 the minute held 12 /healthz requests and 6 socket attempts with the backoff, 19 and 11 without it.
  node "$SCRIPT_DIR/tests/web-empty-page.js" "$(antfrastructure_path linux/scripts/check-docs-sidebars.js)" \
    "$base/#/stream" "${OMNI_WEB_EMPTY_SECONDS:-60}" "${OMNI_WEB_EMPTY_MAX_CAMERA:-16}" "${OMNI_WEB_EMPTY_MAX_SOCKETS:-8}"
  exit 0
fi

# The hub's check passes the error page as well, so where an old address ends is asked here.
node "$SCRIPT_DIR/tests/web-old-addresses.js" "$(antfrastructure_path linux/scripts/check-docs-sidebars.js)" \
  "$base" '#/aboutMe' "${former_blog[@]}"

# The hub rejects every external host, so gstatic.com, googleapis.com and google.com also fail.
node "$(antfrastructure_path linux/scripts/check-live-site.js)" "$base/" "${routes[@]}" \
  --files "$build_dir" --scrolls 10 --settle-ms 2000
