#!/usr/bin/env bash
# Check packaged detector outputs and ORT placement on CPU and the requested GPU.
set -euo pipefail
# shellcheck source=scripts/linux/lib/gpu-script-common.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/gpu-script-common.sh"
gpu_require_argc $# 4 5 'profile-gpu-candidate.sh BUNDLE cuda|migraphx FIXTURE NEW_EVIDENCE_DIR [LAUNCHER]'
bundle=$(realpath -e "$1") provider=$2 fixture=$(realpath -e "$3") evidence=$4 launcher=${5:-"$bundle/omni_accelerant"}
case "$provider" in cuda|migraphx) ;; *) gpu_die 2 'Unsupported GPU provider' ;; esac
repo=$(cd "$GPU_SCRIPT_DIR/../.." && pwd)
hub="$repo/third_party/ANTfrastructure"
shared="$hub/shared/python"
# shellcheck source=/dev/null
source "$hub/linux/scripts/lib/gpu-profile-env.sh"
[[ -x "$bundle/omni_accelerant" && -f "$bundle/lib/libonnxruntime.so" && -x "$launcher" ]] || gpu_die 1 'Candidate or its ONNX Runtime missing'
text_model=${PROFILE_TEXT_MODEL:-}
[[ -n "$text_model" && -f "$text_model/genai_config.json" ]] || gpu_die 1 'PROFILE_TEXT_MODEL names no tiny GenAI model'
text_models=${PROFILE_TEXT_MODELS:-}
[[ -d "$text_models" ]] || gpu_die 1 'PROFILE_TEXT_MODELS names no folder for the downloaded models'
ort=$(realpath -e "$bundle/lib/libonnxruntime.so")
gpu_assert_inside "$ort" "$bundle/lib" 'Packaged ONNX Runtime escapes the bundle'
origin=(--runtime-root "$bundle/lib" --resolve-root "$bundle/lib")
if [[ $# -eq 5 ]]; then
  [[ ${APPIMAGE_EXTRACT_AND_RUN:-} == 1 && -n ${TMPDIR:-} ]] || gpu_die 1 'AppImage profile needs an isolated extraction directory'
  origin=(--runtime-root "$(realpath -e "$TMPDIR")" --appimage-subdir "usr/lib/${bundle##*/}/lib")
fi
printf '%s  %s\n' '6d375ac20fadfd400b3033084f8b0581dcc145f7c14e3b24b97975e379c52999' "$fixture" | sha256sum -c -
python3 -I "$shared/verify_locked_files.py" --root "$bundle" --directory "$bundle/data/resources/models" \
  --lock "$repo/third_party/OxidANT/resources/models/models.lock"
mkdir -- "$evidence"
evidence=$(realpath -e "$evidence")
launcher=$(realpath -e "$launcher")
# A cold MIGraphX kernel compile of the detector took 370 s on a gfx1201, and the AppImage lane is cold on every run (hub failure-modes.md § An AppImage GPU profile times out).
for mode in cpu gpu; do
  device=$provider host=()
  if [[ "$mode" == cpu ]]; then device=cpu host=(-u LD_LIBRARY_PATH); fi
  if [[ -n "${PROFILE_DISK_PLAN:-}" ]]; then
    disk_stage=runtime
    [[ $# -ne 5 ]] || disk_stage=launch
    python3 -I "$GPU_SCRIPT_DIR/preflight-profile-packages.py" check --plan "$PROFILE_DISK_PLAN" \
      --root "${PROFILE_DISK_ROOT:?}" --stage "$disk_stage"
  fi
  start=(gpu_package_env "${host[@]}" KATAGLYPHIS_ORT_DEVICE="$device" KATAGLYPHIS_ONNX_BACKEND=ort GST_REGISTRY_1_0="$evidence/$mode-gst-registry.bin")
  [[ "$mode" == gpu ]] || cpu_start=("${start[@]}")
  (cd "$evidence" && "${start[@]}" LD_DEBUG=libs LD_DEBUG_OUTPUT="$evidence/$mode-loader" xvfb-run -a timeout "${PROFILE_GPU_TIMEOUT:-2700}" "$launcher" \
    --onnx-profile-image "$fixture" "$evidence/$mode-1.json" "$evidence/$mode-2.json" "$evidence/$mode-profile")
  shopt -s nullglob
  python3 -I "$shared/verify_ort_loader_trace.py" --trace-prefix "$evidence/$mode-loader" "${origin[@]}"
  profiles=("$evidence/$mode-profile"*.json)
  [[ ${#profiles[@]} -eq 1 ]] || gpu_die 1 "Expected one $mode ORT profile"
  python3 -I "$shared/verify_ort_profile.py" "${profiles[0]}" --device "$device" --min-runs 2
done
# gpu_hand_results.py grades the webcam, text and agent results across the formats.
(cd "$evidence" && "${start[@]}" xvfb-run -a timeout "${PROFILE_GPU_TIMEOUT:-2700}" "$launcher" --webcam-check "$evidence/webcam.json")
if ! (cd "$evidence" && "${start[@]}" xvfb-run -a timeout "${PROFILE_GPU_TIMEOUT:-2700}" "$launcher" \
  --text-check "$text_model" "$provider" "$evidence/text-gpu.json"); then
  (cd "$evidence" && "${cpu_start[@]}" xvfb-run -a timeout "${PROFILE_GPU_TIMEOUT:-2700}" "$launcher" \
    --text-check "$text_model" cpu "$evidence/text-cpu.json")
fi
# MIGraphX compiles Qwen3 anew for each token, 18 s on an RX 9070 XT, so there the agent answers on the CPU.
agent_provider=$provider agent_start=("${start[@]}")
[[ "$provider" != migraphx ]] || { agent_provider=cpu; agent_start=("${cpu_start[@]}"); }
(cd "$evidence" && "${agent_start[@]}" xvfb-run -a timeout "${PROFILE_GPU_TIMEOUT:-2700}" "$launcher" \
  --agent-check "$text_models" "$agent_provider" "$evidence/agent.json")
python3 -I "$shared/compare_detector_parity.py" "$evidence"/{cpu-1,cpu-2,gpu-1,gpu-2}.json
