#!/usr/bin/env bash
# The plugin's Android pipeline code, compiled for Linux and run on real GStreamer; not covered: Android's own sinks.
set -euo pipefail
# suite-lane-only: clang, GStreamer's headers and a JDK, which only the image ships together
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
test_dir="${repo}/packages/kataglyphis_native_inference/android/src/test/cpp"
work="$(mktemp -d)"
trap 'rm -rf -- "${work}"' EXIT

java_home="${JAVA_HOME:-$(dirname "$(dirname "$(readlink -f "$(command -v javac)")")")}"
read -ra gstreamer <<< "$(pkg-config --cflags --libs gstreamer-1.0 gstreamer-app-1.0 gstreamer-video-1.0)"
clang++ -std=c++17 -g -I "${test_dir}" -isystem "${java_home}/include" -isystem "${java_home}/include/linux" \
  "${test_dir}/gstreamer_native_test.cpp" -o "${work}/gstreamer-native-test" "${gstreamer[@]}" -pthread

if ! "${work}/gstreamer-native-test" > "${work}/output" 2>&1; then
  cat "${work}/output" >&2
  exit 1
fi
tail -n 1 "${work}/output"
