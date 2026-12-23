#!/usr/bin/env bash
# This repo's script suites, as the native lane runs them before its build (--lane) and the hub's push hook before a push.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/../.."
exec bash third_party/ANTfrastructure/linux/scripts/tests/run-tests.sh --root "$PWD" "$@"
