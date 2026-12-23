#!/usr/bin/env bash
# Every lane entry refuses a host run; the hub tests the guard itself.
set -uo pipefail

# shellcheck source=scripts/linux/tests/harness-bootstrap.sh
source "$(dirname "${BASH_SOURCE[0]}")/harness-bootstrap.sh"

t_case "every lane entry refuses a host run"
t_assert_container_only "${KATAGLYPHIS_REPO_ROOT}"/scripts/linux/{ci/ci-container-run-{android,native-linux,web-linux},agentic-build}.sh

t_summary
