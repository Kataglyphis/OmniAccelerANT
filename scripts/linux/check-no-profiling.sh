#!/usr/bin/env bash
# The profiling page is for debug and profile builds: a release Dart snapshot must not hold its marker.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
marker_source="${SCRIPT_DIR}/../../lib/src/profiling/trace_export.dart"
apk=""
abi="arm64-v8a"
expect_present=0
files=()

# shellcheck source=scripts/linux/lib/entry-options.sh
source "${SCRIPT_DIR}/lib/entry-options.sh"
add_snapshot_argument() {
  case "$1" in
    -*) return 1 ;;
    *) files+=("$1") ;;
  esac
}
parse_entry_options '[--expect-present] [--apk FILE [--abi ABI]] [--marker-source FILE] [libapp.so...]' add_snapshot_argument \
  '--apk=apk:a path' '--abi=abi:a value' '--marker-source=marker_source:a path' \
  '+--expect-present=expect_present=1' -- "$@"

marker="$(sed -n "s/^const String profilingMarker = '\([^']*\)';\r\?\$/\1/p" "$marker_source")"
[ -n "$marker" ] || { printf 'Error: no profilingMarker in %s\n' "$marker_source" >&2; exit 1; }

work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT
names=()
if [ -n "$apk" ]; then
  unzip -p "$apk" "lib/${abi}/libapp.so" > "${work}/libapp.so" 2>/dev/null || {
    printf 'FAIL %s holds no lib/%s/libapp.so\n' "$apk" "$abi" >&2
    exit 1
  }
  files+=("${work}/libapp.so")
  names[$((${#files[@]} - 1))]="${apk}:lib/${abi}/libapp.so"
fi
if [ "${#files[@]}" -eq 0 ]; then
  printf 'Error: name at least one libapp.so, or --apk\n' >&2
  exit 2
fi

status=0
for i in "${!files[@]}"; do
  file="${files[$i]}"
  name="${names[$i]:-$file}"
  if [ ! -f "$file" ]; then
    printf 'FAIL no file at %s\n' "$name" >&2
    status=1
    continue
  fi
  present=0
  grep -qaF -e "$marker" -- "$file" && present=1
  if [ "$present" != "$expect_present" ]; then
    if [ "$present" = 1 ]; then
      printf 'FAIL %s holds the profiling code of a debug or profile build\n' "$name" >&2
    else
      printf 'FAIL %s lacks the profiling marker, so this check proves nothing about a release build\n' "$name" >&2
    fi
    status=1
  elif [ "$present" = 1 ]; then
    printf 'ok   %s holds the profiling code\n' "$name"
  else
    printf 'ok   %s holds no profiling code\n' "$name"
  fi
done
exit "$status"
