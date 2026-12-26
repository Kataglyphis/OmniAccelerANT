#!/usr/bin/env bash
# The GStreamer half of both ObservANT bundles on a fake image: plugins, scanner, NSS modules and launchers. No library, container or stream is real.
set -uo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
# shellcheck source=scripts/linux/tests/harness-bootstrap.sh
source "${repo}/scripts/linux/tests/harness-bootstrap.sh"
# shellcheck source=scripts/linux/observant/lib/gst-plugins.sh
source "${repo}/scripts/linux/observant/lib/gst-plugins.sh"
t_workdir
real_hub="${ANTFRASTRUCTURE_DIR}/linux/scripts"
image="${work}/image" hub="${work}/hub/linux/scripts" project="${work}/repo" missing="${work}/missing"
plugin_dir="${image}/opt/gstreamer/lib/multiarch/gstreamer-1.0"
mkdir -p "${plugin_dir}" "${image}/scanner" "${image}/nss" "${image}/ort" "${image}/cargo-target/observant" "${work}/bin" "${missing}" \
  "${hub}/01-core" "${hub}/06-packaging" "${hub}/lib" "${project}/scripts/linux/observant/lib" "${project}/third_party/OxidANT/scripts/linux/observant/lib"

# stand_in <file> <commands>: a program of the image or the hub, in Bash: the harness's stub is /bin/sh, which is dash on Ubuntu.
stand_in() { printf '#!/usr/bin/env bash\n%s\n' "$2" > "$1" || return 1; chmod +x "$1"; }

for plugin in "${OBSERVANT_GST_PLUGINS[@]}" openh264 libcamera; do echo "${plugin}" > "${plugin_dir}/libgst${plugin}.so"; done
for module in libnss3 libsoftokn3 libfreeblpriv3 libfreebl3; do echo "${module}" > "${image}/nss/${module}.so"; done
echo ort > "${image}/ort/libonnxruntime.so.1"
for file in scanner/gst-plugin-scanner cargo-target/observant/kataglyphis_observant; do stand_in "${image}/${file}" ':'; done
# The loader both launchers start: it prints what the program would see.
stand_in "${image}/ld-linux.so" 'env | grep "^GST_" | sort; printf "args: %s\n" "$*"'

stand_in "${work}/bin/pkg-config" 'echo "${IMAGE}/scanner"'
stand_in "${work}/bin/ldd" 'case "$1" in *libgstsrtp.so) echo "libnss3.so => ${IMAGE}/nss/libnss3.so (0x1)" ;; esac'
for tool in readelf patchelf; do stand_in "${work}/bin/${tool}" ':'; done
# The container is this shell, with the image's and the mounts' absolute paths moved into the fake ones.
stand_in "${work}/bin/nerdctl" '
case " $* " in *" observant-probe "*) exit 0 ;; esac
start="(^|[ \"=])"
moves=(-e "s#${start}/opt/#\\1${IMAGE}/opt/#g" -e "s#/lib/aarch64-linux-gnu/ld-linux-aarch64.so.1#${IMAGE}/ld-linux.so#g")
while [ "$1" != -s ]; do
  if [ "$1" = -v ]; then IFS=: read -r from to _ <<<"$2"; [ "${from#/}" != "${from}" ] || from="${IMAGE}/cargo-target"; moves+=(-e "s#${start}${to}\\b#\\1${from}#g"); fi
  shift
done
sed -E "${moves[@]}" | bash "$@"'
export IMAGE="${image}" PATH="${work}/bin:${PATH}" ORT_LIB_LOCATION="${image}/ort" LIBCAMERA_PREFIX="${image}/opt/libcamera"

# The hub's own GStreamer script, beside stand-ins that only record which files they find.
cp "${real_hub}/01-core/logging.sh" "${hub}/01-core/"
cp "${real_hub}/lib/cli-value-options.sh" "${hub}/lib/"
cp "${real_hub}/06-packaging/gstreamer-bundle.sh" "${real_hub}/06-packaging/"glibc-sonames.* "${hub}/06-packaging/"
stand_in "${hub}/ci-image-ref.sh" 'echo image'
stand_in "${hub}/06-packaging/check-ort-provenance.sh" ':'
stand_in "${hub}/06-packaging/elf-closure.sh" 'ls "$4" > "${CLOSURE_SAW}"'
printf 'stage_ort_wheel_licenses() { :; }\nverify_ort_wheel_package_licenses() { :; }\n' > "${hub}/06-packaging/ort-wheel-licenses.sh"
cp -R "${repo}/scripts/linux/lib" "${project}/scripts/linux/"
cp "${repo}/scripts/linux/observant/"*.sh "${project}/scripts/linux/observant/"
cp "${repo}/scripts/linux/observant/lib/"*.sh "${project}/scripts/linux/observant/lib/"
cp "${repo}/third_party/OxidANT/scripts/linux/observant/lib/producer-container.sh" "${project}/third_party/OxidANT/scripts/linux/observant/lib/"

pi="${project}/build/observant/pi-bundle"
# The Pi packager as a whole.
pack_pi() { env ANTFRASTRUCTURE_DIR="${work}/hub" KATAGLYPHIS_REPO_ROOT="${project}" CLOSURE_SAW="${work}/pi.closure" bash "${project}/scripts/linux/observant/package-producer-bundle.sh" 2>&1; }
# The package's steps from the plugins to the launcher; the ones before build the producer, the ones after wrap the bundle.
steps="$(sed -n '/^gst_plugin_dir=/,/^chmod 755 "${bundle}\/observant"$/p' "${repo}/scripts/linux/observant/package-observant.sh" \
  | sed -e "s#/opt/gstreamer/#${image}/opt/gstreamer/#g" -e "s#/lib/\${triplet}/\${loader}#${image}/ld-linux.so#")"
libraries="$(grep '^source "${script_dir}/lib/' "${repo}/scripts/linux/observant/package-observant.sh")"
pack_linux() {
  env ANTFRASTRUCTURE_DIR="${work}/hub" CLOSURE_SAW="${work}/linux.closure" LIBRARIES="${libraries}" STEPS="${steps}" bash -c '
    set -euo pipefail
    for file in antfrastructure bundle-runtime; do source "$1/scripts/linux/lib/$file.sh"; done
    script_dir="$1/scripts/linux/observant"
    eval "$LIBRARIES"
    source "$ANTFRASTRUCTURE_DIR/linux/scripts/06-packaging/ort-wheel-licenses.sh"
    bundle="$2" package=omni-observant loader=ld-linux.so triplet=any model_name=cat.onnx
    mkdir -p "$bundle/bin" "$bundle/lib/gstreamer-1.0"
    eval "$STEPS"' _ "${repo}" "$1" 2>&1
}

# bundle_has <plugin dir> <plugin>...: every one of them, or the first that is absent.
bundle_has() { local dir="$1" plugin; shift; for plugin in "$@"; do [ -f "${dir}/libgst${plugin}.so" ] || { echo "no ${plugin}"; return 1; }; done; }
# launched <VAR=value>... <launcher>: what the launcher hands to the loader, on a host with a GStreamer of its own.
launched() {
  env -u XDG_CACHE_HOME -u GST_REGISTRY GST_PLUGIN_PATH=/host GST_PLUGIN_SYSTEM_PATH=/host GST_PLUGIN_SYSTEM_PATH_1_0=/host GST_PLUGIN_SCANNER=/host \
    GST_PLUGIN_PATH_1_0=/host GST_PLUGIN_SCANNER_1_0=/host GST_REGISTRY_1_0=/host GST_REGISTRY_FORK=no HOME=/home/pi "$@" --camera auto 2>&1
}

t_case 'the Pi bundle is packed from the image'
t_assert_rc 0 pack_pi
t_case 'it carries every plugin the packages carry, and no H.264 encoder'
t_assert_ok bundle_has "${pi}/gstreamer-1.0" "${OBSERVANT_GST_PLUGINS[@]}" libcamera
t_assert_fails bundle_has "${pi}/gstreamer-1.0" openh264
t_case 'a stream needs srtp and debugutilsbad, a Pi camera rawparse'
t_assert_ok bundle_has "${pi}/gstreamer-1.0" srtp rsrtp debugutilsbad rawparse
t_case 'NSS lies in it before the closure looks'
t_assert_contains "$(tr '\n' ' ' < "${work}/pi.closure")" 'libfreebl3.so libfreeblpriv3.so'
t_assert_contains "$(cat "${work}/pi.closure")" 'libsoftokn3.so'
t_case 'its launcher starts the producer with the bundled GStreamer alone'
mv "${pi}/lib/ld-linux.so" "${pi}/lib/ld-linux-aarch64.so.1"
seen="$(launched "${pi}/run.sh")"
t_assert_contains "${seen}" "GST_PLUGIN_PATH=${pi}/gstreamer-1.0"
t_assert_contains "${seen}" "GST_PLUGIN_SCANNER=${pi}/libexec/gst-plugin-scanner-wrapper"
t_assert_contains "${seen}" 'GST_REGISTRY=/home/pi/.cache/observant/gst-registry.bin'
t_assert_contains "${seen}" "args: --library-path ${pi}/lib ${pi}/bin/kataglyphis_observant --camera auto"
t_assert_eq 2 "$(grep -c '^GST_PLUGIN_SYSTEM_PATH[_0-9]*=$' <<<"${seen}")"
t_assert_eq '' "$(grep -E '=(/host|no)$' <<<"${seen}")" 'nothing of the host'
t_case 'the scanner runs under the bundled loader too'
t_assert_contains "$("${pi}/libexec/gst-plugin-scanner-wrapper" -l 2>&1)" "args: --library-path ${pi}/lib ${pi}/libexec/gst-plugin-scanner -l"

t_case 'the packages take the same list, with H.264 as a second offer'
linux="${work}/linux"
t_assert_rc 0 pack_linux "${linux}"
t_assert_ok bundle_has "${linux}/lib/gstreamer-1.0" "${OBSERVANT_GST_PLUGINS[@]}" openh264 libcamera
t_assert_contains "$(tr '\n' ' ' < "${work}/linux.closure")" 'libfreebl3.so libfreeblpriv3.so'
t_case 'their launcher does the same, and a service keeps its own registry'
seen="$(launched GST_REGISTRY=/var/lib/x.bin "${linux}/observant")"
t_assert_contains "${seen}" "GST_PLUGIN_PATH=${linux}/lib/gstreamer-1.0"
t_assert_contains "${seen}" "GST_PLUGIN_SCANNER=${linux}/libexec/gst-plugin-scanner-wrapper"
t_assert_contains "${seen}" 'GST_REGISTRY=/var/lib/x.bin'
t_assert_eq '' "$(grep -E '=(/host|no)$' <<<"${seen}")" 'nothing of the host'
t_assert_contains "${seen}" "args: --library-path ${linux}/lib ${linux}/bin/kataglyphis_observant --camera auto"
t_assert_contains "$(launched XDG_CACHE_HOME=/cache "${linux}/observant")" 'GST_REGISTRY=/cache/omni-observant/gst-registry.bin'
t_assert_contains "$("${linux}/libexec/gst-plugin-scanner-wrapper" -l 2>&1)" "args: --library-path ${linux}/lib ${linux}/libexec/gst-plugin-scanner -l"

# refused <file in the image> <message>: neither bundle is packed without that file.
refused() {
  local out
  mv "${image}/$1" "${missing}/"
  for pack in pack_pi "pack_linux ${missing}/of-${1##*/}"; do
    t_assert_fails ${pack}
    out="$(${pack})"
    t_assert_contains "${out}" "$2"
  done
  mv "${missing}/${1##*/}" "${image}/$1"
}
t_case 'an image without a plugin, the scanner or an NSS module packs nothing'
refused opt/gstreamer/lib/multiarch/gstreamer-1.0/libgstsrtp.so 'GStreamer plugin srtp is in none'
refused scanner/gst-plugin-scanner 'gst-plugin-scanner is not in'
refused nss/libsoftokn3.so 'NSS module libsoftokn3.so is not beside'

t_summary
