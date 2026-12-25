#!/usr/bin/env bash
# On an amd64 PC: build llama.cpp for a SpacemiT K3 in the family image, with the AI instructions and without, and copy it there.
set -euo pipefail

if [[ $# -ne 2 || "$1" == "-h" || "$1" == "--help" ]]; then
  printf 'usage: %s BOARD FOLDER  (BOARD: the K3 for ssh, FOLDER: the target on it; needs git, ssh, and nerdctl or docker)\n' "$0"
  exit 2
fi
board="$1"
folder="$2"
llama_commit=e251ff1fd3fb062bd2c7dda9d0c228039f1b06b8
# ggml-org/llama.cpp#32194, faster with longer texts: the commit it starts from and its newest one.
attention_from=08c00f2becc85024ef5cb4d705e402bf9a65b0a0
attention_to=940a2063c76de5e4fb7b2251bf4966f3e13702a9
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
engine="${ENGINE:-$(command -v nerdctl || command -v docker)}"
# shellcheck source=scripts/linux/lib/antfrastructure.sh
source "${here}/../../lib/antfrastructure.sh"
_ci_image_ref_sh="$(antfrastructure_path linux/scripts/ci-image-ref.sh)"
image="${IMAGE:-$(bash "${_ci_image_ref_sh}")}"
work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT

git -C "${work}" init -q llama
git -C "${work}/llama" fetch -q --depth 1 https://github.com/ggml-org/llama.cpp "${llama_commit}"
git -C "${work}/llama" checkout -q FETCH_HEAD
git -C "${work}/llama" fetch -q --depth 1 https://github.com/ggml-org/llama.cpp "${attention_from}" "${attention_to}"
git -C "${work}/llama" diff "${attention_from}" "${attention_to}" -- ggml/src/ggml-cpu/spacemit | git -C "${work}/llama" apply --3way
python3 -I "${here}/k3_llama_fixes.py" "${work}/llama/ggml/src/ggml-cpu/spacemit"

# The board's own C library, so that the programs fit it.
mkdir "${work}/sysroot"
# shellcheck disable=SC2029
ssh "${board}" 'cd / && l=usr/lib/riscv64-linux-gnu && tar -cf - --ignore-failed-read usr/include usr/lib/gcc/riscv64-linux-gnu usr/lib/ld-linux-riscv64* \
  $l/*crt*.o $l/libc.so* $l/libc_nonshared.a $l/libm.so* $l/libstdc++.so* $l/libgcc_s.so* $l/libpthread* $l/libdl* $l/librt* $l/ld-linux*' \
  | tar -xf - -C "${work}/sysroot"
ln -s usr/lib "${work}/sysroot/lib"

cat > "${work}/build.sh" << 'BUILD'
set -euo pipefail
gcc="$(echo /work/sysroot/usr/lib/gcc/riscv64-linux-gnu/*)"
flags="--gcc-install-dir=${gcc}"
options=(-DGGML_RVV=ON -DGGML_RV_ZVFH=ON -DGGML_RV_ZFH=ON -DGGML_RV_ZICBOP=ON -DGGML_RV_ZIHINTPAUSE=ON -DGGML_RV_ZBA=ON)
if [ "$1" = ai ]; then
  # llama.cpp names this extension only for GCC 15 and later, and the image's clang needs it to know SpacemiT's instructions.
  flags+=" -Xclang -target-feature -Xclang +xsmtvdotii"
  options+=(-DGGML_CPU_RISCV64_SPACEMIT=ON -DGGML_CPU_REPACK=OFF)
fi
cmake -G Ninja -S /work/llama -B "/tmp/$1" -DCMAKE_BUILD_TYPE=Release -DCMAKE_SYSTEM_NAME=Linux -DCMAKE_SYSTEM_PROCESSOR=riscv64 \
  -DCMAKE_C_COMPILER="$(command -v clang)" -DCMAKE_CXX_COMPILER="$(command -v clang++)" -DCMAKE_C_COMPILER_TARGET=riscv64-linux-gnu \
  -DCMAKE_CXX_COMPILER_TARGET=riscv64-linux-gnu -DCMAKE_SYSROOT=/work/sysroot -DCMAKE_FIND_ROOT_PATH_MODE_PROGRAM=NEVER \
  -DCMAKE_FIND_ROOT_PATH_MODE_LIBRARY=ONLY -DCMAKE_FIND_ROOT_PATH_MODE_INCLUDE=ONLY -DCMAKE_FIND_ROOT_PATH_MODE_PACKAGE=ONLY \
  "-DCMAKE_C_FLAGS=${flags}" "-DCMAKE_CXX_FLAGS=${flags}" -DCMAKE_EXE_LINKER_FLAGS=-fuse-ld=lld -DBUILD_SHARED_LIBS=OFF -DGGML_NATIVE=OFF \
  -DGGML_CCACHE=OFF -DLLAMA_OPENSSL=OFF -DLLAMA_BUILD_TESTS=OFF -DLLAMA_BUILD_EXAMPLES=OFF -DLLAMA_BUILD_UI=OFF -DLLAMA_USE_PREBUILT_UI=OFF \
  -DLLAMA_BUILD_APP=OFF "${options[@]}" > "/work/$1.log" 2>&1
cmake --build "/tmp/$1" --target llama-server llama-bench -j "$(($(nproc) / 3))" >> "/work/$1.log" 2>&1
mkdir -p "/work/out/llama-$1"
cp "/tmp/$1/bin/llama-server" "/tmp/$1/bin/llama-bench" "/work/out/llama-$1/"
BUILD
if ! "${engine}" run --rm --user 0 -v "${work}:/work" "${image}" bash -lc 'bash /work/build.sh ai & bash /work/build.sh rvv && wait $!'; then
  tail -n 20 "${work}/ai.log" "${work}/rvv.log" >&2
  exit 1
fi
grep -q 'IME_SPEC:.*IME2' "${work}/ai.log" || {
  echo 'The AI build has no instructions for the A100 cores.' >&2
  exit 1
}
# shellcheck disable=SC2029
tar -czf - -C "${work}/out" . | ssh "${board}" "mkdir -p '${folder}' && tar -xzf - -C '${folder}'"
echo "llama-ai and llama-rvv are in ${folder} on ${board}"
