#!/usr/bin/env bash
# The hub's driver takes the repository root first; a stub driver prints what the wrapper hands it, so nothing is looked up.
set -uo pipefail
# shellcheck source=scripts/linux/tests/harness-bootstrap.sh
source "$(dirname "${BASH_SOURCE[0]}")/harness-bootstrap.sh"
wrapper="${RENOVATE_LOCAL_SCRIPT:-${KATAGLYPHIS_REPO_ROOT}/scripts/linux/renovate-local.sh}"
t_workdir

checkout="${work}/checkout"
driver="${checkout}/third_party/ANTfrastructure/linux/scripts/renovate-local.sh"
mkdir -p "${checkout}/scripts/linux/lib" "${driver%/*}"
cp "${wrapper}" "${checkout}/scripts/linux/renovate-local.sh"
cp "${KATAGLYPHIS_REPO_ROOT}"/scripts/linux/lib/{antfrastructure,renovate-git-mode}.sh "${checkout}/scripts/linux/lib/"
cat > "${driver}" <<'STUB'
printf '<%s>' "$@"
exit "${DRIVER_EXIT:-0}"
STUB

# renovate <argument>...: the wrapper from a subdirectory, without this suite's own root and hub in the environment.
renovate() {
  (cd "${checkout}/scripts" && env -u KATAGLYPHIS_REPO_ROOT -u ANTFRASTRUCTURE_DIR bash linux/renovate-local.sh "$@" 2>&1)
}

t_case 'the plain call reports on the checkout, from any directory'
t_assert_eq "<${checkout}>" "$(renovate)"

t_case 'the plan and the apply name the checkout before their options'
t_assert_eq "<${checkout}><--apply><--dry-run>" "$(renovate --apply --dry-run)"
t_assert_eq "<${checkout}><--apply><--managers><cargo,pub>" "$(renovate --apply --managers cargo,pub)"

t_case 'an absolute path names another repository, before or after the options'
t_assert_eq "</elsewhere><--apply>" "$(renovate /elsewhere --apply)"
t_assert_eq "</elsewhere><--apply><--dry-run>" "$(renovate --apply --dry-run /elsewhere)"

t_case "help and the exit code are the driver's own"
t_assert_eq "<${checkout}><--help>" "$(renovate --help)"
export DRIVER_EXIT=2
t_assert_rc 2 renovate --apply

t_summary
