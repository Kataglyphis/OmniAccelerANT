#!/usr/bin/env bash

_container_steps_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/linux/lib/antfrastructure.sh
source "${_container_steps_dir}/antfrastructure.sh"

antfrastructure_source linux/scripts/01-core/platform.sh
antfrastructure_source linux/scripts/01-core/logging.sh
# Sourced here for every checking driver; only drivers open a batch, never a helper below.
antfrastructure_source linux/scripts/01-core/gates.sh
# flutter_lane_prepare_env / flutter_build_web - see the block below.
antfrastructure_source linux/scripts/05-frameworks/flutter/lane-prologue.sh

# is_truthy plus a bare "y" and mixed case.
maybe_truthy() {
  local value="${1:-}"
  if is_truthy "${value,,}" || [[ "${value,,}" == "y" ]]; then
    return 0
  fi
  return 1
}

# Tracked files only (AGENTS.md § 4); the driver resolves on its own line, as set -e is off inside run_gate.
run_flutter_common_checks() {
  local strict_mode="${1:-0}" strict_flag checks platform=vm prev="" arg
  shift || true
  if maybe_truthy "$strict_mode"; then strict_flag=true; else strict_flag=false; fi
  # The plugin's suite runs on the platform the hub's gate is given.
  for arg in "$@"; do
    if [[ "$prev" == --test-platform ]]; then platform="$arg"; fi
    prev="$arg"
  done
  checks="$(antfrastructure_path linux/scripts/05-frameworks/flutter/flutter_checks.sh)" || return 1
  # As an extra package the plugin resolves before analyze; another lane's package_config would not resolve.
  bash "$checks" --strict "$strict_flag" --extra-package "$KATAGLYPHIS_PLUGIN_PACKAGE" "$@" || return 1
  run_plugin_dart_tests "$strict_flag" "$platform"
}

KATAGLYPHIS_PLUGIN_PACKAGE="packages/kataglyphis_native_inference"

# load_android_signing [dir]: the release key CI mounts, as the variables android/app/build.gradle.kts reads; none keeps the debug key.
load_android_signing() {
  local dir="${1:-/run/secrets/android-signing}" name
  [[ -f "${dir}/keystore" ]] || return 0
  export OMNI_ANDROID_KEYSTORE="${dir}/keystore"
  for name in KEYSTORE_PASSWORD KEY_ALIAS KEY_PASSWORD; do
    printf -v "OMNI_ANDROID_${name}" '%s' "$(cat "${dir}/$(tr 'A-Z_' 'a-z-' <<< "$name")")" || return 1
    export "OMNI_ANDROID_${name?}"
  done
}

# check_built_apk <apk> <build-mode>: every gate a finished APK passes before the emulator runs it.
check_built_apk() {
  local apk="$1" build_mode="$2" label signer=()
  label="$(sed -n 's/^  display_name: //p' pubspec.yaml | tr -d '\r')"
  if maybe_truthy "${OMNI_REQUIRE_RELEASE_KEY:-false}"; then signer=(--require-release-key); fi
  verify_flutter_package_license "$apk" '*flutter_assets/NOTICES.Z' || return 1
  check_native_license_coverage "$apk" android || return 1
  bash scripts/linux/check-apk-abi.sh --apk "$apk" || return 1
  bash scripts/linux/check-apk-identity.sh --apk "$apk" --label "$label" ${signer[@]+"${signer[@]}"} || return 1
  bash scripts/linux/check-rust-toolchain.sh --apk "$apk" || return 1
  if [[ "$build_mode" == "release" ]]; then
    bash scripts/linux/check-no-profiling.sh --apk "$apk" || return 1
  fi
}

# One shared gate checks both committed web assets and Android launcher resources.
check_flutter_launcher_artifacts() {
  local check
  check="$(antfrastructure_path linux/scripts/05-frameworks/flutter/check-web-artefacts.py)" || return $?
  python3 "$check" --repo-root "$KATAGLYPHIS_REPO_ROOT"
}

# The hub's checks test the root package only; the plugin's own suite is graded with the same strictness.
run_plugin_dart_tests() {
  local strict_flag="${1:-true}" platform="${2:-vm}" test_args=()
  # As in the hub's gate: Chrome only where the image ships it.
  if [[ "$platform" == chrome && -n "${CHROME_EXECUTABLE:-}" ]]; then test_args=(--platform chrome); fi
  echo "[Info] Dart tests of ${KATAGLYPHIS_PLUGIN_PACKAGE} (${test_args[*]:-vm})"
  if (cd "$KATAGLYPHIS_PLUGIN_PACKAGE" && flutter pub get && flutter test ${test_args[@]+"${test_args[@]}"}); then
    return 0
  fi
  if [[ "$strict_flag" == true ]]; then
    return 1
  fi
  echo "[Warn] the plugin's Dart tests failed (non-strict, continuing)." >&2
}

# EXCLUDE_FROM_ALL keeps the gtest out of the app build, so this builds it by name; KATAGLYPHIS_PLUGIN_TESTS=1 must reach the configure.
run_plugin_gtest() {
  local build_dir="${1:?app build dir required}"
  cmake --build "$build_dir" --target kataglyphis_native_inference_test || return 1
  # The frame path timing case writes here; reusable-linux.yml hands it to the hub's bench-history.
  mkdir -p out/perf
  KNT_FRAME_TIMING_JSON="${PWD}/out/perf/frame-path.json" \
    ctest --test-dir "${build_dir}/plugins/kataglyphis_native_inference" --output-on-failure --no-tests=error
}

# The executable CMake names, read where it is set rather than guessed from the package name.
linux_binary_name() {
  sed -n 's/^set(BINARY_NAME "\([^"]*\)")$/\1/p' linux/CMakeLists.txt
}

# <seconds> <name> <command...>: a missing library or a startup crash ends the app at once; timeout's 124 means it was still up.
launch_for() {
  local seconds="$1" name="$2" rc=0 log
  shift 2
  log="$(mktemp)"
  xvfb-run -a timeout "$seconds" "$@" > "$log" 2>&1 || rc=$?
  cat "$log"
  if [[ "$rc" -ne 124 ]]; then
    echo "[Error] ${name} exited with ${rc} within ${seconds} s" >&2
    rm -f "$log"
    return 1
  fi
  # runtime_paths.cc turns GStreamer's scanner fork off in a bundle, which ships no scanner; the warning means it did not.
  if grep -q "External plugin loader failed" "$log"; then
    echo "[Error] GStreamer tried its external plugin scanner from the bundle" >&2
    rm -f "$log"
    return 1
  fi
  rm -f "$log"
  echo "[Info] ${name} still running after ${seconds} s"
}

run_launch_smoke() {
  local exe="${1:?executable required}"
  if [[ ! -x "$exe" ]]; then
    echo "[Error] no executable at ${exe}" >&2
    return 1
  fi
  launch_for "${2:-20}" "$(basename "$exe")" "$exe"
}

# <exe> <photo>: two confident cats in the photo pass and a blank frame fails, through the app's own decoder and bridge.
run_detect_check() {
  local exe="${1:?executable required}" photo="${2:?photo required}" blank rc=0
  blank="$(mktemp --suffix=.png)"
  # A subshell keeps the harness's handlers out of the lane; a flat-colour frame has nothing to detect.
  (antfrastructure_source linux/scripts/lib/test-harness.sh && t_write_png "$blank" 64 64) || { rm -f "$blank"; return 1; }
  xvfb-run -a timeout 120 "$exe" --detect-check "$photo" || rc=$?
  if [[ "$rc" -ne 0 ]]; then
    rm -f "$blank"
    echo "[Error] --detect-check ${photo} exited ${rc}: fewer than two confident cats" >&2
    return 1
  fi
  xvfb-run -a timeout 120 "$exe" --detect-check "$blank" || rc=$?
  rm -f "$blank"
  if [[ "$rc" -ne 1 ]]; then
    echo "[Error] --detect-check on a blank image exited ${rc}, not 1" >&2
    return 1
  fi
  echo "[Info] --detect-check passed on ${photo} and failed on a blank image"
}

# <exe> <model-dir>: the bundled GenAI decodes the hub's tiny model, and a missing model directory exits 1.
run_text_check() {
  local exe="${1:?executable required}" model="${2:?model directory required}" rc=0
  xvfb-run -a timeout 120 "$exe" --text-check "$model" || rc=$?
  if ((rc != 0)); then
    echo "[Error] --text-check ${model} exited ${rc}: the bundled GenAI did not decode defg, or 7 within the schema" >&2
    return 1
  fi
  xvfb-run -a timeout 120 "$exe" --text-check "${model}.missing" || rc=$?
  if ((rc != 1)); then
    echo "[Error] --text-check on a missing model exited ${rc}, not 1" >&2
    return 1
  fi
  echo "[Info] --text-check decoded ${model} and failed on a missing one"
}

# The image's glibc is the bundled one, so the launcher takes the host's path; this forces the bundled loader.
run_bundled_glibc_launch_smoke() {
  local exe="${1:?executable required}"
  launch_for "${2:-20}" "$(basename "$exe") through the bundled glibc" env KATAGLYPHIS_BUNDLED_GLIBC=1 "$exe"
}

# <app name>: its flatpak as a user starts it, on the runtime's glibc and GL drivers, which no other check reaches.
run_flatpak_launch_smoke() {
  local app_name="${1:?app name required}" bundle app_id rc=0
  antfrastructure_source linux/scripts/lib/app-packaging.sh || return 1
  bundle="out/$(app_packaging_sanitize_package_name "$app_name")-$(app_packaging_get_pubspec_version).flatpak"
  app_packaging_flatpak_install_user "$bundle" || return 1
  app_id="$(flatpak list --user --app --columns=application)"
  if [[ -z "$app_id" || "$app_id" == *$'\n'* ]]; then
    echo "[Error] expected one app in the user installation after installing ${bundle}, found: ${app_id:-none}" >&2
    return 1
  fi
  launch_for "${2:-20}" "flatpak ${app_id}" flatpak run --user "$app_id" || rc=$?
  flatpak uninstall --user -y --noninteractive "$app_id" > /dev/null 2>&1 || true
  return "$rc"
}

# A debug build under build/linux/<arch>/debug, so the release bundle stays as packaged; non-incremental cargo is sccache-cacheable.
run_integration_test() {
  local target="${1:-integration_test/simple_test.dart}"
  shift || true
  CARGO_INCREMENTAL=0 xvfb-run -a flutter test "$target" -d linux "$@"
}

# <dir>: the hub's tiny GenAI model; the text test downloads OxidANT's llm.lock models itself, as the app does.
prepare_text_models() {
  local dir="${1:?model directory required}"
  python3 "$(antfrastructure_path linux/scripts/lib/tiny-genai-model.py)" --out "${dir}/tiny"
}

# Frame timings in profile mode, the median of three cold starts in out/perf/frontend.json: one slow frame failed a run, and flutter clean empties build/.
run_frontend_performance() {
  local runs=out/perf/runs _
  rm -rf "${runs}"
  for _ in 1 2 3; do
    CARGO_INCREMENTAL=0 OMNI_PERF_RUNS="${runs}" xvfb-run -a flutter drive --profile -d linux \
      --driver=test_driver/perf_driver.dart --target=integration_test/performance_test.dart || return 1
  done
}

# No strictness switch: wrap it in run_gate. See docs/source/project-operations.md § The CMake format gate
run_cmake_format_check() {
  if [ "$#" -gt 0 ]; then
    echo "Error: run_cmake_format_check takes no arguments (got: $*)." >&2
    echo "       It used to take a strictness flag and IGNORE the verdict when that" >&2
    echo "       flag was false. Wrap the call in run_gate instead of passing one." >&2
    return 2
  fi
  antfrastructure_source linux/scripts/lib/code-quality.sh || return 1

  # Bare call: its failures exit via err(), and only run_gate's subshell turns that into a recorded failure.
  CODE_QUALITY_VENV_DIR="${PWD}/.venv" code_quality_ensure_cmake_format

  if [[ ! -f .cmake-format.yaml ]]; then
    echo "Error: no .cmake-format.yaml at the repo root; without it cmake-format silently" >&2
    echo "       falls back to its built-in defaults. Restore the consumer copy with" >&2
    echo "       ANTfrastructure shared/config/Sync-SharedConfig.ps1 -Write (docs/source/project-operations.md § The CMake format gate)." >&2
    return 1
  fi

  # shellcheck disable=SC2034  # read by code_quality_find_cmake_files.
  local CODE_QUALITY_CMAKE_EXCLUDE_PATHS=(
    './third_party/*'           # submodules: vendored, formatted by their own repos
    '*/build/*'                 # build output at ANY depth: the root Flutter/cargokit tree
                                # and example builds too, since find walks the working tree
    '*/ephemeral/*'             # Flutter tool rewrites these on every pub get
    '*/.plugin_symlinks/*'      # pub's junction farm into packages/
    '*/.cxx/*'                  # Android Gradle CMake build trees (compiler probes etc.)
    '*/flutter/CMakeLists.txt'  # header: "It should not be edited."
    '*/generated_plugins.cmake' # header: "Generated file, do not edit."
    './rust_builder/cargokit/*' # vendored Cargokit (rust_builder/cargokit/README)
    './.venv/*'                 # the venv this very gate bootstraps
    './.pub-cache/*'            # pub's download cache. 5b62a5c moved PUB_CACHE to
                                # <repo>/.pub-cache, so dependency CMake lands in-tree.
  )
  local -a cmake_files
  mapfile -t cmake_files < <(code_quality_find_cmake_files | sort)
  if [[ ${#cmake_files[@]} -eq 0 ]]; then
    echo "Error: the CMake format gate matched no files; the exclude globs are over-broad." >&2
    return 1
  fi

  echo "[Info] cmake-format --check on ${#cmake_files[@]} CMake files."
  # Upstream's runner passes -c only when the config exists; the caller's run_gate records the status.
  code_quality_run_cmake_format --check "${cmake_files[@]}"
}

# docs/source/platforms.md § When the image is at fault.
setup_compiler_cache() {
  antfrastructure_source linux/scripts/01-core/compiler-cache.sh
  setup_sccache
  echo "[Info] SCCACHE_DIR=${SCCACHE_DIR:-<unset>}  RUSTC_WRAPPER=${RUSTC_WRAPPER:-<unset>}"
  # The resolver hides the start's own log, so the server says which levels it took.
  sccache --show-stats 2>/dev/null | grep -m1 '^Cache location' | sed 's/^/[Info] sccache /' || true
  # The container's exit kills the server with its S3 uploads still queued; without an S3 level the drain asks nothing.
  if declare -F sccache_s3_drain >/dev/null; then
    trap 'sccache_s3_drain || true' EXIT
  fi
}

# The image's clang cfg selects the source-built GCC; verified, as an older image links the distro one.
export_toolchain_env() {
  export CC=clang CXX=clang++
  antfrastructure_source linux/scripts/01-core/cross-gcc.sh || return 1
  local want got
  want="$(gcc_toolchain_resolve_prefix)" || {
    echo "[Error] no source-built GCC in this image; clang cannot link the image's libraries." >&2
    return 1
  }
  got="$("$CXX" -v -x c++ /dev/null -fsyntax-only 2>&1 | sed -n 's/^Selected GCC installation: //p')"
  case "$got" in
    "$want"/*) echo "[Info] CC=$CC CXX=$CXX, selecting ${got}" ;;
    *)
      echo "[Error] clang++ selects '${got:-no GCC}', not ${want}: this image predates hub CON16 (the clang cfg)." >&2
      return 1 ;;
  esac
}

# Opt-in KATAGLYPHIS_LINKER=lld|mold; after export_toolchain_env, so the probe and the Rust host link use clang (docs/source/linux-lanes.md).
setup_linker() {
  antfrastructure_source linux/scripts/lib/linker-select.sh || return 1
  linker_select_env
}
