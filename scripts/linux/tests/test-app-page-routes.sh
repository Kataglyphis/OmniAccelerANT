#!/usr/bin/env bash
# The page-table route reader and its web-check caller; not covered: whether the built site serves each route, which check-web-browser.sh proves.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
reader="$root/scripts/linux/app-page-routes.sh"
work="$(mktemp -d)"
trap 'rm -rf -- "$work"' EXIT

routes="$(bash "$reader")"
for route in /stream /imageDetection /cameraSettings /aiPlayground /speechToText /device /profiling /aboutMe; do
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
grep -qxF -e /cameraSettings <<<"$web" || { echo 'FAIL: the web build lost the ObservANT settings page' >&2; exit 1; }
grep -qxF -e /imageDetection <<<"$web" || { echo 'FAIL: the web build lost the photo page, which is off the rail' >&2; exit 1; }
grep -qxF -e /device <<<"$web" || { echo 'FAIL: the web build lost the Web Serial Devices page (TP-W8.5)' >&2; exit 1; }
hosted="$(bash "$reader" "" hosted)"
[ "$(grep -cxF -e /stream <<<"$hosted")" = 1 ] || { echo 'FAIL: the public site has not exactly one Live page' >&2; exit 1; }
if grep -qxF -e /cameraSettings <<<"$hosted"; then
  echo 'FAIL: the public site lists the ObservANT settings page, where no ObservANT answers' >&2
  exit 1
fi
if grep -qxF -e /device <<<"$(bash "$reader" "" mobile)"; then
  echo 'FAIL: the Android app lists the Devices page, which has no serial port there' >&2
  exit 1
fi
if grep -qxE -e '/(imageDetection|aiPlayground)' <<<"$(bash "$reader" "" board)"; then
  echo 'FAIL: the board lists a page that needs a model in the browser (TP-W8.7)' >&2
  exit 1
fi
printf "    route: '/a',\n    runsOn: {AppTarget.desktop},\n    route: '/b',\r\n    route: '/c',\n    runsOn: {AppTarget.web, AppTarget.desktop},\n" > "$work/targets.dart"
[ "$(bash "$reader" "$work/targets.dart" web | tr '\n' ' ')" = '/b /c ' ] || { echo 'FAIL: a runsOn line does not narrow the web pages' >&2; exit 1; }
[ "$(bash "$reader" "$work/targets.dart" desktop | tr '\n' ' ')" = '/a /b /c ' ] || { echo 'FAIL: a page lost a target its runsOn names' >&2; exit 1; }
printf "    route: '/a',\n    runsOn: {\n      AppTarget.desktop,\n      AppTarget.web,\n    },\n    route: '/b',\n    runsOn: {AppTarget.board},\n" > "$work/wrapped.dart"
[ "$(bash "$reader" "$work/wrapped.dart" web)" = /a ] || { echo 'FAIL: a runsOn set wrapped over lines is not read' >&2; exit 1; }
[ "$(bash "$reader" "$work/wrapped.dart" mobile)" = '' ] || { echo 'FAIL: a wrapped runsOn set does not narrow the pages' >&2; exit 1; }
[ "$(bash "$reader" "$work/targets.dart" mobile)" = /b ] || { echo 'FAIL: a page without runsOn must run everywhere' >&2; exit 1; }

printf "    route: '/a',\n  if (flag)\n    AppPage(\n      route: '/cond',\n      runsOn: {AppTarget.desktop},\n    route: '/z',\n" > "$work/cond.dart"
[ "$(bash "$reader" "$work/cond.dart" | tr '\n' ' ')" = '/a /cond /z ' ] || { echo 'FAIL: a page behind an if is not read' >&2; exit 1; }
[ "$(bash "$reader" "$work/cond.dart" web | tr '\n' ' ')" = '/a /z ' ] || { echo 'FAIL: a page behind an if lost its runsOn' >&2; exit 1; }
grep -qxF -e /profiling <<<"$web" || { echo 'FAIL: the web build lost the profiling page' >&2; exit 1; }

# Each of these tables has a page the reader would otherwise leave out without a word.
page="  AppPage(\n    route: '/a',\n    runsOn: {AppTarget.web},\n  ),\n"
printf "$page" > "$work/readable.dart"
[ "$(bash "$reader" "$work/readable.dart" web)" = /a ] || { echo 'FAIL: a readable page is refused' >&2; exit 1; }
printf "$page  AppGroup(\n    pages: [\n      AppPage(\n        route: '/nested',\n      ),\n" > "$work/nested.dart"
printf "$page  AppPage(\n    route: someRoute,\n  ),\n" > "$work/named-route.dart"
printf "$page  AppPage(\n    route: '/b',\n    runsOn: someTargets,\n  ),\n" > "$work/named-targets.dart"
printf "$page  AppPage(\n    route: '/b',\n    runsOn: {...browserTargets},\n  ),\n" > "$work/spread-targets.dart"
printf "$page  AppPage(\n    route: '/b',\n    runsOn: {\n      AppTarget.desktop,\n      ...browserTargets,\n    },\n  ),\n" > "$work/spread-wrapped.dart"
for unreadable in nested named-route named-targets spread-targets spread-wrapped; do
  if bash "$reader" "$work/$unreadable.dart" web >/dev/null 2>&1; then
    echo "FAIL: a table with an unreadable page passes: $unreadable" >&2
    exit 1
  fi
done

caller="$root/scripts/linux/check-web-browser.sh"
grep -qF -e 'app-page-routes.sh' "$caller" || { echo 'FAIL: the web check does not read the table' >&2; exit 1; }
grep -qF -e 'app-page-routes.sh" "" web)' "$caller" || { echo 'FAIL: the web check visits pages the web build does not route' >&2; exit 1; }
grep -qF -e 'grep -vxF -e /profiling ' "$caller" || { echo 'FAIL: the web check visits the profiling page, which a release build lacks' >&2; exit 1; }
if grep -qF -e '/#/cameraSettings' "$caller"; then
  echo 'FAIL: the web check keeps its own copy of a table route' >&2
  exit 1
fi
visited="$(bash "$caller" --routes)"
for route in /cameraSettings /imageDetection; do
  grep -qxF -e "/#$route" <<<"$visited" || { echo "FAIL: the web check does not open $route" >&2; exit 1; }
done
[ -z "$(sort <<<"$visited" | uniq -d)" ] || { echo 'FAIL: the web check opens a page twice' >&2; exit 1; }
# The blog's old addresses are no pages: where each one ends is a check of its own.
for old in /landingPage /aiBlog /aiBlog2 /rendering /blockEntries; do
  if grep -qxF -e "/#$old" <<<"$visited"; then
    echo "FAIL: the web check opens $old as a page of the app" >&2
    exit 1
  fi
  grep -qE -e "^former_blog=\(.*/#${old}[ )]" "$caller" || { echo "FAIL: the web check does not ask where $old leads" >&2; exit 1; }
done
grep -qF -e "\"\$base\" '#/aboutMe' \"\${former_blog[@]}\"" "$caller" || { echo 'FAIL: the web check does not want the old addresses on /aboutMe' >&2; exit 1; }
echo 'Page-table routes passed'
