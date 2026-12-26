#!/usr/bin/env bash
# On an amd64 PC: build this checkout's ObservANT for a riscv64 board in the family image, and put it beside the installed one.
set -euo pipefail

if [[ $# -ne 2 || "$1" == "-h" || "$1" == "--help" ]]; then
  printf 'usage: %s BOARD FOLDER  (BOARD: for ssh, with ObservANT installed; FOLDER: the target on it; needs ssh, and nerdctl or docker)\n' "$0"
  exit 2
fi
board="$1"
folder="$2"
installed="${INSTALLED:-/opt/omni-observant}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
oxidant="${OXIDANT:-$(cd "${here}/../../../../third_party/OxidANT" && pwd)}"
engine="${ENGINE:-$(command -v nerdctl || command -v docker)}"
# shellcheck source=scripts/linux/lib/antfrastructure.sh
source "${here}/../../lib/antfrastructure.sh"
_ci_image_ref_sh="$(antfrastructure_path linux/scripts/ci-image-ref.sh)"
image="${IMAGE:-$(bash "${_ci_image_ref_sh}")}"
work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT

# The new program runs on the installed one's libraries, so it links against exactly those.
# shellcheck disable=SC2029
ssh "${board}" "tar -cf - -C '${installed}' lib" | tar -xf - -C "${work}"

cat > "${work}/build.sh" << 'BUILD'
set -euo pipefail
mkdir -p /work/link/pkgconfig
for library in /work/lib/lib{gst*,glib,gobject,gio,gmodule}-*.so.*; do
  name="$(basename "${library}")"
  name="${name#lib}"
  name="${name%%.so.*}"
  ln -sf "${library}" "/work/link/lib${name}.so"
  package="${name}"
  # GStreamer's libraries are libgstapp-1.0, their packages gstreamer-app-1.0.
  [[ "${name}" != gst* || "${name}" == gstreamer-1.0 ]] || package="gstreamer-${name#gst}"
  version="$(env -u PKG_CONFIG_LIBDIR pkg-config --modversion "${package}")" || continue
  printf 'Name: %s\nDescription: %s\nVersion: %s\nLibs: -L/work/link -l%s\n' "${package}" "${package}" "${version}" "${name}" \
    > "/work/link/pkgconfig/${package}.pc"
done
export PKG_CONFIG_LIBDIR=/work/link/pkgconfig PKG_CONFIG_PATH='' PKG_CONFIG_ALLOW_CROSS=1
export CARGO_TARGET_RISCV64GC_UNKNOWN_LINUX_GNU_LINKER=riscv64-linux-gnu-gcc
export CARGO_TARGET_RISCV64GC_UNKNOWN_LINUX_GNU_RUSTFLAGS='-C link-arg=-Wl,--allow-shlib-undefined'
export CC_riscv64gc_unknown_linux_gnu=riscv64-linux-gnu-gcc CXX_riscv64gc_unknown_linux_gnu=riscv64-linux-gnu-g++
export CARGO_TARGET_DIR=/tmp/target
cd /src
cores="$(nproc)"
cargo build --locked --profile observant -p kataglyphis_observant --target riscv64gc-unknown-linux-gnu -j "$((cores / 3 + 1))"
cp /tmp/target/riscv64gc-unknown-linux-gnu/observant/kataglyphis_observant /work/
BUILD
"${engine}" run --rm --user 0 -v "${work}:/work" -v "${oxidant}:/src:ro" "${image}" bash /work/build.sh

# shellcheck disable=SC2029
tar -czf - -C "${work}" kataglyphis_observant | ssh "${board}" "set -e; mkdir -p '${folder}/bin'; tar -xzf - -C '${folder}/bin'
  for part in lib libexec models share web; do ln -sfn '${installed}/'\$part '${folder}/'\$part; done
  cp '${installed}/observant' '${folder}/observant'; '${folder}/observant' --help > /dev/null"
echo "ObservANT is in ${folder} on ${board}; start it with OBSERVANT=${folder}/observant"
