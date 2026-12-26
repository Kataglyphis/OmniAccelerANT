#!/usr/bin/env bash
# The release page is the apt repository: apt follows releases/latest/download to the newest release's own files.
set -euo pipefail

usage() {
  cat <<'USAGE'
Usage: make-apt-lists.sh DEB_DIR OUT_DIR

Writes what apt needs beside the release's .deb files into OUT_DIR:
  Packages.gz              every package below DEB_DIR
  InRelease                its checksums, signed
  omni-accelerant.sources  what a computer puts into /etc/apt/sources.list.d, with the public key inside

APT_SIGNING_KEY   the armoured private key; it must belong to omni-accelerant.asc beside this script.
                  Without it a throwaway key signs, except on main, where the run fails.
APT_REPOSITORY    the address in omni-accelerant.sources, for tests.
USAGE
}
case "${1:-}" in -h|--help) usage; exit 0 ;; esac
[ "$#" -eq 2 ] || { usage >&2; exit 2; }

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repository="${APT_REPOSITORY:-https://github.com/Kataglyphis/OmniAccelerANT/releases/latest/download}"
debs="$(cd "$1" && pwd)"
mkdir -p "$2"
out="$(cd "$2" && pwd)"
work="$(mktemp -d)"
export GNUPGHOME="${work}/gnupg"
trap 'gpgconf --kill all >/dev/null 2>&1 || true; rm -rf "${work}"' EXIT
mkdir -m 700 "${GNUPGHOME}"
mkdir "${work}/pool" "${work}/lists"

# A release holds all its files in one folder, so two packages of one name would be one.
while IFS= read -r -d '' deb; do
  [ ! -e "${work}/pool/${deb##*/}" ] || { echo "two packages are named ${deb##*/}" >&2; exit 1; }
  ln -s "${deb}" "${work}/pool/${deb##*/}"
done < <(find "${debs}" -type f -name '*.deb' -print0 | sort -z)
[ -n "$(ls -A "${work}/pool")" ] || { echo "no .deb below ${debs}" >&2; exit 1; }

fingerprint() { gpg --batch --with-colons "$@" | awk -F: '$1 == "fpr" { print $10; exit }'; }
if [ -n "${APT_SIGNING_KEY:-}" ]; then
  gpg --batch --quiet --import <<< "${APT_SIGNING_KEY}"
  key="$(fingerprint --list-secret-keys)"
  # Installed computers trust only the committed key; another one would lock them out of every update.
  committed="$(fingerprint --show-keys "${APT_PUBLIC_KEY:-${here}/omni-accelerant.asc}")"
  [ "${key}" = "${committed}" ] || { echo "APT_SIGNING_KEY is ${key:-no key}, not the committed ${committed}" >&2; exit 1; }
elif [ "${GITHUB_REF:-}" = refs/heads/main ]; then
  echo "APT_SIGNING_KEY is missing; a release is never signed with a throwaway key" >&2
  exit 1
else
  echo "APT_SIGNING_KEY is missing; signing with a throwaway key" >&2
  gpg --batch --quiet --passphrase '' --quick-generate-key 'OmniAccelerANT throwaway' ed25519 sign never
  key="$(fingerprint --list-secret-keys)"
fi

for deb in "${work}"/pool/*.deb; do
  printf 'Filename: %s\nSize: %s\nSHA256: %s\n' "${deb##*/}" "$(stat -Lc %s "${deb}")" "$(sha256sum < "${deb}" | cut -d' ' -f1)"
  dpkg-deb -f "${deb}"
  echo
done > "${work}/lists/Packages"
gzip -9nk "${work}/lists/Packages"
architectures="$(sed -n 's/^Architecture: //p' "${work}/lists/Packages" | sort -u | xargs)"
{
  printf 'Origin: Kataglyphis\nLabel: OmniAccelerANT\nSuite: stable\nArchitectures: %s\n' "${architectures}"
  printf 'Date: %s\nSHA256:\n' "$(LC_ALL=C date -u '+%a, %d %b %Y %H:%M:%S UTC')"
  for list in Packages Packages.gz; do
    printf ' %s %s %s\n' "$(sha256sum < "${work}/lists/${list}" | cut -d' ' -f1)" "$(stat -c %s "${work}/lists/${list}")" "${list}"
  done
} > "${work}/Release"
gpg --batch --yes --local-user "${key}" --digest-algo SHA512 --clearsign --output "${out}/InRelease" "${work}/Release"
cp "${work}/lists/Packages.gz" "${out}/Packages.gz"
{
  printf 'Types: deb\nURIs: %s\nSuites: ./\nSigned-By:\n' "${repository}"
  gpg --batch --armor --export "${key}" | sed 's/^$/./; s/^/ /'
} > "${out}/omni-accelerant.sources"
echo "apt lists for $(grep -c '^Package:' "${work}/lists/Packages") packages (${architectures}), signed by ${key}"
