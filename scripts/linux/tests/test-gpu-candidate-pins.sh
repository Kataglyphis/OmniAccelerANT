#!/usr/bin/env bash
# Copyright (c) 2026 Kataglyphis
# SPDX-License-Identifier: MIT
# The pinned submodules pass the GPU packages' preflight, which otherwise runs only in the weekly GPU lanes.
set -uo pipefail
# shellcheck source=scripts/linux/tests/harness-bootstrap.sh
source "$(dirname "${BASH_SOURCE[0]}")/harness-bootstrap.sh"
preflight="$KATAGLYPHIS_REPO_ROOT/scripts/linux/preflight-gpu-candidate.py"

t_case "the pinned OxidANT and hub have what a GPU package needs"
t_needs "the OxidANT submodule" test -f "$KATAGLYPHIS_REPO_ROOT/third_party/OxidANT/Cargo.toml"
t_assert_contains "$(python3 "$preflight" 2>&1)" "ghcr.io/"
t_assert_ok python3 "$preflight" --profile-contract

t_summary
