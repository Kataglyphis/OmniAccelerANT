# AGENTS.md

Rules and commands for coding agents and contributors in OmniAccelerANT. The hub owns the family-wide rules,
such as reusing the hub before writing a helper, one-line why-comments, `rg` and Renovate. Read them in
[rules for every family repository](third_party/ANTfrastructure/AGENTS.md#rules-for-every-family-repository).

## 1. What this project is

A Flutter/Dart app (`lib/`) for Windows, Linux, Android and the web, over OxidANT's Rust inference core. A
C++ plugin bridges frames to a Flutter texture through its `knt_push_frame` C ABI. macOS is no target
([camera-native.md](docs/source/camera-native.md#rust-owned-webcam-inference-local-no-webrtc)).

| Path | What lives there |
| --- | --- |
| `lib/` | The Flutter/Dart app; `lib/src/rust/` is committed generated bridge code |
| `packages/kataglyphis_native_inference` | The C++ plugin, a path dependency: the texture bridge; GStreamer only on Android |
| `rust_builder` | The Flutter plugin that builds the Rust core; `rust_builder/cargokit/` is vendored |
| `firmware/` | `esp32-s3` (Rust companion), `esp32-s3-eye` (camera, with `rust_protocol`), `esp32-s3-probe`; each its own crate ([esp32.md](docs/source/esp32.md)) |
| `scripts/linux/`, `scripts/windows/` | Thin wrappers over hub drivers, plus this repo's glue |
| `scripts/licenses/vendor/llguidance/` | `parser` and `toktrie` manifests: the licence inventory's input, never built |
| `third_party/` | The submodules `ANTfrastructure`, `OxidANT` (the Rust core), `ANThology` (the shared Dart package) and `Kataglyphis` (the owner's details) |

Packages and crates: `kataglyphis_native_inference`, `rust_builder`, `omni-esp32s3`, `omni_esp32_eye_proto`,
`omni-esp32s3-probe`, `llguidance`, `toktrie`.

## 2. What ANTfrastructure owns — links only

Start at [`third_party/ANTfrastructure/docs/INDEX.md`](third_party/ANTfrastructure/docs/INDEX.md): it maps
each topic to its owning page. When this file contradicts the hub, the hub wins.

| Topic | Where |
| --- | --- |
| The Windows image, Stevedore, isolation, teardown | [windows-builds.md](third_party/ANTfrastructure/docs/windows-builds.md), [windows-container-build-performance.md](third_party/ANTfrastructure/docs/windows-container-build-performance.md) |
| An error message from a lane: symptom, cause, fix | [failure-modes.md](third_party/ANTfrastructure/docs/failure-modes.md) |
| Linux containers, WSL containers, an empty bind mount | [linux-build-basics.md](third_party/ANTfrastructure/docs/linux-build-basics.md), [linux-containers-on-windows.md](third_party/ANTfrastructure/docs/linux-containers-on-windows.md#an-empty-mount-is-not-a-missing-drive) |
| Lanes, `[ci <lane>]` tokens, releases, docs sites | [branch-and-release-strategy.md](third_party/ANTfrastructure/docs/branch-and-release-strategy.md), [docs-sites.md](third_party/ANTfrastructure/docs/docs-sites.md) |
| Background jobs | [hub § B11](third_party/ANTfrastructure/docs/linux-host-setup.md#b11-background-jobs-and-test-processes) |
| Dependency upgrades | [dependency-updates.md](third_party/ANTfrastructure/docs/dependency-updates.md) |

## 3. Critical invariant: submodule pins

- Build only against the recorded gitlinks under `third_party/`; `git submodule update --checkout --recursive`
  restores them. A wanted drift moves the gitlink and fixes the fallout in the same change.
- For the newest code, run the hub's `git-sync-branches.sh`, then commit the gitlinks innermost repo first
  ([adopting § every checkout on its branch](third_party/ANTfrastructure/docs/adopting-in-a-new-project.md#putting-every-checkout-on-its-branch)).
- `lint-gates.yml` checks each checkout against its gitlink and each gitlink against its remote.
- A change adds a file to `changelog.d/` and leaves `CHANGELOG.md` alone ([how](third_party/ANTfrastructure/docs/changelog-entries.md)).
- Keep submodule URLs `https://`, never `git@`.
- OxidANT pins its own ANTfrastructure; a hub bump here does not move it.
- Composite actions resolve at `@develop`: push a hub change before the consumer change that needs it.
- Re-copy the hub's template files (`Resolve-BuildModule.ps1`, `antfrastructure.sh`, `renovate-git-mode.sh`,
  both agentic-loop runners); never edit them. `sync-shared-config.sh --check` guards them.

## 4. Pitfalls specific to this project

App and Rust core:

- Never pass `--features`, add a feature variable or bring back a Rust-less path.
- Take COCO class names only from OxidANT's `detectorLabels()`; ANThology's `className` translates them.
- Put a text that OrchestrANT shows too into ANThology's catalogue and read it with `l10n.shared`.
- Give every new text its English, German and French version in the same commit.
- Never call `listCameras()` on the Live page's start: it delays the first frame.
- Never recreate ANThology's router for a language, theme or breakpoint change.
- Never duplicate the texture ABI's declarations; `third_party/OxidANT/abi/texture.json` generates them.
- Pass a Rust `i64` as `PlatformInt64Util.from(...)`; only web catches a bare `int`.
- Regenerate `lib/src/rust/` with `bash scripts/linux/generate-frb-bindings.sh` in the commit of an
  OxidANT pin that changes `src/api`; never with a floating codegen
  ([upgrade-guide.md](docs/source/upgrade-guide.md#flutter_rust_bridge-version-mismatch)).
- A Rust crate rename changes `kDefaultExternalLibraryLoaderConfig` in `frb_generated.dart`, `[lib] name`
  and `RustDllName`/`RustPluginSubDir` in `Get-WindowsBuildConfig.ps1` together.
- Fetch models through OxidANT's `models.lock`; never track one or name it in a script
  ([camera-streaming.md](docs/source/camera-streaming.md#the-detection-model)).
- Keep `appVersion` local; ANThology shares logic. `App` saves the selected switch. About retries errors on revisits.
  `pubspec.yaml`'s `version:` and `msix_config.msix_version` move together; MSIX field four stays 0.
  `test/pinned_artefacts_test.dart` pins `omniIndexedDbName` and `omniSqliteDatabasePath`.
- Take routes only from `lib/app_pages.dart`.
- Add a new kind of board to [observant.md](docs/source/observant.md#where-it-runs); OxidANT's
  `observant` crate is the only WebRTC producer.

Packages and licences ([licences.md](docs/source/licences.md#what-each-package-must-carry)):

- Regenerate `assets/licenses/` with `scripts/licenses/generate-third-party-licenses.py --write` after a
  lockfile, gitlink or native-table change; a new shipped native file needs a row there.
- Check each finished package for the complete project licence and the ORT wheel's texts, matched by hash.
- Ship only the image's chain ORT; never copy one in by hand. A G6 census that calls `liboxidant.so` or
  `oxidant.dll` `UNPROVEN` or `STALE` means an old hub pin: move the pin, never OxidANT
  ([camera-native.md](docs/source/camera-native.md#relocatable-linux-bundles)).
- Ship AMD's `libmigraphx-ep.so` unpatched; never add `libonnxruntime_providers_migraphx.so`, a GPU prefix
  or a `patchelf` of it ([camera-native.md](docs/source/camera-native.md#linux-gpu-build-selection)).
- `rust_builder/linux/oxidant-ort-devices.cmake` is the one reader of OxidANT's `ort-devices`.
- Name GPU candidate artifacts by run attempt; never overwrite one
  ([licences.md](docs/source/licences.md#what-each-package-must-carry)).
- Derive launcher icons only from `images/logo.svg`.
- Trust the hub's verdict on ObservANT's flatpak, never `flatpak-builder`'s exit code. Its `--device=all`
  comes through `KATAGLYPHIS_FLATPAK_FINISH_ARGS`.
- Never set `GST_REGISTRY_FORK=no` for an ObservANT bundle with webrtcsink
  ([observant-packaging.md](docs/source/observant-packaging.md#rules)).

Scripts and tests:

- Pin downloaded tools with their checksums in `scripts/linux/tool-pins.env`; never a `releases/latest` URL.
- Put script help in a `usage()` heredoc, never in the header comment.
- Share `scripts/linux/lib/entry-options.sh` and `bundle-options.sh` across Linux entry scripts.
- Run one lane at a time: every local lane bind-mounts the same checkout. Never edit a lane script while
  its container runs.
- Never `dart format .`; format `git ls-files -- '*.dart' ':!:rust_builder/**'`. After an `environment: sdk:`
  floor move, regenerate `lib/src/rust/` and `lib/l10n/` in the image.
- Take Flutter from the image and `--app-name` from `pubspec.yaml`; never pin or hard-code either.
- Never widen the Dart, CMake or plugin C++ format gates onto generated or vendored trees
  ([project-operations.md](docs/source/project-operations.md#gate-strictness-and-the-git-hooks)).
- The agentic loop (`scripts/agentic-loop/Invoke-AgenticLoop.ps1`) commits with `git add -A`: check that it
  is not running before you work in the same tree. Edit its overlays, never `.opencode/agents/`.

Image, toolchains and Windows ([platforms.md](docs/source/platforms.md#build-pitfalls-in-detail)):

- Fix an image gap in the image. Never bring back a workaround, `--gcc-toolchain` or a
  `GSTREAMER_ROOT_ANDROID` probe.
- Take Android SDK versions from the hub's `image-sdk.gradle`; the APK is arm64-v8a only.
- Build `liboxidant` with OxidANT's rustup toolchain, never a floating `stable`; keep Cargokit's local
  patches when you bump it.
- Keep the Rust manifest path counted from the resolved plugin dir on Linux and the unresolved one on Windows.
- Use the image's dated nightly in the web lane, never `nightly`; never `cargo install --force` the codegen.
- Never set `/MT`. ASAN works only against Microsoft's runtime
  ([windows-builds.md](docs/source/windows-builds.md#troubleshooting-containerized-windows-builds)).
- Build Windows in the `:winamd64` container, never on the host. Trust `failedSteps` in
  `logs/build-summary-*.json`, not the log tail. Each preset installs into its own `runner\<preset>\`.
- Junction `.dart_tool` and `build` to container-local dirs: Dart file ops fail on bind mounts.
- `WindowsAppRunner.Common` and `Invoke-CmakeConfigureAndBuild` are not reused on purpose
  ([windows-builds.md](docs/source/windows-builds.md#windows-pieces-deliberately-not-reused)).

Boards ([camera-webrtc.md](docs/source/camera-webrtc.md#cat-detection-stream-rust-native), [esp32.md](docs/source/esp32.md)):

- Give `serve.sh --producer-host` an IP, never an mDNS name; a VC4/unicam Pi needs the host's libcamera.
- Keep the ESP32 bridge a desktop-only dependency. A protocol change touches `crates/esp32-protocol`,
  `crates/esp32`, `third_party/OxidANT/src/api/esp32.rs` and `firmware/esp32-s3` together.
- Move ESP-WHO, the BSP and `cat_detect` only together.

## 5. Build, run, test

Run every check locally first, in the family image
([run it locally first](third_party/ANTfrastructure/docs/consumer-image-contract.md#run-it-locally-first)).

| Task | Command | Runs in |
| --- | --- | --- |
| Native Linux lane | `pwsh scripts/windows/Invoke-LinuxLane.ps1` (`-Arch arm64` needs QEMU) | CI image |
| Any command with both sccache levels, on Linux ([standard](third_party/ANTfrastructure/docs/sccache-standard.md); a host run is refused) | `bash scripts/linux/run-in-container.sh <command>` | CI image |
| Android or web lane | `pwsh scripts/windows/Invoke-LinuxLane.ps1 -Lane android` (or `-Lane web`) | CI image |
| Dart gate alone | `pwsh scripts/windows/Invoke-DartChecks.ps1` | CI image |
| Windows build | `scripts/windows/Build-Windows.ps1`, in `:winamd64` ([windows-builds.md](docs/source/windows-builds.md#build-in-the-container)) | Windows image |
| Run a Windows build | `.\scripts\windows\Start-Windows.ps1 -Configuration x64-ClangCL-Windows-Release` | Windows host |
| Lint gates | `bash scripts/linux/run-lint-gates.sh` | host |
| API docs and guides | `bash scripts/linux/generate-docs.sh` | CI image |
| Renovate report | `.\scripts\windows\Invoke-Renovate.ps1` ([upgrade-guide.md](docs/source/upgrade-guide.md#dependency-upgrades)) | CI image |

- Hooks, once per clone:
  `git config core.hooksPath "$(git rev-parse --show-toplevel)/scripts/git-hooks"`. Stage by name,
  never `git add -A`.
- CodeQL runs only on request: `-Lane android -RunCodeQL` or `Build-Windows.ps1 -CodeQL`
  ([project-operations.md](docs/source/project-operations.md#codeql-only-on-request)).
- Tests per lane: [ci-lanes.md](docs/source/ci-lanes.md#what-each-lane-tests).
- Programs: `omni_accelerant` (the app), `omni-esp32s3` and `omni-esp32s3-probe` (firmware).
- Workflows, described in [ci-lanes.md](docs/source/ci-lanes.md#workflows): `linux-x64.yml`,
  `linux-arm64.yml`, `reusable-linux.yml`, `windows-x64.yml`, `windows-arm64.yml`, `android.yml`, `web.yml`,
  `on-request.yml`, `release.yml`, `linux-gpu-candidates.yml`, `windows-gpu-candidates.yml`,
  `gpu-receipt.yml`, `docs.yml`, `security-audit.yml`, `powershell-quality.yml`,
  `code-quality-report.yml`, `ort-license-mutations.yml`, `python-refactor.yml`,
  `licences-follow-renovate.yml`, `retry-disk-refusal.yml`, `firmware.yml`,
  `android-kotlin.yml`. Plus `winget.yml`, `nightly.yml`, `codeql.yml`. Also `lint-gates.yml`.

## 6. Docs owned by this repo

The guides are Markdown in `docs/source/`. The README is the site's start page, and its documentation table
maps them ([structure](third_party/ANTfrastructure/docs/docs-site-structure.md)).

- A new page gets a row in that table: the row is its card and its place in the sidebar.
- `dart doc` shows the README too: link with absolute GitHub URLs.
- `docs/source/support-matrix.md` renders `docs/parity.toml`; regenerate it with the hub's
  `parity_manifest.py --write`. Every cell is a test, an owner-approved n/a or an open backlog row.
- `run-lint-gates.sh --agents-drift` holds this file to the tree: § 1 names every package, § 5 every
  workflow and program, the docs build list every page, `BACKLOG.md` every open `LAI-F` ID.
