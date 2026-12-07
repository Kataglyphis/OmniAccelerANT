#!/usr/bin/env bash
# The page-table route reader and its web-check caller; not covered: whether the built site serves each route, which check-web-browser.sh proves.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
reader="$root/scripts/linux/app-page-routes.sh"
work="$(mktemp -d)"
trap 'rm -rf -- "$work"' EXIT

routes="$(bash "$reader")"
for route in /stream /cameraSettings /device /aiPlayground /landingPage /aboutMe; do
  grep -qxF -e "$route" <<<"$routes" || { echo "FAIL: $route is not read from the table" >&2; exit 1; }
done

printf "    route: '/onlyThis',\n" > "$work/table.dart"
[ "$(bash "$reader" "$work/table.dart")" = /onlyThis ] || { echo 'FAIL: the reader ignores its table' >&2; exit 1; }

printf "    route: '/crlf',\r\n" > "$work/crlf.dart"
[ "$(bash "$reader" "$work/crlf.dart")" = /crlf ] || { echo 'FAIL: a CRLF table loses its routes' >&2; exit 1; }

: > "$work/empty.dart"
if bash "$reader" "$work/empty.dart" 2>/dev/null; then
  echo 'FAIL: a table with no routes must fail' >&2
  exit 1
fi

web="$(bash "$reader" "" web)"
grep -qxF -e /cameraSettings <<<"$web" || { echo 'FAIL: the web rail lost the ObservANT settings page' >&2; exit 1; }
grep -qxF -e /device <<<"$web" || { echo 'FAIL: the web rail lost the Web Serial Device page (TP-W8.5)' >&2; exit 1; }
if grep -qxF -e /device <<<"$(bash "$reader" "" mobile)"; then
  echo 'FAIL: the Android rail lists the Device page, which has no serial port there' >&2
  exit 1
fi
printf "    route: '/a',\n    runsOn: {AppTarget.desktop},\n    route: '/b',\r\n    route: '/c',\n    runsOn: {AppTarget.web, AppTarget.desktop},\n" > "$work/targets.dart"
[ "$(bash "$reader" "$work/targets.dart" web | tr '\n' ' ')" = '/b /c ' ] || { echo 'FAIL: a runsOn line does not narrow the web rail' >&2; exit 1; }
[ "$(bash "$reader" "$work/targets.dart" desktop | tr '\n' ' ')" = '/a /b /c ' ] || { echo 'FAIL: a page lost a target its runsOn names' >&2; exit 1; }
[ "$(bash "$reader" "$work/targets.dart" mobile)" = /b ] || { echo 'FAIL: a page without runsOn must run everywhere' >&2; exit 1; }

caller="$root/scripts/linux/check-web-browser.sh"
grep -qF -e 'app-page-routes.sh' "$caller" || { echo 'FAIL: the web check does not read the table' >&2; exit 1; }
grep -qF -e 'app-page-routes.sh" "" web)' "$caller" || { echo 'FAIL: the web check visits pages the web build does not route' >&2; exit 1; }
if grep -qF -e '/#/cameraSettings' "$caller"; then
  echo 'FAIL: the web check keeps its own copy of a table route' >&2
  exit 1
fi
echo 'Page-table routes passed'
