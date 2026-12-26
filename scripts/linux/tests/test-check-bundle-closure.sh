#!/usr/bin/env bash
# check-bundle-closure.sh on synthetic bundles: when it runs the G6 ORT census, and that G6 decides.
set -u
TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/linux/lib/antfrastructure.sh
source "${TESTS_DIR}/../lib/antfrastructure.sh"
_harness="$(antfrastructure_path linux/scripts/tests/test-harness.sh)" || exit 1
# shellcheck source=third_party/ANTfrastructure/linux/scripts/tests/test-harness.sh
source "${_harness}"
# shellcheck source=scripts/linux/tests/fixture-common.sh
source "${TESTS_DIR}/fixture-common.sh"
antfrastructure_source linux/scripts/tests/synthetic-elf-fixture.sh || exit 1
# shellcheck source=scripts/linux/lib/bundle-runtime.sh
source "${TESTS_DIR}/../lib/bundle-runtime.sh"
GATE="${TESTS_DIR}/../check-bundle-closure.sh"
# The synthetic bundles hold x64's plugin set; --arch x64 keeps an arm64 host from asking for libcamera.
PY="$(command -v python3 || command -v python)"

_work="$(mktemp -d)"
trap 'rm -rf "${_work}"' EXIT

# The consumer probe expects DT_STRSZ; the shared fixture keeps that choice explicit.
_elf() { t_write_synthetic_elf "${PY}" --strsz "$@"; }
CHAIN_SRC=/opt/onnxruntime/onnxruntime/core/session/inference_session.cc
WINML_SRC='C:\__w\1\s\onnxruntime\core\session\inference_session.cc'
# Real liboxidant.so bytes: rustc packs &str literals without NULs, so the marker sits inside other text.
OXIDANT_RUN='Failed to run ONNX model (ort)internal error: entered unreachable code: invalid Once state/opt/onnxruntime/onnxruntime/core//workspace/third_party/OxidANT/crates/inferenceresourcesmodelsdeim_dfine_n_coco.onnxModel returned no outputs'

# _bundle <name> : a bundle holding only the GStreamer plugins the gate requires; prints its root.
_bundle() {
  local root="${_work}/$1" plugin
  for plugin in "${GST_BUNDLED_PLUGIN_NAMES[@]}"; do _elf "${root}/lib/gstreamer-1.0/libgst${plugin}.so" "" ""; done
  printf '%s' "${root}"
}
_gate() { KATAGLYPHIS_ORT_PROVIDER='' bash "${GATE}" --arch x64 --bundle-dir "$1" --ort-reference "${_ref}/lib" 2>&1; }
_gate_rc() { KATAGLYPHIS_ORT_PROVIDER='' t_rc bash "${GATE}" --arch x64 --bundle-dir "$1" --ort-reference "${_ref}/lib"; }

_ref="${_work}/ref"
_elf "${_ref}/lib/libonnxruntime.so.1" "" "" "${CHAIN_SRC}" OrtGetApiBase

t_case "glibc's libraries are the host's or the loader's, by the hub's list"
_glibc_is_system() { local name; for name in "${GLIBC_SONAMES[@]}" libc.so.6 libmvec.so.1; do is_system_soname "${name}" || { echo "${name}"; return 1; }; done; }
t_assert_ok _glibc_is_system

t_case "the chain ORT beside its importer passes; G6 ran and said so"
_green="$(_bundle green)"
cp "${_ref}/lib/libonnxruntime.so.1" "${_green}/lib/"
_elf "${_green}/lib/libort_consumer.so" libonnxruntime.so.1 '$ORIGIN' OrtGetApiBase
t_assert_eq 0 "$(_gate_rc "${_green}")" "clean bundle"
t_assert_contains "$(_gate "${_green}")" "ORT census PASS" "the census ran"

t_case "a foreign ORT under the ORT name fails on G6's verdict (mutation)"
_elf "${_green}/lib/libonnxruntime.so.1" "" "" "${WINML_SRC}" OrtGetApiBase
t_assert_eq 1 "$(_gate_rc "${_green}")" "foreign ORT"
t_assert_contains "$(_gate "${_green}")" "FOREIGN" "named by G6"

t_case "an ORT user with no ORT file anywhere is censused and fails (mutation: a name-only trigger)"
_user="$(_bundle user)"
_elf "${_user}/lib/liboxidant.so" "" "" OrtGetApiBase
t_assert_eq 1 "$(_gate_rc "${_user}")" "dlopen-only user, nothing to load"
t_assert_contains "$(_gate "${_user}")" "UNRESOLVED" "G6 says what it would load"

t_case "liboxidant.so as the lane builds it (naming the chain directory as data) passes beside the chain ORT"
_ox="$(_bundle oxidant)"
cp "${_ref}/lib/libonnxruntime.so.1" "${_ox}/lib/libonnxruntime.so"
cp "${_ref}/lib/libonnxruntime.so.1" "${_ox}/lib/"
_elf "${_ox}/lib/liboxidant.so" "" '$ORIGIN' "${OXIDANT_RUN}" OrtGetApiBase
t_assert_eq 0 "$(_gate_rc "${_ox}")" "an importer, not an unproven ORT copy (hub G6 before the 2026-09-24 fix said UNPROVEN)"
t_assert_contains "$(_gate "${_ox}")" "ORT census PASS" "censused, and resolved to the chain ORT"

t_case "the same liboxidant.so with no ORT beside it fails UNRESOLVED (mutation)"
rm -f "${_ox}/lib/libonnxruntime.so" "${_ox}/lib/libonnxruntime.so.1"
t_assert_eq 1 "$(_gate_rc "${_ox}")" "nothing to dlopen"
t_assert_contains "$(_gate "${_ox}")" "UNRESOLVED   /lib/liboxidant.so" "its resolution is what fails"

t_case "a renamed foreign ORT is censused by its ABI, not skipped for its name (mutation)"
_renamed="$(_bundle renamed)"
_elf "${_renamed}/lib/libhelper.so" "" "" "${WINML_SRC}" OrtGetApiBase
t_assert_eq 1 "$(_gate_rc "${_renamed}")" "renamed ORT"
t_assert_contains "$(_gate "${_renamed}")" "FOREIGN" "found by content"

t_case "a bundle with no ORT and no ORT user skips the census"
_plain="$(_bundle plain)"
t_assert_eq 0 "$(_gate_rc "${_plain}")" "nothing ORT-related"
t_assert_eq "" "$(_gate "${_plain}" | grep -F 'ORT census')" "no census line"

t_case "a bundle the ORT-user scan cannot read is censused, not skipped (mutation: rc 2 as 'no user')"
mkdir -p "${_work}/stub"
printf '#!/usr/bin/env bash\nexit 2\n' > "${_work}/stub/grep"
chmod +x "${_work}/stub/grep"
t_assert_eq 1 "$(PATH="${_work}/stub:${PATH}" _gate_rc "${_plain}")" "read error = census, which finds nothing"

t_case "a hub without G6 is a failure that names the hub doc, never a skip"
mkdir -p "${_work}/old-hub/linux/scripts/lib" "${_work}/old-hub/linux/scripts/06-packaging"
cp "${ANTFRASTRUCTURE_DIR}/linux/scripts/06-packaging/"glibc-sonames.* "${_work}/old-hub/linux/scripts/06-packaging/"
printf 'require_container_run() { :; }\n' > "${_work}/old-hub/linux/scripts/lib/container-guard.sh"
t_assert_eq 1 "$(ANTFRASTRUCTURE_DIR="${_work}/old-hub" _gate_rc "${_green}")" "old hub"
t_assert_contains "$(ANTFRASTRUCTURE_DIR="${_work}/old-hub" _gate "${_green}")" \
  "third_party/ANTfrastructure/docs/onnxruntime-single-source.md" "the pointer resolves from this repo"

t_case "without the hub's list of glibc's libraries the gate stops, or it would ask for a bundled glibc"
t_assert_eq 0 "$(ANTFRASTRUCTURE_DIR="${_work}/old-hub" _gate_rc "${_plain}")" "the same hub with the list"
rm "${_work}/old-hub/linux/scripts/06-packaging/glibc-sonames.txt"
t_assert_eq 1 "$(ANTFRASTRUCTURE_DIR="${_work}/old-hub" _gate_rc "${_plain}")" "no list"

t_case "an AMD bundle: the plugin module has no run path, so G6 resolves its ORT import on the launcher's library path"
_amd="$(_bundle amd)"
cp "${_ref}/lib/libonnxruntime.so.1" "${_amd}/lib/"
cp "${_ref}/lib/libonnxruntime.so.1" "${_amd}/lib/libonnxruntime.so"
_elf "${_amd}/lib/libmigraphx-ep.so" 'libonnxruntime.so.1,libmigraphx_c.so.3,libamdhip64.so.7' '' CreateEpFactories
_elf "${_amd}/omni_accelerant.bin" '' ''
chmod +x "${_amd}/omni_accelerant.bin"
mkdir -p "${_amd}/lib/glibc"
fixture_gpu_launcher "${_amd}/omni_accelerant" --gcc-unwinder
_census="$(antfrastructure_path linux/scripts/06-packaging/check-ort-provenance.sh)"
t_assert_contains "$(bash "${_census}" --reference "${_ref}/lib" "${_amd}" 2>&1)" "UNRESOLVED   /lib/libmigraphx-ep.so" \
  "the fixture needs the option: alone the census cannot resolve the module's import"
t_assert_eq 0 "$(_gate_rc "${_amd}")" "AMD closure"
t_assert_contains "$(_gate "${_amd}")" "(library path lib/glibc:lib)" "the census was told the launcher's path"

t_case "what the module's import lands on must still be the chain ORT (mutation: a foreign core first on the path)"
_elf "${_amd}/lib/glibc/libonnxruntime.so.1" "" "" "${WINML_SRC}" OrtGetApiBase
t_assert_eq 1 "$(_gate_rc "${_amd}")" "foreign core on the stated path"
t_assert_contains "$(_gate "${_amd}")" "which is not the chain ORT" "G6 names what the import lands on"
rm "${_amd}/lib/glibc/libonnxruntime.so.1"

t_case "the census gets that path only from a launcher that gives it, and an AMD bundle carries no in-tree provider"
sed -i 's/export LD_LIBRARY_PATH=/export BROKEN_PATH=/' "${_amd}/omni_accelerant"
t_assert_eq 1 "$(_gate_rc "${_amd}")" "launcher without the library path"
t_assert_eq "" "$(_gate "${_amd}" | grep -F 'ORT census')" "no census on a launcher's unproven path"
sed -i 's/export BROKEN_PATH=/export LD_LIBRARY_PATH=/' "${_amd}/omni_accelerant"
_elf "${_amd}/lib/libonnxruntime_providers_shared.so" '' '' "${CHAIN_SRC}"
t_assert_eq 1 "$(_gate_rc "${_amd}")" "in-tree provider beside the plugin"
t_assert_contains "$(_gate "${_amd}")" "an AMD bundle carries the in-tree ONNX Runtime provider" "named"
rm "${_amd}/lib/libonnxruntime_providers_shared.so"
t_assert_eq 0 "$(_gate_rc "${_amd}")" "the clean AMD bundle passes again"

t_case "a CUDA bundle: the chain's CUDA GenAI has no \$ORIGIN, so G6 resolves its ORT on the launcher's library path"
_cuda="$(_bundle cuda)"
_cuda_ref="${_work}/cuda-ref"
_elf "${_cuda_ref}/lib/libonnxruntime.so.1" "" "" "${CHAIN_SRC}" OrtGetApiBase
_elf "${_cuda_ref}/lib/libonnxruntime_providers_cuda.so" 'libcuda.so.1,libstdc++.so.6' '' "${CHAIN_SRC}"
_elf "${_cuda_ref}/lib/libonnxruntime_providers_shared.so" '' '' "${CHAIN_SRC}"
cp "${_cuda_ref}/lib/"libonnxruntime* "${_cuda}/lib/"
cp "${_cuda_ref}/lib/libonnxruntime.so.1" "${_cuda}/lib/libonnxruntime.so"
_elf "${_cuda}/lib/libstdc++.so.6" '' ''
# The :latest-nvidia GenAI: RUNPATH /usr/local/lib/onnxruntime-gpu/lib only, and ORT reached by dlopen.
_elf "${_cuda}/lib/libonnxruntime-genai.so" '' '/usr/local/lib/onnxruntime-gpu/lib' OrtGetApiBase
# Its CUDA half takes two CUDA libraries from the host that the provider does not name.
_elf "${_cuda}/lib/libonnxruntime-genai-cuda.so" 'libcudart.so.13,libcurand.so.10,libcufft.so.12,libstdc++.so.6' ''
_elf "${_cuda}/omni_accelerant.bin" '' ''
chmod +x "${_cuda}/omni_accelerant.bin"
mkdir -p "${_cuda}/lib/glibc"
fixture_gpu_launcher "${_cuda}/omni_accelerant"
_cuda_gate() { KATAGLYPHIS_ORT_PROVIDER='' bash "${GATE}" --arch x64 --bundle-dir "$1" --ort-reference "${_cuda_ref}/lib" 2>&1; }
_cuda_gate_rc() { KATAGLYPHIS_ORT_PROVIDER='' t_rc bash "${GATE}" --arch x64 --bundle-dir "$1" --ort-reference "${_cuda_ref}/lib"; }
t_assert_contains "$(bash "${_census}" --reference "${_cuda_ref}/lib" "${_cuda}" 2>&1)" "UNRESOLVED   /lib/libonnxruntime-genai.so" \
  "the fixture needs the option: alone the census cannot resolve GenAI's ORT"
t_assert_eq 0 "$(_cuda_gate_rc "${_cuda}")" "CUDA closure with GenAI"
t_assert_contains "$(_cuda_gate "${_cuda}")" "(library path lib/glibc:lib)" "the census was told the launcher's path"
rm "${_cuda}/lib/libonnxruntime-genai-cuda.so"
t_assert_eq 1 "$(_cuda_gate_rc "${_cuda}")" "GenAI without its CUDA half"
t_assert_contains "$(_cuda_gate "${_cuda}")" "without libonnxruntime-genai-cuda.so" "the refusal names the missing library"
_elf "${_cuda}/lib/libonnxruntime-genai-cuda.so" 'libcudart.so.13,libcurand.so.10,libunknown.so.1' ''
t_assert_eq 1 "$(_cuda_gate_rc "${_cuda}")" "a CUDA half that needs a library no host SDK has"
_elf "${_cuda}/lib/libonnxruntime-genai-cuda.so" 'libcudart.so.13,libcurand.so.10' ''
sed -i 's/export LD_LIBRARY_PATH=/export BROKEN_PATH=/' "${_cuda}/omni_accelerant"
t_assert_eq 1 "$(_cuda_gate_rc "${_cuda}")" "a CUDA launcher without the library path"

if [[ -n "${ORT_TEST_SHARED_HUB:-}" ]]; then
  t_case 'GPU ORT bytes use the verified external-runtime launcher'
  _gpu="$(_bundle gpu)"
  _elf "${_ref}/lib/libonnxruntime_providers_cuda.so" 'libcuda.so.1,libstdc++.so.6' '' "${CHAIN_SRC}"
  _elf "${_ref}/lib/libonnxruntime_providers_shared.so" '' '' "${CHAIN_SRC}"
  cp "${_ref}/lib/"libonnxruntime* "${_gpu}/lib/"
  _elf "${_gpu}/lib/libstdc++.so.6" '' ''
  _elf "${_gpu}/omni_accelerant.bin" '' ''
  chmod +x "${_gpu}/omni_accelerant.bin"
  fixture_gpu_launcher "${_gpu}/omni_accelerant"
  t_assert_eq 0 "$(ANTFRASTRUCTURE_DIR="$ORT_TEST_SHARED_HUB" _gate_rc "${_gpu}")" "GPU closure"
  sed -i 's/export LD_LIBRARY_PATH=/export BROKEN_PATH=/' "${_gpu}/omni_accelerant"
  t_assert_eq 1 "$(ANTFRASTRUCTURE_DIR="$ORT_TEST_SHARED_HUB" _gate_rc "${_gpu}")" "broken GPU launcher"
else
  echo 'Info: shared GPU closure integration needs the proposed hub; CPU and old-hub refusal checks still run.'
fi

t_summary
