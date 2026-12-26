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
# The clone brings a receipt script that notes its arguments and ends as RECEIPT_RC says.
stub git 'if [ "$1" = clone ]; then
  mkdir -p "${@: -1}/scripts/linux"
  printf "%s\n" "printf \"%s \" \"\$@\" > \"${WORK_SEEN}\"; cat >> \"${WORK_SEEN}\"; exit \"\${RECEIPT_RC:-0}\"" > "${@: -1}/scripts/linux/gpu-hand-receipt.sh"
fi'
stub id 'echo "${FAKE_GROUPS:-user render video}"'
stub df 'printf "Avail\n%sG\n" "${FAKE_FREE:-50}"'
for tool in dpkg-deb unsquashfs xvfb-run; do stub "${tool}" 'exit 0'; done
export PATH="${bin}:${PATH}" WORK_SEEN="${work}/seen"
vendor=amd

bash "${script}" 42 "${vendor}" --work "${work}/ok" > "${work}/out" || fail "a good host fails: $(cat "${work}/out")"
[ "$(cat "${WORK_SEEN}")" = "42 ${vendor} --selection all --no-submit --work ${work}/ok/receipt " ] || fail "wrong receipt call: $(cat "${WORK_SEEN}")"
grep -q '^PASSED' "${work}/out" || fail "no verdict"
rc=0; RECEIPT_RC=7 bash "${script}" 42 "${vendor}" --work "${work}/bad" > "${work}/out" || rc=$?
[ "${rc}" -eq 7 ] || fail "a failed receipt ends with ${rc}, not 7"
grep -q '^FAILED with exit code 7' "${work}/out" || fail "a failed receipt is not named"
bash "${script}" 42 "${vendor}" --selection amd-x64 --work "${work}/one" > /dev/null || fail "a selection fails"
grep -q -- "--selection amd-x64 " "${WORK_SEEN}" || fail "the selection is not passed on"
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
[ ! -e "${WORK_SEEN}" ] || fail "--check-only, or a refused host, ran the receipt"
# The card for a WSL run: processor graphics are skipped, and the PCI ids are the card's own.
card() { bash -c 'source "$1/scripts/linux/lib/gpu-script-common.sh"; gpu_first_card' _ "${repo}"; }
agent() { printf '*******\nAgent %s\n*******\n  Device Type:             %s\n  Chip ID:                 %s\n  BDFID:                   %s\n  Memory Properties:       %s\n' "$@"; }
cpu=$(agent 1 CPU '0(0x0)' 0 '') graphics=$(agent 2 GPU '5056(0x13c0)' 4096 APU) gpu=$(agent 3 GPU '30032(0x7550)' 768 '')
[ "$(printf '%s\n' "${cpu}" "${graphics}" "${gpu}" | card)" = '1 7550 0000:03:00.0' ] || fail "the card behind processor graphics is not found"
[ "$(printf '%s\n' "${cpu}" "${gpu}" "${graphics}" | card)" = '0 7550 0000:03:00.0' ] || fail "the card before processor graphics is not found"
if printf '%s\n' "${cpu}" "${graphics}" | card > /dev/null; then fail "processor graphics pass as a card"; fi
# Without AMD's switch, ROCm 10.2 ends a healthy run after a pause.
grep -q -- '-e ROCR_DISABLE_WAIT_TIMEOUT=1' "${repo}/scripts/linux/gpu-hand-receipt.sh" || fail "the AMD run under WSL keeps ROCm's false hang"
printf 'OK: %s\n' "$(basename "$0")"
