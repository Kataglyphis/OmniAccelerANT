#!/usr/bin/env bash
# omni_stage_spacemit_plugin over a made-up plugin folder; no riscv64 image, no K3.
set -euo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
source "${repo}/scripts/linux/lib/antfrastructure.sh"
source "${repo}/scripts/linux/observant/lib/spacemit-plugin.sh"
work="$(mktemp -d)"; trap 'rm -rf "${work}"' EXIT
root="${work}/root"; bundle="${work}/bundle"
mkdir -p "${root}/lib" "${root}/licenses/spacemit-ep" "${bundle}/lib"
libs=(libonnxruntime_ep_spacemit.so libspacemit_core.so.2 libspert.so.1)
for lib in "${libs[@]}"; do printf '%s' "${lib}" > "${root}/lib/${lib}"; done
printf 'MIT\n' > "${root}/licenses/spacemit-ep/LICENSE"; printf 'spacemit-ep abc\n' > "${root}/provenance.txt"

fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
for unset_root in unset empty; do
  if [ "${unset_root}" = unset ]; then unset ORT_SPACEMIT_EP_ROOT; else export ORT_SPACEMIT_EP_ROOT=""; fi
  omni_stage_spacemit_plugin "${bundle}" || fail "an image without the plugin stops the package"
  [ -z "$(ls -A "${bundle}/lib")" ] && [ ! -e "${bundle}/licenses" ] || fail "an image without the plugin leaves files"
done
export ORT_SPACEMIT_EP_ROOT="${root}"
omni_stage_spacemit_plugin "${bundle}"
for lib in "${libs[@]}"; do cmp "${root}/lib/${lib}" "${bundle}/lib/${lib}"; done
verify_plugin_ep_notices "${root}" "${bundle}/licenses/onnxruntime-ep-spacemit"
rm -r "${bundle}"; mkdir -p "${bundle}/lib"; rm "${root}/lib/libspert.so.1"
if omni_stage_spacemit_plugin "${bundle}" 2>/dev/null; then fail "a plugin without SpacemiT's runtime was packaged"; fi
grep -q '^omni_stage_spacemit_plugin ' "${repo}/scripts/linux/observant/package-observant.sh" || fail "package-observant.sh does not stage the plugin"
printf 'OK: %s\n' "$(basename "$0")"
