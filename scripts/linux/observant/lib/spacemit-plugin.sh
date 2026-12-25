#!/usr/bin/env bash
# omni_stage_spacemit_plugin: SpacemiT's ONNX Runtime plugin for a K3's AI cores, from the image into an ObservANT bundle.

# <bundle>: the plugin, its two libraries and their licence texts; nothing where the image names no plugin. The caller sources antfrastructure.sh.
omni_stage_spacemit_plugin() {
  local bundle="$1" root="${ORT_SPACEMIT_EP_ROOT:-}" lib
  [ -n "${root}" ] || return 0
  antfrastructure_source linux/scripts/06-packaging/ort-runtime-bundle.sh || return 1
  for lib in libonnxruntime_ep_spacemit.so libspacemit_core.so.2 libspert.so.1; do
    install -m 644 "${root}/lib/${lib}" "${bundle}/lib/${lib}" || return 1
  done
  stage_plugin_ep_notices "${root}" "${bundle}/licenses/onnxruntime-ep-spacemit"
}
