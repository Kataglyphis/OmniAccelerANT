#!/usr/bin/env bash
# A test that imports a file outside test/ runs in the VM only: Chrome is served nothing else, and only the web lane runs Chrome.
set -uo pipefail

# shellcheck source=scripts/linux/tests/harness-bootstrap.sh
source "$(dirname "${BASH_SOURCE[0]}")/harness-bootstrap.sh"
t_workdir

# outside_imports <repo>: each test that imports past test/ without @TestOn('vm').
outside_imports() {
  local file rel up
  while IFS= read -r file; do
    rel="${file#"$1"/test/}"
    up='\.\./'
    while [[ "${rel}" == */* ]]; do rel="${rel#*/}"; up+='\.\./'; done
    if grep -qE "^import '${up}" "${file}" && ! grep -qx "@TestOn('vm')" "${file}"; then printf '%s\n' "${file#"$1"/}"; fi
  done < <(find "$1/test" -name '*_test.dart' | LC_ALL=C sort)
}

t_case "no test of this repo fails to load in Chrome"
t_assert_eq "" "$(outside_imports "${KATAGLYPHIS_REPO_ROOT}")"

t_case "a stray import is found at any depth; a VM test and an import within test/ are not"
mkdir -p "${work}/test/sub"
printf "import '../tool/x.dart';\n" > "${work}/test/a_test.dart"
printf "@TestOn('vm')\nlibrary;\nimport '../tool/x.dart';\n" > "${work}/test/b_test.dart"
printf "import '../helper.dart';\n" > "${work}/test/sub/c_test.dart"
printf "import '../../tool/x.dart';\n" > "${work}/test/sub/d_test.dart"
t_assert_eq "test/a_test.dart
test/sub/d_test.dart" "$(outside_imports "${work}")"

t_summary
