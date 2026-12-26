#!/usr/bin/env bash
# gpu-rehearsal.sh over stand-ins for gh, git, id and df: no network, no graphics card.
set -euo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
script="${repo}/scripts/linux/gpu-rehearsal.sh"
work="$(mktemp -d)"; trap 'rm -rf "${work}"' EXIT
bin="${work}/bin"; mkdir -p "${bin}"
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
stub() { printf '#!/usr/bin/env bash\n%s\n' "$2" > "${bin}/$1"; chmod +x "${bin}/$1"; }
sha=0123456789abcdef0123456789abcdef01234567
stub gh "case \"\$1\" in auth) echo token ;; api) echo ${sha} ;; esac"
stub git 'exit 0'
# Stands in for the hub's hand command: it notes its arguments and its stdin, and ends as RECEIPT_RC says.
stub python3 'printf "%s " "$@" > "${WORK_SEEN}"; cat >> "${WORK_SEEN}"; exit "${RECEIPT_RC:-0}"'
stub id 'echo "${FAKE_GROUPS:-user render video}"'
stub df 'printf "Avail\n%sG\n" "${FAKE_FREE:-50}"'
for tool in dpkg-deb unsquashfs xvfb-run; do stub "${tool}" 'exit 0'; done
export PATH="${bin}:${PATH}" WORK_SEEN="${work}/seen"
vendor=amd

bash "${script}" 42 "${vendor}" --work "${work}/ok" > "${work}/out" || fail "a good host fails: $(cat "${work}/out")"
checkout="${work}/ok/checkout"
[ "$(cat "${WORK_SEEN}")" = "${checkout}/third_party/ANTfrastructure/shared/python/gpu_hand_run.py 42 linux-${vendor}-x64 --repository Kataglyphis/OmniAccelerANT --root ${checkout} --no-submit --work ${work}/ok/receipt " ] || fail "wrong receipt call: $(cat "${WORK_SEEN}")"
grep -q '^PASSED' "${work}/out" || fail "no verdict"
rc=0; RECEIPT_RC=7 bash "${script}" 42 "${vendor}" --work "${work}/bad" > "${work}/out" || rc=$?
[ "${rc}" -eq 7 ] || fail "a failed receipt ends with ${rc}, not 7"
grep -q '^FAILED with exit code 7' "${work}/out" || fail "a failed receipt is not named"
bash "${script}" 42 nvidia --copy-cuda --work "${work}/cuda" > /dev/null || fail "--copy-cuda fails"
grep -q -- " linux-nvidia-x64 .* --copy-cuda $" "${WORK_SEEN}" || fail "--copy-cuda is not passed on"
# Piped in as over SSH, the receipt script must not swallow the rest of the script.
bash -s -- 42 "${vendor}" --work "${work}/piped" < "${script}" > "${work}/out" || fail "the piped script fails"
grep -q '^PASSED' "${work}/out" || fail "the piped script stops before its verdict"
rm "${WORK_SEEN}"
if FAKE_FREE=19 bash "${script}" 42 "${vendor}" --work "${work}/full" 2> "${work}/err"; then fail "a full disk passes"; fi
grep -q '20 GB must be free' "${work}/err" || fail "a full disk is not named"
# Under WSL the card comes through /dev/dxg, which needs no group.
if [ ! -e /dev/dxg ]; then
  if FAKE_GROUPS='user video' bash "${script}" 42 amd --work "${work}/group" 2> "${work}/err"; then fail "a user outside render passes"; fi
  grep -q 'group render' "${work}/err" || fail "the missing group is not named"
fi
bash "${script}" 42 "${vendor}" --work "${work}/check" --check-only > /dev/null
[ ! -e "${WORK_SEEN}" ] || fail "--check-only ran the receipt"
printf 'OK: %s\n' "$(basename "$0")"
