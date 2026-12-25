#!/usr/bin/env bash
# cargokit's CMake hands CARGOKIT_EXTRA_ENV to the build tool: a re-sync from upstream drops this local patch.
set -uo pipefail

# shellcheck source=scripts/linux/tests/harness-bootstrap.sh
source "$(dirname "${BASH_SOURCE[0]}")/harness-bootstrap.sh"
t_workdir
mkdir -p "$work/cargokit/cmake" "$work/project"
cp "${KATAGLYPHIS_REPO_ROOT}/rust_builder/cargokit/cmake/"* "$work/cargokit/cmake/"
# The tool's stand-ins, one per host: they write down what reached them and leave the library that CMake waits for.
cat > "$work/cargokit/run_build_tool.sh" <<'EOF'
#!/usr/bin/env bash
printf '%s|%s' "${PACKAGE_DEVICE-unset}" "${EMPTY-unset}" > "$CARGOKIT_OUTPUT_DIR/seen.txt"
touch "$CARGOKIT_OUTPUT_DIR/core"
EOF
chmod +x "$work/cargokit/run_build_tool.sh"
cat > "$work/cargokit/run_build_tool.cmd" <<'EOF'
@if not defined PACKAGE_DEVICE set PACKAGE_DEVICE=unset
@<nul set /p "=%PACKAGE_DEVICE%|%EMPTY%" > "%CARGOKIT_OUTPUT_DIR%\seen.txt"
@type nul > "%CARGOKIT_OUTPUT_DIR%\core"
EOF
cat > "$work/project/CMakeLists.txt" <<'EOF'
cmake_minimum_required(VERSION 3.14)
project(probe LANGUAGES NONE)
if(PAIRS)
  set(CARGOKIT_EXTRA_ENV "PACKAGE_DEVICE=cuda" "EMPTY=")
endif()
include("${CMAKE_CURRENT_SOURCE_DIR}/../cargokit/cmake/cargokit.cmake")
apply_cargokit(probe . core "")
EOF

# seen <build> <ON|OFF>: what the build tool saw, with or without pairs from the caller.
seen() {
  { cmake -S "$work/project" -B "$work/$1" -G Ninja "-DPAIRS=$2" && cmake --build "$work/$1"; } > "$work/$1.log" 2>&1 ||
    cat "$work/$1.log" >&2
  cat "$work/$1/seen.txt"
}

t_case "the build tool gets each pair of the caller, an empty one too"
t_assert_eq 'cuda|' "$(seen pairs ON)"

t_case "a caller without pairs gets the plain call"
t_assert_contains "$(seen plain OFF)" 'unset|'

t_summary
