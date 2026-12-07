#!/usr/bin/env bash
set -euo pipefail

# Builds the dart doc site with the hub's dartdoc_build_main; only the configuration below is this repo's.

_generate_docs_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/linux/lib/container-steps.sh
source "${_generate_docs_dir}/lib/container-steps.sh"

# No PATH set-up: the image's ENV PATH already carries /opt/flutter/bin.

# /workspace is the container's bind mount; on a host the tree is the current directory.
if [[ -d "/workspace" ]]; then
	DARTDOC_BUILD_PROJECT_ROOT="/workspace"
else
	DARTDOC_BUILD_PROJECT_ROOT="$(pwd)"
fi
export DARTDOC_BUILD_PROJECT_ROOT

# flutter clean first: a stale .dart_tool from another build mode yields the wrong package graph.
# shellcheck disable=SC2034  # read by dartdoc-build.sh, sourced into this shell
DARTDOC_BUILD_CLEAN_CMD=(flutter clean)

# The family's generated brand sheet, as jotrockenmitlocken and ANThology take it: no copy here to drift.
DARTDOC_BUILD_THEME_CSS="$(antfrastructure_path third_party/DocumANTation/style/dartdoc.css)"
DARTDOC_BUILD_IMAGES_DIR="${DARTDOC_BUILD_PROJECT_ROOT}/images"

DARTDOC_BUILD_TITLE_SUFFIX="Kataglyphis Docs"
DARTDOC_BUILD_FOOTER_TITLE="Kataglyphis Docs"

# `<source markdown>|<slug>|<nav title>`; a slug is a published file name (guide-<slug>.html), so renaming moves a URL.
# shellcheck disable=SC2034  # read by dartdoc_build_stage_guides / _render_guides
DARTDOC_BUILD_GUIDES=(
	"${DARTDOC_BUILD_PROJECT_ROOT}/docs/INTRODUCTION.md|introduction|Introduction"
	"${DARTDOC_BUILD_PROJECT_ROOT}/docs/source/README.md|docs-readme|Docs README"
	"${DARTDOC_BUILD_PROJECT_ROOT}/docs/source/overview.md|overview|Overview"
	"${DARTDOC_BUILD_PROJECT_ROOT}/docs/source/support-matrix.md|support-matrix|Support Matrix"
	"${DARTDOC_BUILD_PROJECT_ROOT}/docs/source/getting-started.md|getting-started|Getting Started"
	"${DARTDOC_BUILD_PROJECT_ROOT}/docs/source/install.md|install|Install and Run"
	"${DARTDOC_BUILD_PROJECT_ROOT}/docs/source/platforms.md|platforms|Platforms"
	"${DARTDOC_BUILD_PROJECT_ROOT}/docs/source/camera-streaming.md|camera-streaming|Camera Streaming"
	"${DARTDOC_BUILD_PROJECT_ROOT}/docs/source/observant.md|observant|The ObservANT Package"
	"${DARTDOC_BUILD_PROJECT_ROOT}/docs/source/observant-windows.md|observant-windows|The Windows ObservANT"
	"${DARTDOC_BUILD_PROJECT_ROOT}/docs/source/camera-webrtc.md|camera-webrtc|WebRTC Pipelines"
	"${DARTDOC_BUILD_PROJECT_ROOT}/docs/source/camera-native.md|camera-native|Rust Webcam Inference"
	"${DARTDOC_BUILD_PROJECT_ROOT}/docs/source/camera-performance.md|camera-performance|Measuring Performance"
	"${DARTDOC_BUILD_PROJECT_ROOT}/docs/source/ai-playground.md|ai-playground|AI Playground"
	"${DARTDOC_BUILD_PROJECT_ROOT}/docs/source/browser-port.md|browser-port|Browser Port"
	"${DARTDOC_BUILD_PROJECT_ROOT}/docs/source/esp32.md|esp32|ESP32-S3 Companion & Camera"
	"${DARTDOC_BUILD_PROJECT_ROOT}/docs/source/testing.md|testing|Testing"
	"${DARTDOC_BUILD_PROJECT_ROOT}/docs/source/ci-lanes.md|ci-lanes|What CI Runs"
	"${DARTDOC_BUILD_PROJECT_ROOT}/docs/source/readmes.md|readmes|Readmes"
	"${DARTDOC_BUILD_PROJECT_ROOT}/docs/source/project-operations.md|project-operations|Project Operations"
	"${DARTDOC_BUILD_PROJECT_ROOT}/docs/source/upgrade-guide.md|upgrade-guide|Upgrade Guide"
	"${DARTDOC_BUILD_PROJECT_ROOT}/docs/source/third-party-components.md|third-party-components|Third-party Components"
)

# `<label>|<url>`.
# shellcheck disable=SC2034  # read by dartdoc_build_render_guides
DARTDOC_BUILD_FOOTER_LINKS=(
	"Repository|https://github.com/Kataglyphis/OmniAccelerANT"
	"README|https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/README.md"
	"Guides|https://github.com/Kataglyphis/OmniAccelerANT/tree/develop/docs/source"
)

export DARTDOC_BUILD_THEME_CSS DARTDOC_BUILD_IMAGES_DIR \
	DARTDOC_BUILD_TITLE_SUFFIX DARTDOC_BUILD_FOOTER_TITLE

antfrastructure_source linux/scripts/lib/dartdoc-build.sh

dartdoc_build_main
