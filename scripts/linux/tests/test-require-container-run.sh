#!/usr/bin/env bash
# A lane entry refuses a host run; only the CI image runners' marker 1 passes require_container_run.
set -uo pipefail

# shellcheck source=scripts/linux/tests/harness-bootstrap.sh
source "$(dirname "${BASH_SOURCE[0]}")/harness-bootstrap.sh"
t_workdir

# Inside the checkout, so the refusal names the probe by its repo-relative path.
probe_dir="$(mktemp -d "${KATAGLYPHIS_REPO_ROOT}/scripts/linux/ci/.guard-probe.XXXXXX")" || exit 1
trap 'rm -rf "${work}" "${probe_dir}"' EXIT
probe="${probe_dir}/probe.sh"
printf '#!/usr/bin/env bash\nset -euo pipefail\nsource %q\nrequire_container_run\necho "guard passed"\n' \
  "${KATAGLYPHIS_REPO_ROOT}/scripts/linux/lib/cli-common.sh" > "${probe}"

# run_probe [VAR=VALUE...]: the probe's exit code; its output goes to ${work}/out.
run_probe() { env -u KATAGLYPHIS_IN_CONTAINER "$@" bash "${probe}" > "${work}/out" 2>&1; }

t_case "a host run without the marker stops with exit 2 and names the runner and the script"
t_assert_rc 2 run_probe
t_assert_grep "${work}/out" "scripts/linux/run-in-container\.sh bash scripts/linux/ci/${probe_dir##*/}/probe\.sh"
t_assert_no_grep "${work}/out" 'guard passed'

t_case "a marker other than 1 does not pass the guard"
t_assert_rc 2 run_probe KATAGLYPHIS_IN_CONTAINER=0

t_case "the marker 1, which the CI image runners set, passes the guard"
t_assert_rc 0 run_probe KATAGLYPHIS_IN_CONTAINER=1
t_assert_grep "${work}/out" '^guard passed$'

t_case "every lane entry calls the guard"
for entry in ci/ci-container-run-android.sh ci/ci-container-run-native-linux.sh ci/ci-container-run-web-linux.sh \
             agentic-build.sh; do
  t_assert_grep "${KATAGLYPHIS_REPO_ROOT}/scripts/linux/${entry}" '^require_container_run$'
done

t_summary
