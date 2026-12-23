#!/usr/bin/env bash
# check-gpu-image-runtime.sh on a stand-in image: the runtime is one wheel's, and AMD's plugin module and texts are there.
set -euo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
# shellcheck source=third_party/ANTfrastructure/linux/scripts/tests/gpu-package-fixture.sh
source "${ANTFRASTRUCTURE_DIR:-$repo/third_party/ANTfrastructure}/linux/scripts/tests/gpu-package-fixture.sh"
gpu_fixture_start
image="$GPU_FIXTURE/image" lib="$GPU_FIXTURE/prefix/lib"
printf 'int core(void) { return 17; }\n' > "$GPU_FIXTURE/core.c"
cc -shared -fPIC -g "$GPU_FIXTURE/core.c" -o "$image/onnxruntime/capi/libonnxruntime.so.1"
gpu_fixture_wheel
mkdir -p "$GPU_FIXTURE/prefix/include"
cp -R "$image/onnxruntime/capi" "$lib"
check() { ORT_LIB_LOCATION="$lib" bash "$repo/scripts/linux/check-gpu-image-runtime.sh" "$1"; }
refusal() { check "$1" 2>&1; }

t_case 'the prefix needs its headers, and a provider of ours'
t_assert_contains "$(refusal cuda)" 'ONNX Runtime headers are missing'
touch "$GPU_FIXTURE/prefix/include/onnxruntime_cxx_api.h"
t_assert_rc 2 check rocm

t_case "the GPU prefix holds its wheel's own bytes"
t_assert_ok check cuda
printf x >> "$lib/libonnxruntime_providers_cuda.so"
t_assert_contains "$(refusal cuda)" 'expected one wheel'
cp "$image/onnxruntime/capi/libonnxruntime_providers_cuda.so" "$lib/"
strip --strip-all "$lib/libonnxruntime.so.1"
t_assert_contains "$(refusal cuda)" 'expected one wheel'

t_case "AMD's plugin loads into the wheel's core as the image strips it, without a provider beside it"
rm "$lib/"libonnxruntime_providers_*
t_assert_ok check migraphx
t_assert_contains "$(refusal cuda)" 'GPU image is missing libonnxruntime_providers_shared.so'
printf x >> "$lib/libonnxruntime.so.1"
t_assert_contains "$(refusal migraphx)" 'expected one wheel'

t_case "an image without the plugin's texts or module is refused by name"
mv "$image/plugin/provenance.txt" "$GPU_FIXTURE/"
t_assert_contains "$(refusal migraphx)" 'missing, empty or linked plugin provenance'
mv "$GPU_FIXTURE/provenance.txt" "$image/plugin/"
rm "$image/plugin/lib/libmigraphx-ep.so"
t_assert_contains "$(refusal migraphx)" 'This image has no MIGraphX plugin module'
t_summary
