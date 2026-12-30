#!/usr/bin/env bash

# App-specific values only; the mechanics are upstream.
_packaging_common_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${_packaging_common_dir}/antfrastructure.sh"
# shellcheck source=scripts/linux/lib/package-metadata.sh
source "${_packaging_common_dir}/package-metadata.sh"

export APP_PACKAGING_APP_ID_PREFIX="org.kataglyphis"
export APP_PACKAGING_DESKTOP_FILE="${KATAGLYPHIS_REPO_ROOT}/linux/packaging/omni-accelerant.desktop"
export APP_PACKAGING_METAINFO_FILE="${KATAGLYPHIS_REPO_ROOT}/linux/packaging/omni-accelerant.metainfo.xml"
export APP_PACKAGING_SUMMARY="object detection and AI models on your own computer"
export APP_PACKAGING_DESCRIPTION="OmniAccelerANT draws a labelled box around every person, animal and thing its
 detection model finds in your camera picture or in a photo. It also chats with
 a language model on this computer or on an OpenAI-compatible server, turns
 speech into text, and shows ObservANT and ESP32 cameras."
# The bundle carries glibc, libstdc++ and GStreamer; libepoxy dlopens EGL, GLES and GLX.
export APP_PACKAGING_DEB_DEPENDS="${APP_PACKAGING_DEB_DEPENDS:-libgtk-3-0, libegl1, libgles2, libgl1}"
# The microphone in the text field records with parecord and ffmpeg (speech_clip.dart); everything else runs without them.
export APP_PACKAGING_DEB_RECOMMENDS="pulseaudio-utils, ffmpeg"
# Read by the sourced app-packaging.sh; Bash keeps an array out of every child's environment anyway.
export APP_PACKAGING_ICON_FALLBACKS=("assets/icons/kataglyphis_app_icon.png")
# Flatpak has no --device=video, and the Live page opens /dev/video*; set empty to drop both (owner, 2026-10-01). The microphone in the text field needs the sound server.
export KATAGLYPHIS_FLATPAK_FINISH_ARGS="${KATAGLYPHIS_FLATPAK_FINISH_ARGS---device=all --socket=pulseaudio}"

antfrastructure_source linux/scripts/lib/app-packaging.sh
antfrastructure_source linux/scripts/06-packaging/ort-wheel-licenses.sh
source "${_packaging_common_dir}/flutter-package-license.sh"

# use_gpu_package_identity <cuda|migraphx>: the GPU package's own name in the menu and the software centre, as on Windows.
use_gpu_package_identity() {
  local label dir="${KATAGLYPHIS_PACKAGING_WORKDIR:-/tmp/packaging-work}/gpu-identity"
  case "${1:?GPU provider required}" in cuda) label=NVIDIA ;; migraphx) label=AMD ;; *) return 2 ;; esac
  mkdir -p "$dir" || return $?
  sed "s/^Name=.*/& ${label}/" "$APP_PACKAGING_DESKTOP_FILE" > "$dir/app.desktop" || return $?
  sed "s|<name>OmniAccelerANT</name>|<name>OmniAccelerANT ${label}</name>|" "$APP_PACKAGING_METAINFO_FILE" > "$dir/app.metainfo.xml" || return $?
  export APP_PACKAGING_DESKTOP_FILE="$dir/app.desktop" APP_PACKAGING_METAINFO_FILE="$dir/app.metainfo.xml"
  # A GPU candidate's file list is sealed, and a release takes it without a .zsync.
  unset APP_PACKAGING_APPIMAGE_UPDATE_INFO
}

package_with_project_license() {
  local format="${1:?format required}" arch="${2:?arch required}" app="${3:?app required}" bundle
  bundle="$(app_packaging_detect_bundle_dir "$arch")"
  check_native_license_coverage "$bundle" linux || return $?
  "app_packaging_package_linux_bundle_${format}" "$arch" "$app" || return $?
  verify_flutter_package_license "$APP_PACKAGING_ARTIFACT" '*flutter_assets/NOTICES.Z' || return $?
  verify_ort_wheel_package_licenses "$APP_PACKAGING_ARTIFACT" "$bundle" "$APP_PACKAGING_PREFIX"
}

package_tar_with_project_license() { package_with_project_license tar "$@"; }
package_deb_with_project_license() { package_with_project_license deb "$@"; }
package_appimage_with_project_license() { package_with_project_license appimage "$@"; }
