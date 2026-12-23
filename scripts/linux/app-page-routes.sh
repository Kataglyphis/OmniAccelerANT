#!/usr/bin/env bash
# Prints each navigation route of lib/app_pages.dart, or of [table], for every target or only [desktop|web|hosted|board|mobile]; an unreadable table fails.
set -euo pipefail
table="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/app_pages.dart}"
target="${2:-}"
# \r?: Windows checkouts read CRLF; a page behind an `if` in the table is indented two more.
routes="$(sed -n "s|^    \(  \)\?route: '\(/[A-Za-z]*\)',\r\?\$|\2|p" "$table")"
if [ -z "$routes" ]; then
  echo "app-page-routes: no routes in $table" >&2
  exit 1
fi
if [ -n "$target" ]; then
  # A runsOn set, on one line or wrapped by the formatter, follows its page's route line, before the next page's route.
  routes="$(awk -v want="AppTarget.$target}" -v want2="AppTarget.$target," '
    { sub(/\r$/, "") }
    function flush() { if (route != "" && (on == "" || index(on, want) || index(on, want2))) print route }
    /^    (  )?route: '"'"'\/[A-Za-z]*'"'"',$/ { flush(); route = $0; sub(/^ *route: '"'"'/, "", route); sub(/'"'"',$/, "", route); on = "" }
    /^    (  )?runsOn: / { on = $0; wrapped = !/}/; next }
    wrapped { on = on $0; wrapped = !/}/ }
    END { flush() }' "$table")"
fi
# The public site has its own page at a route the others share.
awk '!seen[$0]++' <<<"$routes"
