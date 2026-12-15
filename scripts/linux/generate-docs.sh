#!/usr/bin/env bash
# The docs site in .docs-markdown/html: README and docs/ as pages, dart doc under api/. See docs/source/project-operations.md#publishing
set -euo pipefail

_generate_docs_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/linux/lib/container-steps.sh
source "${_generate_docs_dir}/lib/container-steps.sh"

cd "${_generate_docs_dir}/../.."
# A stale .dart_tool from another build mode yields the wrong package graph.
flutter clean
DOCS_BUILDER=markdown DOCS_API=dartdoc bash "$(antfrastructure_path linux/scripts/docs-site.sh)" build
