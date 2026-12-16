#!/usr/bin/env bash
# Packages ObservANT as a bundle, .deb, AppImage and flatpak inside the image; usage() lists the options.
set -euo pipefail

# shellcheck source=scripts/linux/observant/lib/script-paths.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/lib/script-paths.sh"
# shellcheck source=scripts/linux/lib/antfrastructure.sh
source "${script_dir}/../lib/antfrastructure.sh"
source "${script_dir}/../lib/flutter-package-license.sh"
# shellcheck source=scripts/linux/lib/bundle-runtime.sh
source "${script_dir}/../lib/bundle-runtime.sh"
# shellcheck source=scripts/linux/lib/cpu-floor.sh
source "${script_dir}/../lib/cpu-floor.sh"
# shellcheck source=scripts/linux/observant/lib/locked-model.sh
source "${script_dir}/lib/locked-model.sh"
# shellcheck source=scripts/linux/lib/web-app-build.sh
source "${script_dir}/../lib/web-app-build.sh"
antfrastructure_source linux/scripts/06-packaging/ort-wheel-licenses.sh

package=omni-observant
prefix="/opt/${package}"
web_root=""
model=""
models_lock="${repo_root}/third_party/OxidANT/resources/models/models.lock"
producer=""
out_dir="${repo_root}/out"
version=""

usage() {
  cat <<'EOF'
Packages ObservANT: a self-contained bundle (its own GStreamer, ONNX Runtime and C library), a .deb and an
AppImage that install it as a systemd service, and a flatpak started at sign-in. Runs privileged in the image;
riscv64 gets the .deb and the tarball only.

Usage, from the repository root inside the image:
  bash scripts/linux/observant/package-observant.sh --web-root build/web [options]

  --web-root DIR   the Flutter web build (the web lane's build/web); required
  --model FILE     ONNX model to ship (default: OxidANT's models.lock, fetched and checked)
  --models-lock FILE  the lock to fetch from instead of OxidANT's
  --producer FILE  a built kataglyphis_observant (default: cargo build --profile observant here)
  --out DIR        where the packages and the bundle tarball land (default: out/)
  --version X.Y.Z  package version (default: pubspec.yaml's, without +build)

Details: docs/source/camera-streaming.md § ObservANT package.
EOF
}

# shellcheck source=scripts/linux/lib/entry-options.sh
source "${script_dir}/../lib/entry-options.sh"
parse_entry_options usage '' '--web-root=web_root:a directory' '--model=model:a file' '--models-lock=models_lock:a file' '--producer=producer:a file' \
  '--out=out_dir:a directory' '--version=version:a value' -- "$@"

[ -n "${web_root}" ] || { printf -- '--web-root is required\n' >&2; exit 2; }
[ -f "${web_root}/index.html" ] || { printf 'no index.html in %s\n' "${web_root}" >&2; exit 1; }
[ -z "${model}" ] || [ -f "${model}" ] || { printf 'model not found: %s\n' "${model}" >&2; exit 1; }
# The freedesktop flatpak runtime has no riscv64 build, and no AppImage runtime is staged for it.
desktop_formats=1
case "$(uname -m)" in
  x86_64) deb_arch=amd64; triplet=x86_64-linux-gnu; loader=ld-linux-x86-64.so.2 ;;
  aarch64) deb_arch=arm64; triplet=aarch64-linux-gnu; loader=ld-linux-aarch64.so.1 ;;
  riscv64) deb_arch=riscv64; triplet=riscv64-linux-gnu; loader=ld-linux-riscv64-lp64d.so.1; desktop_formats=0 ;;
  *) printf 'unsupported architecture: %s\n' "$(uname -m)" >&2; exit 1 ;;
esac
tools=(patchelf dpkg-deb readelf ldd)
[ "${desktop_formats}" = 0 ] || tools+=(appimagetool flatpak flatpak-builder)
for tool in "${tools[@]}"; do
  command -v "${tool}" >/dev/null 2>&1 || { printf '%s not found\n' "${tool}" >&2; exit 1; }
done

if [ -z "${version}" ]; then
  version="$(sed -n 's/^version:[[:space:]]*\([0-9][0-9.]*\).*/\1/p' "${repo_root}/pubspec.yaml" | head -1)"
  [ -n "${version}" ] || { printf 'no version in pubspec.yaml\n' >&2; exit 1; }
fi

if [ -z "${producer}" ]; then
  printf 'building kataglyphis_observant (profile observant)\n'
  export CARGO_TARGET_DIR="${CARGO_TARGET_DIR:-/tmp/observant-target}"
  # /healthz names it; a copy of the tree without .git, as a board's build gets, keeps the version alone.
  commit="$(git -C "${repo_root}" rev-parse --short HEAD 2>/dev/null || true)"
  export OBSERVANT_VERSION="${OBSERVANT_VERSION:-${version}${commit:+ (${commit})}}"
  omni_export_cpu_floor "$(uname -m)"
  # Release with panic = "unwind": a panic in one answer costs a 502, not the camera (owner decision).
  (cd "${repo_root}/third_party/OxidANT" && cargo build --profile observant --locked -p kataglyphis_observant)
  producer="${CARGO_TARGET_DIR}/observant/kataglyphis_observant"
fi
[ -x "${producer}" ] || { printf 'producer not executable: %s\n' "${producer}" >&2; exit 1; }

# Container-native work dir: the bind mount cannot chmod for the container uid (docs/source/project-operations.md § The Linux lanes, run locally).
work="$(mktemp -d /tmp/observant-work.XXXXXX)"
trap 'rm -rf "${work}"' EXIT
bundle="${work}/bundle"
mkdir -p "${bundle}/bin" "${bundle}/lib/gstreamer-1.0" "${bundle}/libexec" "${bundle}/models" \
  "${bundle}/share/doc/${package}"

install -m 755 "${producer}" "${bundle}/bin/kataglyphis_observant"
cp -a "${web_root}" "${bundle}/web"
# Only a loader config naming enableWimp or preferWebParagraph fetches those renderers, and no browser fetches *.symbols.
if grep -qE 'enableWimp|preferWebParagraph' < <(sed -n '/_flutter\.loader\.load(/,$p' "${web_root}/flutter_bootstrap.js"); then
  printf 'flutter_bootstrap.js asks for the wimp or webparagraph renderer, which this package leaves out\n' >&2
  exit 1
fi
rm -rf "${bundle}/web/canvaskit/webparagraph" "${bundle}/web/canvaskit"/wimp.*
# The board's page has no ORT Web, model mirror or HTTPS: the meta tag keeps its Images and AI pages off the rail.
sed -i 's|<meta charset="UTF-8">|<meta charset="UTF-8">\n    <meta name="omni-host" content="observant">|' "${bundle}/web/index.html"
grep -q '<meta name="omni-host" content="observant">' "${bundle}/web/index.html" || {
  printf 'index.html has no <meta charset="UTF-8"> to stamp the board marker after\n' >&2
  exit 1
}
find "${bundle}/web" -name '*.symbols' -delete
# TP-W8.10: /app/'s models and ORT Web, so the board's own page detects and chats offline; the licence page lists them.
omni_web_app_mirror "${bundle}/web" "${models_lock}" "${repo_root}/scripts/web/text-models.lock"
python3 -I "${repo_root}/scripts/licenses/web-license-inventory.py" --write --app "${bundle}/web"
# Zopfli .gz beside each file the server gzips: smaller than its own gzip, and nothing to compress on the board.
"${producer}" --precompress "${bundle}/web"
if [ -n "${model}" ]; then
  install -m 644 "${model}" "${bundle}/models/$(basename "${model}")"
  model_name="$(basename "${model}")"
else
  bash "${repo_root}/third_party/OxidANT/scripts/linux/fetch-models.sh" --lock "${models_lock}" --dest "${bundle}/models"
  model_name="$(locked_model_name "${models_lock}")"
  mv "${bundle}/models/${model_name%.onnx}.LICENSE" "${bundle}/models/${model_name%.onnx}.NOTICE" "${bundle}/share/doc/${package}/"
fi

# The service's pipelines and webrtcsink's own; without debugutilsbad's errorignore its codec discovery finds none.
gst_plugin_dir=/opt/gstreamer/lib/multiarch/gstreamer-1.0
plugins=(coreelements app videoconvertscale videorate videofilter videotestsrc rawparse videoparsersbad debugutilsbad
  jpeg png multifile video4linux2 rswebrtc rsrtp webrtc nice dtls srtp sctp rtpmanager rtp vpx isomp4)
# H.264 is a second codec offer (VP8 alone streams to every browser); libcamerasrc sits beside the image's libcamera.
gst_copy_args=(--plugin-dir "${gst_plugin_dir}" --plugin-dir "${LIBCAMERA_PREFIX:-/opt/libcamera}/lib/gstreamer-1.0"
  --optional openh264 --optional libcamera)
gst_copy_bundle_plugins "${bundle}/lib/gstreamer-1.0" "${gst_copy_args[@]}" -- "${plugins[@]}"

# webrtcsink's codec discovery needs a registry built by the scanner, under the bundled loader too.
scanner="$(find /opt/gstreamer -name gst-plugin-scanner -type f 2>/dev/null | head -1 || true)"
[ -n "${scanner}" ] || { printf 'gst-plugin-scanner not found in the image\n' >&2; exit 1; }
install -m 755 "${scanner}" "${bundle}/libexec/gst-plugin-scanner"
cat > "${bundle}/libexec/gst-plugin-scanner-wrapper" <<WRAPPER
#!/bin/sh
here="\$(cd -- "\$(dirname -- "\$0")/.." && pwd)"
exec "\$here/lib/${loader}" --library-path "\$here/lib" "\$here/libexec/gst-plugin-scanner" "\$@"
WRAPPER
chmod 755 "${bundle}/libexec/gst-plugin-scanner-wrapper"

# The chain ONNX Runtime only (owner rule 2026-09-23); G6 below proves the bytes.
ort_dir="${ORT_LIB_LOCATION:-/usr/local/lib/onnxruntime-cpu/lib}"
ort_copied=0
for lib in "${ort_dir}"/libonnxruntime.so*; do
  [ -e "${lib}" ] || continue
  cp -L "${lib}" "${bundle}/lib/"
  ort_copied=$((ort_copied + 1))
done
[ "${ort_copied}" -gt 0 ] || { printf 'no chain libonnxruntime.so* in %s\n' "${ort_dir}" >&2; exit 1; }

# The image's glibc is newer than Debian 13's or Raspberry Pi OS's, so the C runtime travels too.
cp -L "/lib/${triplet}/${loader}" "${bundle}/lib/"

# libsrtp2's NSS loads its softokn and freebl modules from beside libnss3, so they travel with it.
nss_lib="$(ldd "${bundle}/lib/gstreamer-1.0/libgstsrtp.so" 2>/dev/null | awk '/libnss3/ {print $3}')"
if [ -n "${nss_lib}" ]; then
  for module in libsoftokn3.so libfreeblpriv3.so libfreebl3.so; do
    if [ -e "$(dirname "${nss_lib}")/${module}" ]; then
      cp -L "$(dirname "${nss_lib}")/${module}" "${bundle}/lib/"
    fi
  done
fi

# Transitive closure, by ldd. libcamera stays the host's: its IPA and tuning must match the host kernel.
bash "$(antfrastructure_path linux/scripts/06-packaging/elf-closure.sh)" --bundle "${bundle}" --lib-dir "${bundle}/lib" \
  --ldd --no-default-system --no-runpath \
  --exclude 'libcamera.so.*' --exclude 'libcamera-base.so.*' --exclude 'libonnxruntime.so*'

# The image also carries a distro GStreamer; a libgst* from outside /opt/gstreamer would be the wrong one.
while IFS= read -r line; do
  case "${line}" in
    */opt/gstreamer/*) ;;
    *libgst*) printf 'a GStreamer library resolved outside /opt/gstreamer: %s\n' "${line}" >&2; exit 1 ;;
  esac
done < <(ldd "${bundle}/bin/kataglyphis_observant" 2>/dev/null | awk '/libgst/ {print $1 " " $3}')

# Loaders ask for sonames; the copies are named after the resolved files.
for lib in "${bundle}"/lib/*.so*; do
  soname="$(readelf -d "${lib}" 2>/dev/null | awk '/SONAME/ {gsub(/[][]/,""); print $NF}')"
  if [ -n "${soname}" ] && [ ! -e "${bundle}/lib/${soname}" ]; then
    ln -s "$(basename "${lib}")" "${bundle}/lib/${soname}"
  fi
done

# The launcher passes --library-path; this RUNPATH says the same to G6's ld.so model.
# shellcheck disable=SC2016
patchelf --set-rpath '$ORIGIN/../lib' "${bundle}/bin/kataglyphis_observant"
bash "$(antfrastructure_path linux/scripts/06-packaging/check-ort-provenance.sh)" "${bundle}"
stage_ort_wheel_licenses "${bundle}"

cat > "${bundle}/observant" <<LAUNCHER
#!/bin/sh
# Runs ObservANT with its own GStreamer, ONNX Runtime and C library, whatever the host ships.
# Arguments and ${package}'s observant.toml settings pass straight through.
here="\$(cd -- "\$(dirname -- "\$(readlink -f -- "\$0")")" && pwd)"
case "\${1:-}" in
  --install|--uninstall) exec "\$here/libexec/observant-install" "\$@" ;;
esac
export GST_PLUGIN_PATH="\$here/lib/gstreamer-1.0"
# Never the host's plugins: they are built against another GStreamer.
export GST_PLUGIN_SYSTEM_PATH=""
export GST_PLUGIN_SYSTEM_PATH_1_0=""
export GST_PLUGIN_SCANNER="\$here/libexec/gst-plugin-scanner-wrapper"
export GST_REGISTRY="\${GST_REGISTRY:-\${XDG_CACHE_HOME:-\$HOME/.cache}/${package}/gst-registry.bin}"
mkdir -p "\$(dirname "\$GST_REGISTRY")"
export ORT_DYLIB_PATH="\${ORT_DYLIB_PATH:-\$here/lib/libonnxruntime.so.1}"
export KATAGLYPHIS_WEB_ROOT="\${KATAGLYPHIS_WEB_ROOT:-\$here/web}"
export KATAGLYPHIS_ONNX_MODEL="\${KATAGLYPHIS_ONNX_MODEL:-\$here/models/${model_name}}"
# --library-path, not LD_LIBRARY_PATH: a child such as rpicam-vid must keep the host's libraries.
exec "\$here/lib/${loader}" --library-path "\$here/lib" "\$here/bin/kataglyphis_observant" "\$@"
LAUNCHER
chmod 755 "${bundle}/observant"

# The installer the AppImage and the tarball run, and the files it installs; the .deb installs the same ones.
install -m 755 "${script_dir}/package/observant-install" "${bundle}/libexec/observant-install"
install -m 755 "${script_dir}/package/omni-observant-update" "${bundle}/libexec/omni-observant-update"
mkdir -p "${bundle}/share/${package}"
for file in omni-observant.service observant.toml ufw-omni-observant \
  omni-observant-user.service omni-observant-update-user.service omni-observant-update.timer; do
  install -m 644 "${script_dir}/package/${file}" "${bundle}/share/${package}/${file}"
done
# What a user install's updater compares with the newest release; a .deb asks dpkg instead.
printf '%s\n' "${version}" > "${bundle}/share/${package}/version"

if [ -n "${model}" ]; then
  model_notice="It was chosen at package time (--model) and carries its own license."
else
  model_notice="It is DEIM-D-FINE-N, licensed Apache-2.0; ${model_name%.onnx}.LICENSE and ${model_name%.onnx}.NOTICE
beside this file name the license, its authors and what ModelANT changed."
fi
cat > "${bundle}/share/doc/${package}/NOTICE-model" <<NOTICE
models/${model_name} is a separate work shipped beside the MIT-licensed OmniAccelerANT code.
${model_notice}
Replace it with a model of your choice through 'model' in /etc/omni-accelerant/observant.toml.
NOTICE

# --- the .deb --------------------------------------------------------------------------------
deb="${work}/deb"
mkdir -p "${deb}/DEBIAN" "${deb}${prefix}" "${deb}/usr/bin" "${deb}/usr/lib/systemd/system" \
  "${deb}/etc/ufw/applications.d"
cp -a "${bundle}/." "${deb}${prefix}/"
ln -s "${prefix}/observant" "${deb}/usr/bin/omni-observant"
install -m 644 "${script_dir}/package/omni-observant.service" "${deb}/usr/lib/systemd/system/"
install -m 644 "${script_dir}/package/omni-observant-update.service" "${script_dir}/package/omni-observant-update.timer" \
  "${deb}/usr/lib/systemd/system/"
install -m 644 "${script_dir}/package/ufw-omni-observant" "${deb}/etc/ufw/applications.d/omni-observant"
for script in postinst prerm postrm; do
  install -m 755 "${script_dir}/package/${script}" "${deb}/DEBIAN/${script}"
done
# observant.toml is postinst's, written once from the bundle's copy, so no upgrade asks about an edited one.
printf '%s\n' /etc/ufw/applications.d/omni-observant > "${deb}/DEBIAN/conffiles"
installed_kb="$(du -sk "${deb}" | cut -f1)"
cat > "${deb}/DEBIAN/control" <<CONTROL
Package: ${package}
Version: ${version}
Architecture: ${deb_arch}
Maintainer: Kataglyphis <dev@kataglyphis.local>
Section: video
Priority: optional
Installed-Size: ${installed_kb}
Replaces: omni-accelerant-catcam
Conflicts: omni-accelerant-catcam
Homepage: https://github.com/Kataglyphis/OmniAccelerANT
Description: ObservANT - camera, detection boxes (cats by default), WebRTC and its web page
 Picks the Raspberry Pi camera when one is attached, else a USB webcam, draws a
 box around every object it watches (cats unless set otherwise) and streams the
 picture to any browser on the LAN
 at http://<this-host>:8080/. Runs as the omni-observant service from boot; turn
 that off with: sudo systemctl disable --now omni-observant
 Settings: /etc/omni-accelerant/observant.toml. Firewall: sudo ufw allow OmniObservANT
CONTROL

mkdir -p "${out_dir}"
deb_file="${out_dir}/${package}_${version}_${deb_arch}.deb"
dpkg-deb --root-owner-group --build "${deb}" "${deb_file}" >/dev/null
verify_flutter_package_license "${deb_file}" '*web/assets/NOTICES'
verify_ort_wheel_package_licenses "${deb_file}" "${bundle}" "opt/${package}"
tar -C "${bundle}/.." -czf "${out_dir}/${package}-${version}-linux-${deb_arch}.tar.gz" \
  --transform "s|^bundle|${package}|" bundle
verify_flutter_package_license "${out_dir}/${package}-${version}-linux-${deb_arch}.tar.gz" '*web/assets/NOTICES'
verify_ort_wheel_package_licenses "${out_dir}/${package}-${version}-linux-${deb_arch}.tar.gz" "${bundle}" "${package}"
if [ "${desktop_formats}" = 0 ]; then
  printf 'bundle: %s files, %s\n' "$(find "${bundle}" -type f | wc -l)" "$(du -sh "${bundle}" | cut -f1)"
  printf 'wrote %s (%s); no AppImage or flatpak on %s\n' "${deb_file}" "$(du -h "${deb_file}" | cut -f1)" "$(uname -m)"
  exit 0
fi

# --- the AppImage: the bundle in the foreground, or `sudo <AppImage> --install` --------------
appdir="${work}/appdir"
cp -a "${bundle}" "${appdir}"
ln -s observant "${appdir}/AppRun"
install -m 644 "${repo_root}/images/logo.svg" "${appdir}/${package}.svg"
# write_desktop_entry <file> <exec> <icon>: AppImage and Flatpak differ only in what they start and which icon they name.
write_desktop_entry() {
  cat > "$1" <<DESKTOP
[Desktop Entry]
Type=Application
Name=ObservANT
Comment=Camera, cat detection boxes and a WebRTC stream for any browser on the network
Exec=$2
Icon=$3
Categories=AudioVideo;Video;
Terminal=true
DESKTOP
}
write_desktop_entry "${appdir}/${package}.desktop" observant "${package}"
antfrastructure_source linux/scripts/lib/app-packaging.sh
runtime_file="$(app_packaging_appimage_runtime_file)"
appimage_file="${out_dir}/${package}-${version}-$(uname -m).AppImage"
if ! APPIMAGE_EXTRACT_AND_RUN=1 NO_APPSTREAM=1 ARCH="$(uname -m)" \
  appimagetool ${runtime_file:+--runtime-file "${runtime_file}"} "${appdir}" "${appimage_file}" >"${work}/appimagetool.log" 2>&1; then
  cat "${work}/appimagetool.log" >&2
  printf 'appimagetool failed for %s\n' "${appimage_file}" >&2
  exit 1
fi
verify_flutter_appimage_license "${appimage_file}" "$(uname -m)" 'web/assets/NOTICES'
verify_ort_wheel_appimage_licenses "${appimage_file}" "${bundle}" "$(uname -m)" .

# The packaged runtime has no rpicam-vid, so Flatpak keeps the USB-camera entrypoint.
package_observant_flatpak() {
  local flatpak_id="org.kataglyphis.${package}" flatpak_work="${work}/flatpak" runtime_version flatpak_builder_rc=0
  mkdir -p "${flatpak_work}/files/bundle"
  cp -a "${bundle}/." "${flatpak_work}/files/bundle/"
  install -m 755 "${script_dir}/package/flatpak-omni-observant" "${flatpak_work}/files/omni-observant"
  install -m 644 "${repo_root}/images/logo.svg" "${flatpak_work}/files/${flatpak_id}.svg"
  write_desktop_entry "${flatpak_work}/files/${flatpak_id}.desktop" omni-observant "${flatpak_id}"
  runtime_version="$(sed -n 's/^FLATPAK_RUNTIME_VERSION=//p' "$(antfrastructure_path linux/scripts/01-core/versions.env)")"
  [ -n "${runtime_version}" ] || { printf 'no FLATPAK_RUNTIME_VERSION in the hub versions.env\n' >&2; exit 1; }
  # The image may lag the hub's pin, so fetch the runtime pair from Flathub.
  app_packaging_ensure_flatpak_runtime "" org.freedesktop.Platform org.freedesktop.Sdk "${runtime_version}"
  cat > "${flatpak_work}/${flatpak_id}.yml" <<MANIFEST
app-id: ${flatpak_id}
runtime: org.freedesktop.Platform
runtime-version: '${runtime_version}'
sdk: org.freedesktop.Sdk
command: omni-observant
finish-args:
  - --share=network
  - --device=all
  - --filesystem=xdg-config/autostart:create
modules:
  - name: observant
    buildsystem: simple
    build-commands:
      - mkdir -p /app/observant && cp -a bundle/. /app/observant/
      - install -Dm755 omni-observant /app/bin/omni-observant
      - install -Dm644 ${flatpak_id}.desktop /app/share/applications/${flatpak_id}.desktop
      - install -Dm644 ${flatpak_id}.svg /app/share/icons/hicolor/scalable/apps/${flatpak_id}.svg
    sources:
      - type: dir
        path: files
MANIFEST
  flatpak-builder --force-clean --disable-rofiles-fuse --state-dir="${flatpak_work}/state" \
    --repo="${flatpak_work}/repo" "${flatpak_work}/build" "${flatpak_work}/${flatpak_id}.yml" >"${work}/flatpak-builder.log" 2>&1 || flatpak_builder_rc=$?
  if [ "${flatpak_builder_rc}" -ne 0 ]; then tail -20 "${work}/flatpak-builder.log" >&2; fi
  if ! app_packaging_assert_flatpak_committed "${flatpak_work}/repo" "${flatpak_id}" "${flatpak_builder_rc}"; then
    if [ "${flatpak_builder_rc}" -ne 0 ]; then printf 'flatpak-builder failed; it needs a privileged container for bubblewrap\n' >&2; fi
    exit 1
  fi
  flatpak build-bundle "${flatpak_work}/repo" "${flatpak_work}/observant.flatpak" "${flatpak_id}"
  cp -f "${flatpak_work}/observant.flatpak" "${flatpak_file}"
  app_packaging_assert_artifact "${flatpak_file}" >/dev/null
}
flatpak_file="${out_dir}/${package}-${version}-$(uname -m).flatpak"
package_observant_flatpak
verify_flutter_package_license "${flatpak_file}" '*web/assets/NOTICES'
verify_ort_wheel_package_licenses "${flatpak_file}" "${bundle}" 'files/observant'

printf 'bundle: %s files, %s\n' "$(find "${bundle}" -type f | wc -l)" "$(du -sh "${bundle}" | cut -f1)"
printf 'wrote %s (%s)\n' "${deb_file}" "$(du -h "${deb_file}" | cut -f1)"
printf 'wrote %s (%s)\n' "${appimage_file}" "$(du -h "${appimage_file}" | cut -f1)"
printf 'wrote %s (%s)\n' "${flatpak_file}" "$(du -h "${flatpak_file}" | cut -f1)"
