#!/usr/bin/env bash
# The web app with its Rust wasm core, for the web lane and the docs site's /app/; needs container-steps.sh, run from the repo root.
# shellcheck source=scripts/linux/observant/lib/locked-model.sh
source "$(dirname "${BASH_SOURCE[0]}")/../observant/lib/locked-model.sh"

# omni_vision_core_web <dir>: OxidANT's vision_core as wasm with its JS glue, contract-checked against native by OxidANT's script.
omni_vision_core_web() {
  local pkg
  echo "=== The browser's vision module: OxidANT's vision_core_web into $1 ==="
  pkg="$(mktemp -d)"
  # OxidANT's script finds its own root and hub only without this repo's.
  env -u KATAGLYPHIS_REPO_ROOT -u ANTFRASTRUCTURE_DIR bash third_party/OxidANT/scripts/linux/vision-core-web.sh "$pkg" || return 1
  rm -rf "$1" && mkdir -p "$1" || return 1
  cp "$pkg/kataglyphis_vision_core_web.js" "$pkg/kataglyphis_vision_core_web_bg.wasm" "$1/" || return 1
  rm -rf "$pkg"
}

# omni_esp32_proto_web <dir>: OxidANT's ESP32 protocol as wasm for Web Serial (TP-W8.5), replayed against native by OxidANT's script.
omni_esp32_proto_web() {
  local pkg
  echo "=== The browser's ESP32 protocol: OxidANT's esp32-protocol-web into $1 ==="
  pkg="$(mktemp -d)"
  # OxidANT's script finds its own root and hub only without this repo's.
  env -u KATAGLYPHIS_REPO_ROOT -u ANTFRASTRUCTURE_DIR bash third_party/OxidANT/scripts/linux/esp32-protocol-web.sh "$pkg" || return 1
  mkdir -p "$1" || return 1
  cp "$pkg/kataglyphis_esp32_proto_web.js" "$pkg/kataglyphis_esp32_proto_web_bg.wasm" "$1/" || return 1
  rm -rf "$pkg"
}

# omni_text_web <dir>: OxidANT's chat turn, llguidance and agent loop as wasm with its JS glue and driver, checked by OxidANT's script.
omni_text_web() {
  local pkg
  echo "=== The browser's chat and agent loop: OxidANT's text_web into $1 ==="
  pkg="$(mktemp -d)"
  # OxidANT's script finds its own root and hub only without this repo's.
  env -u KATAGLYPHIS_REPO_ROOT -u ANTFRASTRUCTURE_DIR bash third_party/OxidANT/scripts/linux/text-web.sh "$pkg" || return 1
  rm -rf "$1" && mkdir -p "$1" || return 1
  cp "$pkg/kataglyphis_text_web.js" "$pkg/kataglyphis_text_web_bg.wasm" third_party/OxidANT/crates/text_web/js/text-web-agent.mjs "$1/" || return 1
  rm -rf "$pkg"
}

# omni_web_toolchain: the image's dated nightly with rust-src and wasm32, and the pinned codegen; sets OMNI_WEB_NIGHTLY.
omni_web_toolchain() {
  echo "=== Enable flutter web + Rust WASM toolchain ==="
  # The image's dated nightly, the one its hub pin names; the floating channel would download every run.
  OMNI_WEB_NIGHTLY="$(sed -n 's/^RUST_NIGHTLY_TOOLCHAIN=//p' third_party/ANTfrastructure/linux/scripts/01-core/versions.env)"
  [[ -n "$OMNI_WEB_NIGHTLY" ]] || {
    echo "Error: no RUST_NIGHTLY_TOOLCHAIN in third_party/ANTfrastructure/linux/scripts/01-core/versions.env" >&2
    return 1
  }
  # Guarded anyway: the image installs the components best-effort, and a bare host has none of it.
  if ! rustup component list --toolchain "$OMNI_WEB_NIGHTLY" 2>/dev/null | grep -q '^rust-src.*(installed)' ||
    ! rustup target list --toolchain "$OMNI_WEB_NIGHTLY" 2>/dev/null | grep -q '^wasm32-unknown-unknown (installed)'; then
    rustup toolchain install "$OMNI_WEB_NIGHTLY" --component rust-src --target wasm32-unknown-unknown || return 1
  fi
  # Defaulted: a bare host has no CARGO_HOME, and set -u would abort there.
  export PATH="${CARGO_HOME:-$HOME/.cargo}/bin:$PATH"
  # The image ships the codegen at FLUTTER_RUST_BRIDGE_VERSION; a bare host installs that pin, without --force.
  command -v flutter_rust_bridge_codegen >/dev/null 2>&1 ||
    cargo install --locked --version "${FLUTTER_RUST_BRIDGE_VERSION:?not set: the image exports it; on a bare host use the version pinned in third_party/OxidANT/Cargo.toml}" flutter_rust_bridge_codegen ||
    return 1
}

# omni_start_score: OxidANT's default detection score, for the app in a browser that runs without the Rust core.
omni_start_score() {
  local config=third_party/OxidANT/crates/core/src/config.rs score
  score="$(sed -n 's/^pub const DEFAULT_SCORE_THRESHOLD: f32 = \([0-9.]*\);$/\1/p' "${config}")"
  [[ -n "${score}" ]] || {
    echo "Error: no DEFAULT_SCORE_THRESHOLD in ${config}" >&2
    return 1
  }
  printf '%s\n' "${score}"
}

# omni_web_app_build [flutter build web args...]: the wasm core into web/pkg, the app into build/web, then its fallback fonts.
omni_web_app_build() {
  local artefact start_score
  start_score="$(omni_start_score)" || return 1
  omni_web_toolchain || return 1
  flutter config --enable-web || return 1
  omni_vision_core_web web/vision || return 1
  omni_text_web web/text || return 1
  omni_esp32_proto_web web/esp32 || return 1

  echo "=== Build Web App ==="
  flutter_rust_bridge_codegen build-web \
    --release \
    --rust-root third_party/OxidANT \
    --wasm-pack-rustup-toolchain "$OMNI_WEB_NIGHTLY" || return 1
  # Local CanvasKit, or an offline LAN host renders blank. See docs/source/web-build.md § The web lane's CanvasKit source
  flutter_build_web --wasm --no-web-resources-cdn --dart-define="OMNI_START_SCORE=${start_score}" "$@" || return 1
  python3 "$(antfrastructure_path linux/scripts/05-frameworks/flutter/fetch-fallback-fonts.py)" \
    --dest build/web/fallback-fonts || return 1

  # Missing wasm artefacts do not fail the build; the page hangs at boot, so assert them here.
  for artefact in pkg/oxidant.js pkg/oxidant_bg.wasm main.dart.wasm sqlite3.wasm vision/kataglyphis_vision_core_web_bg.wasm text/kataglyphis_text_web_bg.wasm text/text-web-agent.mjs esp32/kataglyphis_esp32_proto_web_bg.wasm esp32/esp32-serial.mjs; do
    if [[ ! -s "build/web/${artefact}" ]]; then
      echo "Error: build/web/${artefact} is missing or empty after a successful build." >&2
      echo "       The page would load and then hang. Check the" >&2
      echo "       'flutter_rust_bridge_codegen build-web' and sqlite3.wasm steps above." >&2
      return 1
    fi
  done
  bash scripts/linux/check-no-profiling.sh build/web/main.dart.js build/web/main.dart.wasm || return 1
  # Last, so it reads every file the build wrote; the licences page shows it, and a file without an entry fails here.
  python3 -I scripts/licenses/web-license-inventory.py --write --app build/web || return 1
  # After the inventory, whose files the worker lists too.
  python3 -I scripts/linux/web-offline-files.py --app build/web || return 1
}

# omni_web_app_mirror <app> <models.lock> <text-models.lock>: /app/'s models (SmolLM2 first) and ORT Web, for the docs site.
omni_web_app_mirror() {
  local app="${1:?app dir required}" models_lock="${2:?models.lock required}" text_lock="${3:?text-models.lock required}"
  python3 -I "$(antfrastructure_path linux/scripts/lib/mirror-app-models.py)" --out "${app}" \
    --model "${models_lock}" "$(locked_model_name "${models_lock}")" \
    --genai "${text_lock}" smollm2_135m_instruct-web.tar.xz smollm2_135m_instruct_web \
    --genai "${text_lock}" qwen3_0_6b-cpu.tar.xz qwen3_0_6b || return 1
  python3 -I "$(antfrastructure_path linux/scripts/lib/stage-ort-web.py)" --out "${app}"
}

# omni_observant_page <web build> <out>: the page an ObservANT serves; needs the tree that built it.
omni_observant_page() {
  local web="${1:?web build required}" out="${2:?output dir required}"
  # Only a loader config naming enableWimp or preferWebParagraph fetches those renderers, and no browser fetches *.symbols.
  if grep -qE 'enableWimp|preferWebParagraph' < <(sed -n '/_flutter\.loader\.load(/,$p' "${web}/flutter_bootstrap.js"); then
    printf 'flutter_bootstrap.js asks for the wimp or webparagraph renderer, which this package leaves out\n' >&2
    return 1
  fi
  rm -rf "${out}" && cp -R "${web}" "${out}" || return 1
  rm -rf "${out}/canvaskit/webparagraph" "${out}/canvaskit"/wimp.* || return 1
  find "${out}" -name '*.symbols' -delete || return 1
  # A board's page registers no offline worker (javascript/offline.js).
  rm -f "${out}/offline_worker.js" || return 1
  # The meta tag keeps the photo page and the assistant off the board's page, so no browser model or ORT Web travels with it.
  sed -i 's|<meta charset="UTF-8">|<meta charset="UTF-8">\n    <meta name="omni-host" content="observant">|' "${out}/index.html" || return 1
  omni_is_observant_page "${out}" || {
    printf 'index.html has no <meta charset="UTF-8"> to stamp the board marker after\n' >&2
    return 1
  }
  python3 -I scripts/licenses/web-license-inventory.py --write --app "${out}" || return 1
}

omni_is_observant_page() { grep -q '<meta name="omni-host" content="observant">' "$1/index.html"; }
