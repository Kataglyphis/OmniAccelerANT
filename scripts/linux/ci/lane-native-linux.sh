#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/linux/lib/ci-lane-libs.sh
source "$SCRIPT_DIR/../lib/ci-lane-libs.sh"
REPO_ROOT="$OMNI_LANE_REPO_ROOT"
source "$SCRIPT_DIR/../lib/gpu-ci-smoke.sh"
# shellcheck source=scripts/linux/lib/cpu-floor.sh
source "$SCRIPT_DIR/../lib/cpu-floor.sh"

usage() {
  omni_ci_usage lane-native-linux arch-auto build-mode-linux app-name-default package-formats-all no-package strict-checks run-docs part flutter-dir-optional help
  omni_ci_lane_notes "The native lane's body: ci-container-run-native-linux.sh runs it inside the CI image, agentic-build.sh too. It starts no container."
}

APP_NAME="$(resolve_app_name)"
MATRIX_ARCH="$(detect_arch)"
BUILD_MODE="release"
FLUTTER_DIR=""
PACKAGE_FORMATS="tar,appimage,flatpak,deb"
RUN_PACKAGING=1
RUN_DOCS="0"
STRICT_CHECKS=""
LANE_PART="all"

parse_omni_ci_options lane-native-linux "$@"

omni_ci_validate_lane_args "$APP_NAME" "$MATRIX_ARCH" "$BUILD_MODE" || exit 2
omni_ci_validate_part "$LANE_PART" || exit 2

STRICT_CHECKS="$(resolve_strict_checks "$STRICT_CHECKS")"

ensure_flutter_bin_on_path "$FLUTTER_DIR"

cd "$REPO_ROOT"

require_cmd flutter
require_cmd dart

# What the sources alone show. The build below reads nothing it makes, so CI runs the two side by side.
run_source_checks() {
  # One batch: every gate runs and assert_gates fails once; --strict-checks governs only the Dart half.
  gate_reset "code quality (${MATRIX_ARCH})"
  # One file for the lane and the push hook, so a suite that fails here has failed before the push on a clone with the hook.
  run_gate "script suites" bash scripts/linux/pre-push-checks.sh --lane
  # The checks' one test run writes the coverage the floor below reads; a second run cost 55 s.
  dart_lcov="build/coverage/lcov.info"
  rm -f "$dart_lcov"
  run_gate "flutter checks" run_flutter_common_checks "$STRICT_CHECKS" --coverage "$dart_lcov"
  run_gate "gersemi --check" run_cmake_format_check
  # The plugin's C++ against its .clang-format, graded only by LLVM_RELEASE's clang-format; its suite plants a deviation.
  run_gate "plugin clang-format --check" bash scripts/linux/check-plugin-cpp-format.sh
  # lib/ was 97.2 % covered on 2026-10-16 (87.4 % on 2026-10-12); raise the floor as it climbs.
  run_gate "dart coverage" bash "$(antfrastructure_path linux/scripts/05-frameworks/flutter/check-dart-coverage.sh)" \
    --min 96 --lcov "$dart_lcov" --exclude lib/src/rust/
  # The fetch gives the check its file; without one the lock-against-pin half would pass unread.
  run_gate "sqlite3.wasm" bash "$(antfrastructure_path linux/scripts/05-frameworks/flutter/setup-sqlite3-wasm.sh)" "$PWD"
  # Title vs manifest, sqlite3 lock vs the hub's pin, 8-bit icons: what no build step checks.
  run_gate "web artefacts" check_flutter_launcher_artifacts
  # A local run's flutter clean deletes build/; reusable-linux.yml uploads this copy for quality-report.toml's coverage row.
  if [[ -f "$dart_lcov" ]]; then
    mkdir -p logs/coverage
    cp "$dart_lcov" logs/coverage/lcov.info
  fi
  assert_gates
}

if [[ "$LANE_PART" != build ]]; then run_source_checks; fi
if [[ "$LANE_PART" == checks ]]; then exit 0; fi

flutter config --enable-linux-desktop

# Models are not tracked; the debug app the integration tests build loads OxidANT's checkout copy.
bash third_party/OxidANT/scripts/linux/fetch-models.sh

# linux/CMakeLists.txt reads it at configure time: the plugin's gtest target, built only by run_plugin_gtest.
export KATAGLYPHIS_PLUGIN_TESTS=1

# CMake reads CFLAGS and CXXFLAGS only on a build tree's first configure, which the clean guarantees.
omni_export_cpu_floor "$MATRIX_ARCH"
flutter clean
flutter build linux --"$BUILD_MODE"

# Release-only closure and gates before packaging. See docs/source/camera-native.md § Relocatable Linux bundles
if [[ "$BUILD_MODE" == "release" ]]; then
  bash scripts/linux/bundle-runtime-closure.sh --arch "$MATRIX_ARCH" --build-mode "$BUILD_MODE"

  build_dir="build/linux/${MATRIX_ARCH}/${BUILD_MODE}"
  gate_reset "bundle checks (${MATRIX_ARCH})"
  run_gate "knt ABI" bash scripts/linux/check-knt-abi.sh --arch "$MATRIX_ARCH" --build-mode "$BUILD_MODE"
  run_gate "runtime closure" bash scripts/linux/check-bundle-closure.sh --arch "$MATRIX_ARCH" --build-mode "$BUILD_MODE"
  # The app loads no distro plugin, so an element no bundled plugin provides is missing on every user machine.
  run_gate "bundled GStreamer elements" bash scripts/linux/check-bundle-gst-elements.sh --arch "$MATRIX_ARCH" --build-mode "$BUILD_MODE"
  run_gate "plugin gtest" run_plugin_gtest "$build_dir"
  # Release drops the profiling page and the core's probes; the profile build below is the check's positive control.
  run_gate "no profiling code" bash scripts/linux/check-no-profiling.sh \
    "${build_dir}/bundle/lib/libapp.so" "${build_dir}/bundle/lib/liboxidant.so"
  run_gate "rust toolchain" bash scripts/linux/check-rust-toolchain.sh --require-unwind "${build_dir}/bundle/lib/liboxidant.so"
  run_gate "unwinder order" bash "$(antfrastructure_path linux/scripts/05-frameworks/flutter/check-flutter-unwinder-order.sh)" \
    "${build_dir}/bundle/$(linux_binary_name)"
  # Hardening.cmake builds both with _FORTIFY_SOURCE=3, but they call nothing fortify can bound, so no __*_chk import can show it.
  run_gate "ELF hardening" bash "$(antfrastructure_path linux/scripts/06-packaging/verify-elf-hardening.sh)" \
    "${build_dir}/bundle/$(linux_binary_name).bin:executable:no-fortify" \
    "${build_dir}/bundle/lib/libkataglyphis_native_inference_plugin.so:library:no-fortify"
  if [[ "$MATRIX_ARCH" == "x64" ]]; then
    run_gate "cpu floor" omni_check_cpu_floor "$build_dir"
  fi
  assert_gates

  # Under the image's xvfb-run: the packaged bundle starts, and the app drives its integration test.
  prepare_text_models "${REPO_ROOT}/build/text-models"
  gate_reset "app under Xvfb (${MATRIX_ARCH})"
  run_gate "launch smoke" omni_ci_package_smoke run_launch_smoke "${build_dir}/bundle/$(linux_binary_name)"
  run_gate "launch smoke, bundled glibc" omni_ci_package_smoke run_bundled_glibc_launch_smoke "${build_dir}/bundle/$(linux_binary_name)"
  run_gate "detect check" omni_ci_package_smoke run_detect_check "${build_dir}/bundle/$(linux_binary_name)" \
    third_party/OxidANT/crates/inference/tests/fixtures/two_cats.jpg
  run_gate "text check" omni_ci_package_smoke run_text_check "${build_dir}/bundle/$(linux_binary_name)" \
    "${REPO_ROOT}/build/text-models/tiny"
  # The clean-host job runs both checks with each installed package; it has no checkout.
  mkdir -p "${REPO_ROOT}/out/clean-host-fixtures/tiny" && cp -R "${REPO_ROOT}/build/text-models/tiny/." "${REPO_ROOT}/out/clean-host-fixtures/tiny/" &&
    cp third_party/OxidANT/crates/inference/tests/fixtures/two_cats.jpg "${REPO_ROOT}/out/clean-host-fixtures/"
  run_gate "integration test" omni_ci_package_smoke run_integration_test
  # Rust -> knt_push_frame -> texture with a test pattern: CI has no camera, and the push path needs none.
  run_gate "webcam frame test" omni_ci_package_smoke run_integration_test integration_test/webcam_frame_test.dart
  # The native photo page: a fake dialog hands over OxidANT's photo, two cats back through detectRgba.
  run_gate "image detection test" omni_ci_package_smoke run_integration_test integration_test/image_detection_test.dart \
    --dart-define=KATAGLYPHIS_DETECT_IMAGE="${REPO_ROOT}/third_party/OxidANT/crates/inference/tests/fixtures/two_cats.jpg"
  # The chain GenAI through OxidANT's bridge: the tiny model's exact tokens and SmolLM2-135M's answer, downloaded by the app.
  text_models="${REPO_ROOT}/build/text-models"
  run_gate "text generation test" omni_ci_package_smoke run_integration_test integration_test/text_generate_test.dart \
    --dart-define=KATAGLYPHIS_TINY_MODEL_DIR="${text_models}/tiny" \
    --dart-define=KATAGLYPHIS_LLM_MODEL_ROOT="${text_models}/downloaded"
  # OxidANT's agent loop: a scripted endpoint's and the tiny model's calls against the Rust read tools and the app's acts.
  run_gate "agent test" omni_ci_package_smoke run_integration_test integration_test/agent_test.dart \
    --dart-define=KATAGLYPHIS_TINY_MODEL_DIR="${text_models}/tiny"
  # OxidANT's index over a folder of the test's own, answered by a scripted model server on loopback.
  run_gate "own files test" omni_ci_package_smoke run_integration_test integration_test/knowledge_test.dart
  # One arch is enough to track the Dart side, and a profile build costs minutes.
  if [[ "$MATRIX_ARCH" == "x64" ]]; then
    run_gate "frontend performance" omni_ci_package_smoke run_frontend_performance
    profile_lib="build/linux/${MATRIX_ARCH}/profile/bundle/lib"
    run_gate "profiling code in profile" bash scripts/linux/check-no-profiling.sh --expect-present \
      "${profile_lib}/libapp.so" "${profile_lib}/liboxidant.so"
  fi
  assert_gates
else
  echo "Info: runtime closure and bundle gates are release-only (build-mode is '$BUILD_MODE')."
fi

if [[ "$RUN_PACKAGING" -eq 1 && "$BUILD_MODE" == "release" ]]; then
  _strict_package_arg=()
  if maybe_truthy "$STRICT_CHECKS"; then
    _strict_package_arg+=(--strict)
  fi
  bash scripts/linux/package-linux.sh --arch "$MATRIX_ARCH" --app-name "$APP_NAME" --formats "$PACKAGE_FORMATS" "${_strict_package_arg[@]}"
  if [[ ",${PACKAGE_FORMATS}," == *,flatpak,* ]]; then
    gate_reset "app flatpak under Xvfb (${MATRIX_ARCH})"
    run_gate "flatpak launch smoke" run_flatpak_launch_smoke "$APP_NAME"
    assert_gates
  fi
elif [[ "$RUN_PACKAGING" -eq 1 ]]; then
  echo "Info: packaging skipped because --build-mode is '$BUILD_MODE' (packaging is release-only)."
else
  echo "Info: packaging skipped (--no-package)."
fi

# Docs
case "${RUN_DOCS,,}" in
  1|true|yes|y|on)
    if [[ "$MATRIX_ARCH" == "x64" ]]; then
      bash scripts/linux/generate-docs.sh
    else
      echo "Info: docs generation is only enabled on x64; skipping for arch '$MATRIX_ARCH'."
    fi
    ;;
esac
