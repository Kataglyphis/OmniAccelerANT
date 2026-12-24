#!/usr/bin/env bash
# On an amd64 PC: build SpacemiT's plugin for ONNX Runtime, and copy it with the scratch memory's library to a K3.
set -euo pipefail

if [[ $# -ne 2 || "$1" == "-h" || "$1" == "--help" ]]; then
  printf 'usage: %s BOARD FOLDER  (BOARD: the K3 for ssh, or - for a folder on this PC; needs git, curl, ssh, and nerdctl or docker)\n' "$0"
  exit 2
fi
board="$1"
folder="$2"
plugin_commit=0d2b4f00c76037bc94d0fe1eb2eefaf14f5cb3ed
toolchain=spacemit-toolchain-linux-glibc-x86_64-v1.2.4.tar.xz
tcm=spacemit-tcm_3.0.0+3_riscv64.deb
tcm_sha=2763b8946791f47fd20d4bda55e3680c3548e7a6893e605e30e1cbb4455f5fa5
toolchain_sha=f93b4a16de8c7cd6a147cddcfb490678e88df35570e178b3164138be28fa06b6
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
engine="${ENGINE:-$(command -v nerdctl || command -v docker)}"
# shellcheck source=scripts/linux/lib/antfrastructure.sh
source "${here}/../../lib/antfrastructure.sh"
_ci_image_ref_sh="$(antfrastructure_path linux/scripts/ci-image-ref.sh)"
image="${IMAGE:-$(bash "${_ci_image_ref_sh}")}"
work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT

git -C "${work}" init -q plugin
git -C "${work}/plugin" fetch -q --depth 1 https://github.com/spacemit-com/spacemit-ep "${plugin_commit}"
git -C "${work}/plugin" checkout -q FETCH_HEAD
git -C "${work}/plugin" submodule update -q --init --depth 1 -- thirdparty/spine-kernel
curl -fsSL --retry 3 -o "${work}/${toolchain}" \
  "${TOOLCHAIN_URL:-https://github.com/spacemit-com/toolchain/releases/download/v1.2.4}/${toolchain}"
curl -fsSL --retry 3 -o "${work}/${tcm}" "https://ppa.launchpadcontent.net/spacemit/k3/ubuntu/pool/main/s/spacemit-tcm/${tcm}"
printf '%s  %s\n' "${toolchain_sha}" "${work}/${toolchain}" "${tcm_sha}" "${work}/${tcm}" | sha256sum --quiet -c -
mkdir "${work}/toolchain"
tar -xJf "${work}/${toolchain}" --strip-components=1 -C "${work}/toolchain"

cat > "${work}/build.sh" << 'BUILD'
set -euo pipefail
dpkg-deb -x /work/spacemit-tcm_*.deb /work/tcm
cd /work/plugin
git config --global --add safe.directory '*'
# The image has no automake, and its compiler cache does not know SpacemiT's compiler.
export ACLOCAL=true AUTOMAKE=true AUTOCONF=true AUTOHEADER=true
unset CMAKE_C_COMPILER_LAUNCHER CMAKE_CXX_COMPILER_LAUNCHER
cores="$(nproc)"
jobs="$((cores / 3 + 1))"
export RISCV_ROOT_PATH=/work/toolchain SPACEMIT_EP_INSTALL_DIR=/work/sdk CMAKE_GENERATOR=Ninja CMAKE_BUILD_PARALLEL_LEVEL="${jobs}"
bash scripts/build.sh riscv64 Release --release -DSPACEMIT_EP_DEPS_SOURCE=UPSTREAM -DSPINE_KERNEL_DEPS_SOURCE=UPSTREAM \
  -DSPACEMIT_EP_BUILD_PYTHON=OFF > /work/build.log 2>&1
BUILD
if ! "${engine}" run --rm --user 0 -v "${work}:/work" "${image}" bash -lc 'bash /work/build.sh; code=$?; chmod -R a+rwX /work; exit "${code}"'; then
  tail -n 30 "${work}/build.log" >&2
  exit 1
fi
[[ -e "${work}/sdk/lib/libonnxruntime_ep_spacemit.so" ]] || {
  echo 'The build made no libonnxruntime_ep_spacemit.so.' >&2
  exit 1
}
mkdir -p "${work}/out"
mv "${work}/sdk/lib" "${work}/out/lib"
mv "${work}/tcm/usr/lib" "${work}/out/tcm"
if [[ "${board}" == - ]]; then
  mkdir -p "${folder}"
  cp -a "${work}/out/." "${folder}/"
else
  # shellcheck disable=SC2029
  tar -czf - -C "${work}/out" lib tcm | ssh "${board}" "mkdir -p '${folder}' && tar -xzf - -C '${folder}'"
fi
echo "The plugin is in ${folder}/lib, the scratch memory's library in ${folder}/tcm"
