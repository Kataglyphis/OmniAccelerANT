#!/usr/bin/env bash
# The release check for profiling code over planted libraries; not covered: the real builds, which the lanes grade.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
check="$root/scripts/linux/check-no-profiling.sh"
work="$(mktemp -d)"
trap 'rm -rf -- "$work"' EXIT

fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
# passes|refuses <what must not happen> <arguments of the check...>
passes() { bash "$check" "${@:2}" >/dev/null || fail "$1"; }
refuses() { if bash "$check" "${@:2}" >/dev/null 2>&1; then fail "$1"; fi; }
usage_error() {
  local rc=0
  bash "$check" "${@:2}" >/dev/null 2>&1 || rc=$?
  [ "$rc" -eq 2 ] || fail "$1 (exit $rc)"
}

dart_marker="$(sed -n "s/^const String profilingMarker = '\([^']*\)';\r\?\$/\1/p" "$root/lib/src/profiling/trace_export.dart")"
rust_marker="$(sed -n 's/^ *pub const MARKER: &str = "\([^"][^"]*\)";\r\?$/\1/p' "$root/third_party/OxidANT/crates/probes/src/lib.rs")"
[ -n "$dart_marker" ] || fail 'the app declares no profiling marker'
[ -n "$rust_marker" ] || fail 'the Rust core declares no profiling marker'

profile="$work/profile" release="$work/release"
mkdir "$profile" "$release" "$work/swapped"
printf 'ELF\0%s\0more' "$dart_marker" > "$profile/libapp.so"
printf 'ELF\0%s\0more' "$rust_marker" > "$profile/liboxidant.so"
printf 'ELF\0release only\0' | tee "$release/libapp.so" > "$release/liboxidant.so"
cp "$profile/libapp.so" "$work/swapped/liboxidant.so"
for web in main.dart.js main.dart.wasm; do
  cp "$profile/libapp.so" "$profile/$web"
  cp "$release/libapp.so" "$release/$web"
done

passes 'clean release libraries are refused' "$release/libapp.so" "$release/liboxidant.so"
passes 'a clean web build is refused' "$release/main.dart.js" "$release/main.dart.wasm"
passes 'the positive control fails' --expect-present "$profile/libapp.so" "$profile/liboxidant.so"
for library in libapp.so liboxidant.so main.dart.js main.dart.wasm; do
  refuses "a release $library with profiling code passes" "$profile/$library"
  refuses "a dirty $library passes behind a clean library" "$release/libapp.so" "$profile/$library"
  refuses "a $library whose marker is gone passes the positive control" --expect-present "$release/$library"
done
refuses 'the Rust library passes the positive control with the app marker' --expect-present "$work/swapped/liboxidant.so"
refuses 'a missing library passes' "$work/absent/libapp.so"

python3 - "$work" <<'PY'
import pathlib
import sys
import zipfile

work = pathlib.Path(sys.argv[1])
apks = {
    "clean": ("release", "release"),
    "app": ("profile", "release"),
    "core": ("release", "profile"),
    "no-core": ("release", None),
}
for name, sources in apks.items():
    with zipfile.ZipFile(work / f"{name}.apk", "w") as apk:
        for library, source in zip(("libapp.so", "liboxidant.so"), sources):
            if source:
                apk.write(work / source / library, f"lib/arm64-v8a/{library}")
PY
passes 'a clean APK is refused' --apk "$work/clean.apk"
refuses 'an APK with the profiling page passes' --apk "$work/app.apk"
refuses 'an APK with the Rust probes passes' --apk "$work/core.apk"
refuses 'an APK without the Rust library passes' --apk "$work/no-core.apk"
refuses 'an APK without the ABI passes' --apk "$work/clean.apk" --abi x86_64

mkdir -p "$work/source/lib/src/profiling" "$work/source/third_party/OxidANT/crates/probes/src"
cp "$root/lib/src/profiling/trace_export.dart" "$work/source/lib/src/profiling/"
printf 'pub const MARKER: &str = "";\n' > "$work/source/third_party/OxidANT/crates/probes/src/lib.rs"
refuses 'a check without a marker passes' --source-root "$work/source" "$release/libapp.so"

usage_error 'no library to check must be a usage error'
usage_error 'a library without a marker of its own must be a usage error' "$work/source/lib/src/profiling/trace_export.dart"
echo 'Profiling release check passed'
