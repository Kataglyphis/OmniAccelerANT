#!/usr/bin/env bash
# What a phone shows, asks for and compares at an update: the APK's name, its permissions and the key that signed it.
set -euo pipefail

app="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/android/app"
apk=""
label=""
permissions="${app}/apk-permissions.txt"
certificate="${app}/release-certificate.sha256"
require_release_key=0
# shellcheck source=scripts/linux/lib/entry-options.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib/entry-options.sh"
parse_entry_options '--apk FILE --label NAME [--require-release-key] [--permissions FILE] [--certificate FILE]' '' \
  '--apk=apk:a path' '--label=label:a name' '--permissions=permissions:a path' \
  '--certificate=certificate:a path' '+--require-release-key=require_release_key=1' -- "$@"

if [ -z "$apk" ] || [ -z "$label" ]; then
  printf 'Error: --apk and --label are required\n' >&2
  exit 2
fi
for file in "$apk" "$permissions" "$certificate"; do
  [ -f "$file" ] || { printf 'Error: no file at %s\n' "$file" >&2; exit 1; }
done

# build_tool <name>: from PATH, else from the newest build tools of the image's SDK.
build_tool() {
  command -v "$1" || printf '%s/%s\n' "$(printf '%s\n' "${ANDROID_HOME:?ANDROID_HOME is not set}"/build-tools/* | sort -V | tail -n 1)" "$1"
}
# entries <file>: its lines without comments and blanks.
entries() { sed -e 's/#.*//' -e 's/[[:space:]]//g' -e '/^$/d' "$1"; }

rc=0
bad() {
  printf 'FAIL %s\n' "$1" >&2
  rc=1
}

aapt2="$(build_tool aapt2)"
shown="$("$aapt2" dump badging "$apk" | sed -n "s/^application-label:'\(.*\)'\$/\1/p")"
[ "$shown" = "$label" ] || bad "the phone shows the app as '${shown}', not '${label}'"

asked="$("$aapt2" dump permissions "$apk" | sed -nE "s/^uses-permission[^:]*: name='([^']+)'.*/\1/p" | sort -u)"
if ! difference="$(diff <(entries "$permissions" | sort -u) <(printf '%s\n' "$asked"))"; then
  printf '%s\n' "$difference" | grep '^[<>]' >&2
  bad "the APK's permissions differ from ${permissions##*/} (< listed, > in the APK): remove one in AndroidManifest.xml, or list why it stays"
fi

signer="$("$(build_tool apksigner)" verify --print-certs "$apk")"
found="$(sed -nE 's/.*certificate SHA-256 digest: ([0-9a-f]{64}).*/\1/p' <<< "$signer" | sort -u)"
pinned="$(entries "$certificate" | tr -d ':' | tr 'A-F' 'a-f')"
if [ -n "$pinned" ] && [[ ! "$pinned" =~ ^[0-9a-f]{64}$ ]]; then
  bad "${certificate##*/} holds no SHA-256: '${pinned}'"
elif [[ ! "$found" =~ ^[0-9a-f]{64}$ ]]; then
  bad "the APK has not one signer: '${found}'"
elif [[ "$signer" == *'CN=Android Debug'* ]]; then
  printf 'APK signer: a debug key (%s); no phone takes the next build as an update of this one\n' "$found"
  [ "$require_release_key" -eq 0 ] || bad "a release must not be debug-signed: the lane got no release key (docs/source/platforms.md § The APK's signing key)"
elif [ -z "$pinned" ]; then
  printf 'APK signer: the release key (%s), which %s does not name yet\n' "$found" "${certificate##*/}"
  [ "$require_release_key" -eq 0 ] || bad "a release needs its signer pinned: write ${found} into ${certificate##*/}"
elif [ "$found" != "$pinned" ]; then
  bad "signed by ${found}, but ${certificate##*/} pins ${pinned}: every phone would refuse the update"
else
  printf 'APK signer: the pinned release key (%s)\n' "$found"
fi

[ "$rc" -ne 0 ] || printf 'APK identity OK: %s, %s permission(s)\n' "$label" "$(wc -l <<< "$asked")"
exit "$rc"
