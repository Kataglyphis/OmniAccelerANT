#!/usr/bin/env bash
# The profiling page and the Rust core's probes are for debug and profile builds: a release holds neither's marker.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source_root="${SCRIPT_DIR}/../.."
apk=""
abi="arm64-v8a"
expect_present=0
files=()

# shellcheck source=scripts/linux/lib/entry-options.sh
source "${SCRIPT_DIR}/lib/entry-options.sh"
add_library_argument() {
  case "$1" in
    -*) return 1 ;;
    *) files+=("$1") ;;
  esac
}
parse_entry_options '[--expect-present] [--apk FILE [--abi ABI]] [--source-root DIR] [libapp.so|liboxidant.so|main.dart.js|main.dart.wasm...]' \
  add_library_argument '--apk=apk:a path' '--abi=abi:a value' '--source-root=source_root:a path' \
  '+--expect-present=expect_present=1' -- "$@"

# read_marker <source file> <sed pattern>; a source without its marker would let every library pass.
read_marker() {
  local found
  found="$(sed -n "s/^${2}\r\?\$/\1/p" "${source_root}/$1")"
  [ -n "$found" ] || { printf 'Error: no profiling marker in %s\n' "$1" >&2; return 1; }
  printf '%s' "$found"
}
dart_marker="$(read_marker lib/src/profiling/trace_export.dart "const String profilingMarker = '\([^']*\)';")"
rust_marker="$(read_marker third_party/OxidANT/crates/probes/src/lib.rs ' *pub const MARKER: &str = "\([^"][^"]*\)";')"

work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT
names=()
if [ -n "$apk" ]; then
  for library in libapp.so liboxidant.so; do
    unzip -p "$apk" "lib/${abi}/${library}" > "${work}/${library}" 2>/dev/null || {
      printf 'FAIL %s holds no lib/%s/%s\n' "$apk" "$abi" "$library" >&2
      exit 1
    }
    files+=("${work}/${library}")
    names[$((${#files[@]} - 1))]="${apk}:lib/${abi}/${library}"
  done
fi
if [ "${#files[@]}" -eq 0 ]; then
  printf 'Error: name at least one libapp.so or liboxidant.so, or --apk\n' >&2
  exit 2
fi

status=0
for i in "${!files[@]}"; do
  file="${files[$i]}"
  name="${names[$i]:-$file}"
  case "$(basename "$file")" in
    libapp.so | main.dart.js | main.dart.wasm) marker="$dart_marker" ;;
    liboxidant.so) marker="$rust_marker" ;;
    *) printf 'Error: %s is neither the compiled app nor its Rust core\n' "$name" >&2; exit 2 ;;
  esac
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
