#!/usr/bin/env bash
# test-observant-update.sh: the camera updater, for a .deb and (--user) for a user install, against a local stand-in for GitHub's releases and tiny fake packages; root, in a container.
set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/linux/lib/antfrastructure.sh
source "${here}/../lib/antfrastructure.sh"
_harness="$(antfrastructure_path linux/scripts/lib/test-harness.sh)" || exit 1
# shellcheck source=third_party/ANTfrastructure/linux/scripts/lib/test-harness.sh
source "${_harness}"
updater="${here}/package/omni-observant-update"
if [ "$(id -u)" -ne 0 ] || ! command -v dpkg >/dev/null || ! command -v python3 >/dev/null; then
  printf 'test-observant-update.sh needs root, dpkg and python3 (it installs fake packages)\n' >&2
  exit 2
fi
# Never on a real camera: the fake packages would replace the installed ObservANT.
if dpkg-query -W -f='${Version}' omni-observant >/dev/null 2>&1 && [ ! -e /var/lib/omni-observant-update-test ]; then
  printf 'omni-observant is installed here; run this in a throwaway container\n' >&2
  exit 2
fi
mkdir -p /var/lib/omni-observant-update-test

work="$(mktemp -d)"
arch="$(dpkg --print-architecture)"
# The user install's side runs as uid 1001, which cannot enter root's mktemp directories.
user_home="$(mktemp -d)"
user_tools="$(mktemp -d)"
chmod 755 "${user_tools}"
chown 1001:1001 "${user_home}"
cleanup() {
  umount "${work}/small" 2>/dev/null
  [ -n "${server:-}" ] && kill "${server}" 2>/dev/null
  dpkg -P omni-observant >/dev/null 2>&1 || true
  rm -rf "${work}" "${user_home}" "${user_tools}" /var/lib/omni-observant-update-test
}
trap cleanup EXIT

# A package named omni-observant at <version> for <arch>, with a marker; [ok|broken] is what its /healthz says once installed, [MB] its size, [KB] the Installed-Size it claims.
fake_deb() {
  local root="${work}/pkg-$1-$2"
  mkdir -p "${root}/DEBIAN" "${root}/usr/share/omni-observant-update-test"
  printf '%s\n' "$1" > "${root}/usr/share/omni-observant-update-test/version"
  printf 'Package: omni-observant\nVersion: %s\nArchitecture: %s\nMaintainer: test <t@t>\nDescription: fake\n' \
    "$1" "$2" > "${root}/DEBIAN/control"
  [ "${4:-0}" = 0 ] || head -c "${4}000000" /dev/urandom > "${root}/usr/share/omni-observant-update-test/payload"
  [ -z "${5:-}" ] || printf 'Installed-Size: %s\n' "$5" >> "${root}/DEBIAN/control"
  if [ -n "${3:-}" ]; then
    printf '#!/bin/sh\nprintf %%s %s > %s\n' "$(health_body "$3")" "${work}/www/healthz" > "${root}/DEBIAN/postinst"
    chmod 755 "${root}/DEBIAN/postinst"
  fi
  dpkg-deb --root-owner-group --build "${root}" "${work}/omni-observant_$1_$2.deb" >/dev/null
}

# releases/<latest>: what /releases/latest points at; releases/download/v<version>/: the assets.
publish() {
  local version="$1" dir="${work}/www/releases/download/v$1"
  mkdir -p "${dir}"
  cp "${work}/omni-observant_${version}_${2:-${arch}}.deb" "${dir}/"
  (cd "${dir}" && sha256sum -- *.deb > SHA256SUMS)
  printf '%s' "${version}" > "${work}/www/latest"
}

# /healthz's body for a fake that comes up ok or broken.
health_body() { if [ "$1" = ok ]; then printf "'{\"ok\":true}'"; else printf "'{\"ok\":false}'"; fi; }

# A release tarball whose observant, asked for --install --user, installs itself and the version it carries; [ok|broken] as for fake_deb.
fake_tar() {
  local root="${work}/tar-$1/omni-observant"
  mkdir -p "${root}/share/omni-observant"
  printf '%s\n' "$1" > "${root}/share/omni-observant/version"
  cat > "${root}/observant" <<'STUB'
#!/bin/sh
[ "$*" = "--install --user" ] || exit 2
mkdir -p "$HOME/.local/opt/omni-observant" && cp -r "$(dirname "$0")/." "$HOME/.local/opt/omni-observant/"
STUB
  if [ -n "${2:-}" ]; then
    printf 'printf %%s %s > %s\n' "$(health_body "$2")" "${user_home}/healthz" >> "${root}/observant"
  fi
  chmod 755 "${root}/observant"
  tar -C "${work}/tar-$1" -czf "${work}/omni-observant-$1-linux-${arch}.tar.gz" omni-observant
}

publish_tar() {
  local dir="${work}/www/releases/download/v$1"
  mkdir -p "${dir}"
  cp "${work}/omni-observant-$1-linux-${arch}.tar.gz" "${dir}/"
  (cd "${dir}" && sha256sum -- *.tar.gz > SHA256SUMS)
  printf '%s' "$1" > "${work}/www/latest"
}

cat > "${work}/server.py" <<'EOF'
import http.server, os, sys
root = sys.argv[1]
class Releases(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *a, **k):
        super().__init__(*a, directory=root, **k)
    # "HTTP 500", "drop" (half of the file, then a cut connection) or "no size", for the assets named in <root>/trouble.
    def trouble(self):
        path = os.path.join(root, "trouble")
        kind, _, name = open(path).read().partition(":") if os.path.exists(path) else ("", "", "")
        return kind if name and self.path.endswith(name) else ""
    def do_HEAD(self):
        if self.trouble() == "no size":
            self.send_response(200)
            self.end_headers()
        else:
            super().do_HEAD()
    def do_GET(self):
        trouble = self.trouble()
        if trouble == "HTTP 500":
            self.send_error(500)
        elif trouble:
            data = open(os.path.join(root, self.path.lstrip("/")), "rb").read()
            self.send_response(200)
            if trouble == "drop":
                self.send_header("Content-Length", str(len(data)))
                data = data[: len(data) // 2]
            self.end_headers()
            self.wfile.write(data)
        elif self.path == "/releases/latest":
            latest = os.path.join(root, "latest")
            self.send_response(302)
            plain = os.path.join(root, "latest-plain")
            if os.path.exists(latest):
                target = "/releases/tag/v" + open(latest).read()
            elif os.path.exists(plain):
                target = "/releases/tag/" + open(plain).read()
            else:
                target = "/releases"
            self.send_header("Location", target)
            self.end_headers()
        elif self.path.startswith("/releases/tag/") or self.path == "/releases":
            self.send_response(200)
            self.end_headers()
            self.wfile.write(b"release page")
        else:
            super().do_GET()
    def log_message(self, *a):
        pass
http.server.ThreadingHTTPServer(("127.0.0.1", int(sys.argv[2])), Releases).serve_forever()
EOF
mkdir -p "${work}/www"
port=$((20000 + RANDOM % 20000))
python3 "${work}/server.py" "${work}/www" "${port}" &
server=$!
for _ in $(seq 50); do curl -fs -o /dev/null "http://127.0.0.1:${port}/releases" && break; sleep 0.1; done
export OMNI_OBSERVANT_RELEASES="http://127.0.0.1:${port}/releases"
# The fakes' /healthz is a file the server hands out; seconds, not the board's minute and a half.
export OMNI_OBSERVANT_HEALTHZ="http://127.0.0.1:${port}/healthz" OMNI_OBSERVANT_HEALTH_WAIT=2 OMNI_OBSERVANT_HEALTH_POLL=0.2

# Where the service's CacheDirectory= would be, so nothing of a run outside this directory counts.
cache="${work}/cache"
export CACHE_DIRECTORY="${cache}"
installed() { dpkg-query -W -f='${Version}' omni-observant 2>/dev/null; }
# Without a HOME, as systemd starts the nightly service.
update() { env -u HOME bash "${updater}" >"${work}/update.log" 2>&1; }
# update_fails <reason>: the run exits 1, neither 0 nor curl's own code, and says why.
update_fails() {
  local rc=0
  update || rc=$?
  [ "${rc}" -eq 1 ] || return 1
  grep -q "$1" "${work}/update.log"
}
trouble() { printf '%s:%s' "$1" "$2" > "${work}/www/trouble"; }
no_trouble() { rm -f "${work}/www/trouble"; }
kept_debs() { find "${cache}" -name '*.deb' -printf '%f\n' 2>/dev/null; }
# check <name> <command...>: one assertion, run in this shell; a failed one shows the updater's log.
check() {
  local rc=0
  t_case "$1"
  "${@:2}" || rc=$?
  t_assert_eq 0 "${rc}" "exit code"
  if [ "${rc}" -ne 0 ]; then sed 's/^/      /' "${work}/update.log"; fi
  return 0
}

check "with nothing installed, it does nothing" bash -c "OMNI_OBSERVANT_RELEASES=http://127.0.0.1:1 bash '${updater}' >'${work}/update.log' 2>&1"

fake_deb 1.0.0 "${arch}"
dpkg -i "${work}/omni-observant_1.0.0_${arch}.deb" >/dev/null
check "with no release out, it does nothing" update
check "and says so" grep -q 'no ObservANT release' "${work}/update.log"
printf '1.0.0+1' > "${work}/www/latest-plain"
check "a latest release from before the v tags does nothing" update
check "and installs nothing" test "$(installed)" = 1.0.0
rm "${work}/www/latest-plain"
fake_deb 1.1.0 "${arch}"
publish 1.1.0
check "a newer release installs" update
check "and is the installed version now" test "$(installed)" = 1.1.0
check "and says what it did" grep -q 'installing omni-observant 1.1.0 over 1.0.0' "${work}/update.log"
check "and keeps the installed .deb alone in the cache, to go back to" test "$(kept_debs)" = "omni-observant_1.1.0_${arch}.deb"

check "the same release again changes nothing" update
check "and says it is up to date" grep -q 'is up to date' "${work}/update.log"

fake_deb 1.0.5 "${arch}"
publish 1.0.5
check "an older release is no downgrade" update
check "the version stays" test "$(installed)" = 1.1.0

fake_deb 1.2.0 "${arch}"
publish 1.2.0
printf '0000000000000000000000000000000000000000000000000000000000000000  omni-observant_1.2.0_%s.deb\n' "${arch}" \
  > "${work}/www/releases/download/v1.2.0/SHA256SUMS"
check "a package that fails its checksum is not installed" update_fails 'does not match the release'
check "the version stays after a bad checksum" test "$(installed)" = 1.1.0

other=riscv64
[ "${arch}" = riscv64 ] && other=arm64
fake_deb 1.3.0 "${other}"
publish 1.3.0 "${other}"
check "a release without this architecture's package is no error" update
check "and leaves the version alone" test "$(installed)" = 1.1.0
check "and says why" grep -q "has no omni-observant_1.3.0_${arch}.deb" "${work}/update.log"

printf '=== a download that fails ===\n'
fake_deb 1.3.1 "${arch}" "" 3
publish 1.3.1
deb="omni-observant_1.3.1_${arch}.deb"
trouble drop "${deb}"
check "a dropped connection fails the update and says so" update_fails "cannot download .*${deb}: curl: (18)"
trouble 'HTTP 500' "${deb}"
check "a server error fails the update and says so" update_fails "cannot download .*${deb}: curl: (22).* 500"
trouble 'HTTP 500' SHA256SUMS
check "a server error on the checksums fails it too" update_fails 'cannot download .*SHA256SUMS'
no_trouble
rm "${work}/www/releases/download/v1.3.1/SHA256SUMS"
check "a release without checksums is not installed" update_fails 'has no SHA256SUMS'
publish 1.3.1
check "an unreachable GitHub fails the update" bash -c "! OMNI_OBSERVANT_RELEASES=http://127.0.0.1:1 bash '${updater}' >'${work}/update.log' 2>&1"
check "and names the address" grep -q 'cannot ask http://127.0.0.1:1/latest' "${work}/update.log"
mkdir -p "${work}/small" && mount -t tmpfs -o size=2m tmpfs "${work}/small" || exit 2
CACHE_DIRECTORY="${work}/small"
check "a full disk fails the update before the download, naming the space" update_fails "downloading ${deb} needs 53 MB free in ${work}/small/update, which has 2 MB"
trouble 'no size' "${deb}"
check "a small disk is refused even when the server names no size" update_fails 'needs 50 MB free'
no_trouble
CACHE_DIRECTORY="${cache}"
umount "${work}/small"
check "none of them installed anything or left a download" test "$(installed) $(kept_debs)" = "1.1.0 omni-observant_1.1.0_${arch}.deb"
fake_deb 1.3.2 "${arch}" "" 0 900000000000
publish 1.3.2
check "a package too large for /opt is not installed" update_fails 'installing 1.3.2 needs 921600050 MB free in /opt'
check "and the version stays" test "$(installed)" = 1.1.0

printf '=== the health check after an install ===\n'
fake_deb 1.4.0 "${arch}" ok
publish 1.4.0
check "a board that did not answer before is not judged" update
check "and keeps the new version" test "$(installed)" = 1.4.0
check "and says it was not judged" grep -q 'did not answer ok at .* before the update' "${work}/update.log"
fake_deb 1.5.0 "${arch}" broken
publish 1.5.0
# The rollback uses the kept .deb: the release it came from is gone.
rm -r "${work}/www/releases/download/v1.4.0"
check "a release that does not come up ok fails the update" bash -c "! bash '${updater}' >'${work}/update.log' 2>&1"
check "and the version before is put back" test "$(installed)" = 1.4.0
check "and says so" grep -q 'putting 1.4.0 back and skipping 1.5.0' "${work}/update.log"
check "and remembers the version" test "$(cat /var/lib/omni-observant-update/skipped-version)" = 1.5.0
check "the next night skips that version" update
check "and says why" grep -q 'skipping 1.5.0: it failed its health check' "${work}/update.log"
check "and stays on the version that works" test "$(installed)" = 1.4.0
check "whose .deb is still the one kept" test "$(kept_debs)" = "omni-observant_1.4.0_${arch}.deb"
fake_deb 1.6.0 "${arch}" ok
publish 1.6.0
check "the release after it installs and stays" update
check "as the installed version" test "$(installed)" = 1.6.0
check "and is judged ok" grep -q 'omni-observant 1.6.0 answers ok' "${work}/update.log"
# A .deb installed by hand left no copy: the way back is downloaded first, and a failed download stops the update.
rm "${cache}"/*.deb
fake_deb 1.7.0 "${arch}" broken
publish 1.7.0
trouble drop "omni-observant_1.6.0_${arch}.deb"
check "without the way back the update does not start" update_fails "cannot download .*omni-observant_1.6.0_${arch}.deb"
check "and the version stays" test "$(installed)" = 1.6.0
no_trouble
check "with it, a broken release is put back" update_fails 'putting 1.6.0 back and skipping 1.7.0'
check "to the version before, now kept" test "$(installed) $(kept_debs)" = "1.6.0 omni-observant_1.6.0_${arch}.deb"
rm -f "${work}/www/healthz" /var/lib/omni-observant-update/skipped-version

printf '=== an install that fails ===\n'
# deb_with_postinst <version>: a fake whose postinst is stdin.
deb_with_postinst() {
  local root="${work}/pkg-$1-${arch}"
  mkdir -p "${root}/DEBIAN"
  cat > "${root}/DEBIAN/postinst"
  chmod 755 "${root}/DEBIAN/postinst"
  fake_deb "$1" "${arch}"
  publish "$1"
}
state() { dpkg-query -W -f='${db:Status-Status} ${Version}' omni-observant; }
deb_with_postinst 1.8.0 <<<$'#!/bin/sh\nexit 1'
check "a package that does not install fails the update" update_fails 'did not install; putting 1.6.0 back and skipping 1.8.0'
check "and the version before is whole again" test "$(state)" = "installed 1.6.0"
check "the next night skips it" update
check "and says so" grep -q 'skipping 1.8.0' "${work}/update.log"
rm -f /var/lib/omni-observant-update/skipped-version
fake_deb 1.8.1 "${arch}"
publish 1.8.1
python3 -c 'import fcntl, sys, time
f = open("/var/lib/dpkg/lock", "w"); fcntl.lockf(f, fcntl.LOCK_EX); print("held", flush=True); time.sleep(60)' > "${work}/lock.log" &
holder=$!
for _ in $(seq 50); do grep -q held "${work}/lock.log" && break; sleep 0.1; done
check "while apt holds dpkg's lock, the update only waits for the next run" update_fails '1.6.0 is untouched, and the next run tries again'
kill "${holder}"
wait "${holder}" 2>/dev/null
check "and skips nothing" test ! -e /var/lib/omni-observant-update/skipped-version
check "the next run installs it" update
check "as the installed version" test "$(state)" = "installed 1.8.1"

deb_with_postinst 1.9.0 <<<$'#!/bin/sh\n[ -e /var/lib/omni-observant-update-test/ready ]'
dpkg -i "${work}/omni-observant_1.9.0_${arch}.deb" >/dev/null 2>&1
check "a half installed newest version is not called up to date" bash -c "! env -u HOME bash '${updater}' >'${work}/update.log' 2>&1"
check "and is named" grep -q '1.9.0 is only half installed (half-configured)' "${work}/update.log"
touch /var/lib/omni-observant-update-test/ready
check "the next run finishes it" update
check "so it is whole" test "$(state)" = "installed 1.9.0"

# The package's own setup, as postinst calls it.
root="${work}/pkg-1.10.0-${arch}"
install -D -m 755 "${here}/package/observant-install" "${root}/opt/omni-observant/libexec/observant-install"
mkdir -p "${root}/opt/omni-observant/share/omni-observant"
printf '# fake settings\n' > "${root}/opt/omni-observant/share/omni-observant/observant.toml"
deb_with_postinst 1.10.0 <<<$'#!/bin/sh\nset -e\n/opt/omni-observant/libexec/observant-install setup'
check "the real setup installs without a HOME" update
check "and leaves the package whole" test "$(state)" = "installed 1.10.0"
check "with its settings file" test -f /etc/omni-accelerant/observant.toml
dpkg -r omni-observant >/dev/null 2>&1
check "a removed package is not installed again" update
check "and the run says it is not installed" grep -q 'is not installed as a .deb' "${work}/update.log"

printf '=== --user, a user install ===\n'
user_version="${user_home}/.local/opt/omni-observant/share/omni-observant/version"
user_installed() { cat "${user_version}" 2>/dev/null; }
user_update() {
  setpriv --reuid=1001 --regid=1001 --clear-groups env -i HOME="${user_home}" PATH="${1:-/usr/bin:/bin}" \
    OMNI_OBSERVANT_RELEASES="${OMNI_OBSERVANT_RELEASES}" OMNI_OBSERVANT_HEALTHZ="${OMNI_OBSERVANT_HEALTHZ}" \
    OMNI_OBSERVANT_HEALTH_WAIT=2 OMNI_OBSERVANT_HEALTH_POLL=0.2 bash "${updater}" --user >"${work}/update.log" 2>&1
}
user_update_fails() { if ! user_update "$@"; then return 0; fi; return 1; }
check "with no user install, it does nothing" user_update
check "and says so" grep -q 'not installed as a user install' "${work}/update.log"
mkdir -p "$(dirname "${user_version}")" && printf '2.0.0\n' > "${user_version}" && chown -R 1001:1001 "${user_home}"
fake_tar 2.1.0
publish_tar 2.1.0
check "a newer release's tarball installs for the user" user_update
check "and is the user's version now" test "$(user_installed)" = 2.1.0
check "and it worked on disk, leaving no download behind" test ! -e "${user_home}/.cache/omni-observant/update"
check "the same release again changes nothing" user_update
check "and says it is up to date" grep -q 'is up to date' "${work}/update.log"
fake_tar 2.2.0
publish_tar 2.2.0
printf '0000000000000000000000000000000000000000000000000000000000000000  omni-observant-2.2.0-linux-%s.tar.gz\n' "${arch}" \
  > "${work}/www/releases/download/v2.2.0/SHA256SUMS"
check "a tarball that fails its checksum is not installed" user_update_fails
check "the user's version stays after a bad checksum" test "$(user_installed)" = 2.1.0
# A distro without dpkg: the same tools, minus dpkg, so versions compare with sort -V.
for tool in /usr/bin/* /bin/*; do
  case "$(basename "${tool}")" in dpkg*) continue ;; esac
  [ -f "${tool}" ] && ln -sfn "${tool}" "${user_tools}/$(basename "${tool}")"
done
printf '2.9.0\n' > "${user_version}"
fake_tar 2.10.0
publish_tar 2.10.0
check "without dpkg, 2.10.0 is still newer than 2.9.0" user_update "${user_tools}"
check "and installs" test "$(user_installed)" = 2.10.0

# uid 1001 cannot enter root's work directory, so its fakes write /healthz in its home and the server follows a link.
printf '{"ok":true}' > "${user_home}/healthz" && chown 1001:1001 "${user_home}/healthz"
ln -sfn "${user_home}/healthz" "${work}/www/healthz"
fake_tar 2.11.0 broken
publish_tar 2.11.0
check "a user install that does not come up ok fails the update" user_update_fails
check "and the user's version before is put back" test "$(user_installed)" = 2.10.0
check "and the version is remembered for the user" test "$(cat "${user_home}/.local/state/omni-observant/skipped-version")" = 2.11.0
check "the next night skips it for the user too" user_update
check "and the user stays on the version that works" test "$(user_installed)" = 2.10.0

t_summary
