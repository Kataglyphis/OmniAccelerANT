#!/usr/bin/env bash
# A real apt reads the lists from a stand-in for GitHub's redirects; nothing is installed and no root is needed.
set -uo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
# shellcheck source=scripts/linux/tests/harness-bootstrap.sh
source "$(dirname "${BASH_SOURCE[0]}")/harness-bootstrap.sh"
make_lists="${APT_LISTS_SCRIPT:-${repo}/scripts/linux/apt/make-apt-lists.sh}"
work="$(mktemp -d)"
server=''
trap '[ -z "${server}" ] || kill "${server}" 2>/dev/null; GNUPGHOME="${work}/gnupg" gpgconf --kill all 2>/dev/null; rm -rf "${work}"' EXIT
unset APT_SIGNING_KEY GITHUB_REF
arch="$(dpkg --print-architecture)"

# deb <name> <version> <folder>
deb() {
  local root="${work}/root-$1-$2"
  mkdir -p "${root}/DEBIAN" "$3"
  printf 'Package: %s\nVersion: %s\nArchitecture: %s\nMaintainer: test <test@example.invalid>\nDescription: test\n' \
    "$1" "$2" "${arch}" > "${root}/DEBIAN/control"
  dpkg-deb --root-owner-group -b "${root}" "$3/$1_$2_${arch}.deb" >/dev/null
}
deb omni-accelerant 2.0.0 "${work}/debs/a"
deb omni-observant 2.0.0 "${work}/debs/b"

# /latest/download/<file> redirects to /download/v2.0.0/<file>, as GitHub does.
cat > "${work}/server.py" <<'PY'
import functools, http.server, sys
class Handler(http.server.SimpleHTTPRequestHandler):
    def do_GET(self):
        if self.path.startswith('/latest/download/'):
            self.send_response(302)
            self.send_header('Location', '/download/v2.0.0/' + self.path.rsplit('/', 1)[1])
            self.send_header('Content-Length', '0')
            self.end_headers()
        else:
            super().do_GET()
    def log_message(self, *args): pass
server = http.server.ThreadingHTTPServer(('127.0.0.1', 0), functools.partial(Handler, directory=sys.argv[1]))
print(server.server_port, flush=True)
server.serve_forever()
PY
release="${work}/www/download/v2.0.0"
mkdir -p "${release}"
python3 -I "${work}/server.py" "${work}/www" > "${work}/port" &
server=$!
for _ in $(seq 50); do [ -s "${work}/port" ] && break; sleep 0.1; done
port="$(cat "${work}/port")"
export APT_REPOSITORY="http://127.0.0.1:${port}/latest/download"

# A computer of its own for apt, with 1.0.0 of the app installed.
mkdir -p "${work}/apt/state/lists/partial" "${work}/apt/cache/archives/partial" "${work}/apt/sources"
printf 'Package: omni-accelerant\nStatus: install ok installed\nVersion: 1.0.0\nArchitecture: %s\nMaintainer: test\nDescription: test\n\n' \
  "${arch}" > "${work}/apt/status"
run_apt() {
  (cd "${work}/apt" && apt-get -q -o Dir::State="${work}/apt/state" -o Dir::State::status="${work}/apt/status" \
    -o Dir::Cache="${work}/apt/cache" -o Dir::Etc::sourcelist=/dev/null -o Dir::Etc::sourceparts="${work}/apt/sources" \
    -o APT::Sandbox::User="$(id -un)" -o Acquire::http::Proxy=DIRECT -o APT::Update::Error-Mode=any "$@" 2>&1)
}

t_case 'apt trusts the signed lists, offers the upgrade and downloads both packages'
t_assert_ok bash "${make_lists}" "${work}/debs" "${release}"
cp "${work}"/debs/*/*.deb "${release}/"
cp "${release}/omni-accelerant.sources" "${work}/apt/sources/"
t_assert_ok run_apt update
t_assert_contains "$(run_apt -s upgrade)" 'Inst omni-accelerant [1.0.0] (2.0.0' 'no upgrade offered'
t_assert_ok run_apt download omni-accelerant omni-observant
t_assert_ok cmp "${work}/debs/b/omni-observant_2.0.0_${arch}.deb" "${work}/apt/omni-observant_2.0.0_${arch}.deb"

t_case 'apt refuses lists that another key signed'
t_assert_ok bash "${make_lists}" "${work}/debs" "${release}"
# Lists written within the same second look unchanged to apt, which would then keep the trusted ones.
rm -rf "${work}/apt/state/lists"
mkdir -p "${work}/apt/state/lists/partial"
t_assert_fails run_apt update
t_assert_contains "$(run_apt update)" NO_PUBKEY

t_case 'main never signs with a throwaway key'
t_assert_fails env GITHUB_REF=refs/heads/main bash "${make_lists}" "${work}/debs" "${work}/main"

t_case 'only the committed key signs a release'
export GNUPGHOME="${work}/gnupg"
mkdir -m 700 "${GNUPGHOME}"
for name in one two; do
  gpg --batch --quiet --passphrase '' --quick-generate-key "${name}" ed25519 sign never 2>/dev/null
  gpg --batch --armor --export "=${name}" > "${work}/${name}.asc"
done
APT_SIGNING_KEY="$(gpg --batch --armor --export-secret-keys '=one')"
export APT_SIGNING_KEY
unset GNUPGHOME
t_assert_ok env APT_PUBLIC_KEY="${work}/one.asc" GITHUB_REF=refs/heads/main bash "${make_lists}" "${work}/debs" "${work}/signed"
t_assert_fails env APT_PUBLIC_KEY="${work}/two.asc" bash "${make_lists}" "${work}/debs" "${work}/signed"
unset APT_SIGNING_KEY

t_case 'two packages of one name are refused, and so is an empty folder'
mkdir -p "${work}/twice/a" "${work}/twice/b" "${work}/none"
cp "${work}/debs/a/"*.deb "${work}/twice/a/"
cp "${work}/debs/a/"*.deb "${work}/twice/b/"
t_assert_fails bash "${make_lists}" "${work}/twice" "${work}/out"
t_assert_fails bash "${make_lists}" "${work}/none" "${work}/out"

t_summary
