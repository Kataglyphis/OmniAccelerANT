#!/usr/bin/env bash
# No test imports a file outside test/, which Chrome is not served, or a library with dart:ffi, which it cannot compile: one such import, @TestOn('vm') or not, stops every test.
set -uo pipefail

# shellcheck source=scripts/linux/tests/harness-bootstrap.sh
source "$(dirname "${BASH_SOURCE[0]}")/harness-bootstrap.sh"
t_workdir

# outside_imports <repo>: each file below test/ that imports past it.
outside_imports() {
  local file rel up
  while IFS= read -r file; do
    rel="${file#"$1"/test/}"
    up='\.\./'
    while [[ "${rel}" == */* ]]; do rel="${rel#*/}"; up+='\.\./'; done
    if grep -qE "^import '${up}" "${file}"; then printf '%s\n' "${file#"$1"/}"; fi
  done < <(find "$1/test" -name '*.dart' | LC_ALL=C sort)
}

# ffi_imports <repo>: each file below test/ that imports dart:ffi, or a library of the app that does.
ffi_imports() {
  local lib names="dart:ffi"
  while IFS= read -r lib; do names+="|package:[a-z_]+/${lib#"$1"/lib/}"; done < <(grep -rlE "^import 'dart:ffi'" "$1/lib")
  grep -rlE "^import '(${names//./\\.})'" "$1/test" | sed "s|^$1/||" | LC_ALL=C sort
}

t_case "no test of this repo fails to load in Chrome"
t_assert_eq "" "$(outside_imports "${KATAGLYPHIS_REPO_ROOT}")$(ffi_imports "${KATAGLYPHIS_REPO_ROOT}")"

t_case "a stray import is found at any depth, in a VM test too; an import within test/ is not"
mkdir -p "${work}/test/sub"
printf "import '../tool/x.dart';\n" > "${work}/test/a_test.dart"
printf "@TestOn('vm')\nlibrary;\nimport '../tool/x.dart';\n" > "${work}/test/b_test.dart"
printf "import '../helper.dart';\n" > "${work}/test/sub/c_test.dart"
printf "import '../../tool/x.dart';\n" > "${work}/test/sub/d_test.dart"
t_assert_eq "test/a_test.dart
test/b_test.dart
test/sub/d_test.dart" "$(outside_imports "${work}")"

t_case "a library with dart:ffi is found behind a test, a conditional import and dart:io are not"
mkdir -p "${work}/lib/src"
printf "import 'dart:ffi' show Abi;\n" > "${work}/lib/src/abi_io.dart"
printf "import 'dart:io';\n" > "${work}/lib/src/file_io.dart"
printf "@TestOn('vm')\nlibrary;\nimport 'package:app/src/abi_io.dart';\n" > "${work}/test/e_test.dart"
printf "import 'dart:ffi';\n" > "${work}/test/f_test.dart"
printf "import 'stub.dart'\n    if (dart.library.io) 'package:app/src/abi_io.dart';\nimport 'package:app/src/file_io.dart';\n" > "${work}/test/g_test.dart"
t_assert_eq "test/e_test.dart
test/f_test.dart" "$(ffi_imports "${work}")"

t_summary
