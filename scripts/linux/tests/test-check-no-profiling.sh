#!/usr/bin/env bash
# The release check for profiling code over planted snapshots; not covered: the real builds, which the lanes grade.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
check="$root/scripts/linux/check-no-profiling.sh"
work="$(mktemp -d)"
trap 'rm -rf -- "$work"' EXIT

marker="$(sed -n "s/^const String profilingMarker = '\([^']*\)';\r\?\$/\1/p" "$root/lib/src/profiling/trace_export.dart")"
[ -n "$marker" ] || { echo 'FAIL: the app declares no profiling marker' >&2; exit 1; }

printf 'ELF\0%s\0more' "$marker" > "$work/profile.so"
printf 'ELF\0release only\0' > "$work/release.so"

bash "$check" "$work/release.so" >/dev/null || { echo 'FAIL: a clean release snapshot is refused' >&2; exit 1; }
if bash "$check" "$work/profile.so" >/dev/null 2>&1; then
  echo 'FAIL: a release snapshot with profiling code passes' >&2
  exit 1
fi
if bash "$check" "$work/release.so" "$work/profile.so" >/dev/null 2>&1; then
  echo 'FAIL: one dirty snapshot of two passes' >&2
  exit 1
fi
bash "$check" --expect-present "$work/profile.so" >/dev/null || { echo 'FAIL: the positive control fails' >&2; exit 1; }
if bash "$check" --expect-present "$work/release.so" >/dev/null 2>&1; then
  echo 'FAIL: a marker that is gone passes the positive control' >&2
  exit 1
fi
if bash "$check" "$work/absent.so" >/dev/null 2>&1; then
  echo 'FAIL: a missing snapshot passes' >&2
  exit 1
fi

python3 - "$work" <<'PY'
import sys, zipfile, pathlib
work = pathlib.Path(sys.argv[1])
for name in ("profile", "release"):
    with zipfile.ZipFile(work / f"{name}.apk", "w") as apk:
        apk.write(work / f"{name}.so", "lib/arm64-v8a/libapp.so")
PY
bash "$check" --apk "$work/release.apk" >/dev/null || { echo 'FAIL: a clean APK is refused' >&2; exit 1; }
if bash "$check" --apk "$work/profile.apk" >/dev/null 2>&1; then
  echo 'FAIL: an APK with profiling code passes' >&2
  exit 1
fi
if bash "$check" --apk "$work/release.apk" --abi x86_64 >/dev/null 2>&1; then
  echo 'FAIL: an APK without the ABI passes' >&2
  exit 1
fi

: > "$work/none.dart"
if bash "$check" --marker-source "$work/none.dart" "$work/release.so" >/dev/null 2>&1; then
  echo 'FAIL: a check without a marker passes' >&2
  exit 1
fi

rc=0
bash "$check" >/dev/null 2>&1 || rc=$?
[ "$rc" -eq 2 ] || { echo 'FAIL: no file to check must be a usage error' >&2; exit 1; }
echo 'Profiling release check passed'
