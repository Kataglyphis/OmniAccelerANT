#!/usr/bin/env bash
# Prints each navigation route of lib/app_pages.dart, one per line; a table it cannot read fails, so a check never covers nothing.
# Usage: app-page-routes.sh [table] [desktop|web|mobile]; with a target, a page whose runsOn line leaves it out is dropped.
set -euo pipefail
table="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/lib/app_pages.dart}"
target="${2:-}"
# \r?: a Windows checkout with core.autocrlf reads the table with CRLF endings.
routes="$(sed -n "s|^    route: '\(/[A-Za-z]*\)',\r\?\$|\1|p" "$table")"
if [ -z "$routes" ]; then
  echo "app-page-routes: no routes in $table" >&2
  exit 1
fi
if [ -n "$target" ]; then
  # A runsOn line follows its page's route line, before the next page's route.
  routes="$(awk -v want="AppTarget.$target}" -v want2="AppTarget.$target," '
    { sub(/\r$/, "") }
    function flush() { if (route != "" && (on == "" || index(on, want) || index(on, want2))) print route }
    /^    route: '"'"'\/[A-Za-z]*'"'"',$/ { flush(); route = $0; sub(/^    route: '"'"'/, "", route); sub(/'"'"',$/, "", route); on = "" }
    /^    runsOn: / { on = $0 }
    END { flush() }' "$table")"
fi
printf '%s\n' "$routes"
