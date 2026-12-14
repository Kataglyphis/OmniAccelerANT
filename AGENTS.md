# AGENTS.md

Guidance for coding agents (and new contributors) working in OmniAccelerANT.

**Reuse before adding Bash or PowerShell code.** Search this repository and every direct
submodule, including `third_party/ANTfrastructure`, for an existing implementation. Call or
extend its canonical owner, passing project-specific values as arguments. For new behavior
needed by multiple consumers, create or extend one shared owner module and call it here.
Keep unique product logic in this repository.

## 1. What this project is

A Flutter/Dart app (`lib/`) for Windows, Linux, Android and web, over a Rust core that runs the
inference and a C++ plugin that bridges its frames to a Flutter texture (on Android, its GStreamer
camera).

| Path | What lives there |
| --- | --- |
| `lib/` | The Flutter/Dart frontend |
| `third_party/OxidANT` | Rust core, bridged via `flutter_rust_bridge`. `lib/src/rust/` is committed generated code that no lane regenerates (§ 4) |
| `packages/kataglyphis_native_inference` | C++ inference plugin: plain files, not a submodule; a `pubspec.yaml` path dependency. The texture bridge to the Rust core; links no inference library; GStreamer only on Android, from its SDK |
| `rust_builder` | The Flutter plugin that builds the Rust core; `rust_builder/cargokit/` is vendored, not a submodule |
| `scripts/windows/`, `scripts/linux/` | Thin wrappers over ANTfrastructure drivers + this repo's own glue; `scripts/windows/modules/WindowsGpuBuild.Common.psm1` holds the GPU candidate build's shared steps |
| `third_party/ANTfrastructure` | The submodule owning every reusable script, module and doc |
| `firmware/esp32-s3` | Rust firmware for the ESP32-S3 companion — its own crate, `esp` toolchain and `Cargo.lock`, never a workspace member |
| `firmware/esp32-s3-eye` | ESP32-S3-EYE camera firmware: ESP-IDF/ESP-WHO/ESP-DL (C/C++) plus the Rust USB protocol staticlib, `firmware/esp32-s3-eye/rust_protocol` |
| `firmware/esp32-s3-probe` | One-boot hardware probe: PSRAM and the OV2640 SCCB scan (XCLK on GPIO15) |
| `scripts/licenses/vendor/llguidance/parser`, `scripts/licenses/vendor/llguidance/toktrie` | llguidance's manifests at the commit GenAI pins, with the hub's security bumps in their `Cargo.lock`: the licence inventory's input for the crates GenAI links in, never built |

Windows and Linux run webcam inference in Rust and push frames through the plugin's `knt_push_frame`
C ABI; Android keeps the plugin's MethodChannel pipeline; macOS is no target
([`camera-streaming.md`](docs/source/camera-native.md#rust-owned-webcam-inference-local-no-webrtc)).
OxidANT's `observant` crate is the only WebRTC producer; a camera added or moved goes into
[*Where it runs*](docs/source/observant.md#where-it-runs). The ESP32-S3 companion:
[`esp32.md`](docs/source/esp32.md).

## 2. What ANTfrastructure owns — links only

**Do not restate these procedures here.** Start at
[`third_party/ANTfrastructure/docs/INDEX.md`](third_party/ANTfrastructure/docs/INDEX.md); paths are under
`third_party/ANTfrastructure/`.

| Topic | Where |
| --- | --- |
| The winamd64 image, Stevedore, isolation, teardown | `third_party/ANTfrastructure/docs/windows-builds.md`, `third_party/ANTfrastructure/docs/windows-host-setup.md`, `third_party/ANTfrastructure/docs/windows-build-lanes.md` |
| An error message from either lane: symptom → cause → fix | `third_party/ANTfrastructure/docs/failure-modes.md` |
| Bind mount vs tar-pipe, Dev Drive filters, container reuse, sccache and its S3 level | `third_party/ANTfrastructure/docs/windows-container-build-performance.md`, `third_party/ANTfrastructure/docs/windows-build-resources.md` |
| Wiring this repo to ANTfrastructure; every checkout on its branch tip | `third_party/ANTfrastructure/docs/adopting-in-a-new-project.md` |
| Linux container builds; Rancher Desktop and an empty bind mount | `third_party/ANTfrastructure/docs/linux-build-basics.md`, [`third_party/ANTfrastructure/docs/rancher-desktop-linux-containers.md`](third_party/ANTfrastructure/docs/rancher-desktop-linux-containers.md#an-empty-mount-is-not-a-missing-drive) |
| Shell safety, image and tag naming, comments (one line, only the why), searching with `rg` | `third_party/ANTfrastructure/AGENTS.md` |
| No ghost processes: a background job is a `systemd-run --user --unit=… -p RuntimeMaxSec=…` unit, never `setsid nohup … &`; test fixtures end on their own | `third_party/ANTfrastructure/AGENTS.md` § *Background jobs and test processes (no ghosts)* |
| Pinned tool provisioning, the Dart gate, the CMake gate and `.cmake-format.yaml` | `linux/scripts/02-toolchain/`, `linux/scripts/05-frameworks/flutter/`, `third_party/ANTfrastructure/linux/scripts/lib/code-quality.sh`, `third_party/ANTfrastructure/shared/config/README.md` |
| Branches, CI rounds (`[ci <lane>]`), releases; Renovate; docs sites | [`third_party/ANTfrastructure/docs/branch-and-release-strategy.md`](third_party/ANTfrastructure/docs/branch-and-release-strategy.md), `third_party/ANTfrastructure/docs/dependency-updates.md`, [`third_party/ANTfrastructure/docs/docs-sites.md`](third_party/ANTfrastructure/docs/docs-sites.md) |

Three upstream facts that bite first:

- ANTfrastructure's PowerShell needs `#requires -Version 7.0`: launch with `pwsh`, never `powershell`.
- Composite actions resolve at `@develop`: push an ANTfrastructure change **before** the consumer
  change that needs it.
- The Windows container driver passes root-only exclusions; never rebuild its inbound file list here
  or exclude a root name with a tar pattern.

This repo's glue:

- `Import-BuildModule` checks ANTfrastructure first, then `scripts/windows/modules/` (project modules only).
- `Resolve-BuildModule.ps1`, `scripts/linux/lib/antfrastructure.sh`,
  `scripts/linux/lib/renovate-git-mode.sh` and both agentic-loop runners are hub template copies
  (`sync-shared-config.sh --check`): re-copy them, never edit them here.
- ObservANT's scripts: `scripts/linux/observant/`, `scripts/windows/observant/`
  ([`camera-streaming.md`](docs/source/observant.md#the-observant-package)).
- Deliberately not reused: `WindowsAppRunner.Common` and `Invoke-CmakeConfigureAndBuild`; do not
  "fix" their absence ([`platforms.md`](docs/source/platforms.md#windows-pieces-deliberately-not-reused)).

## 3. Critical invariant: submodule pins

Builds are supported only against the **recorded submodule gitlinks**:
[`third_party/ANTfrastructure`](third_party/ANTfrastructure),
[`third_party/OxidANT`](third_party/OxidANT) and [`third_party/ANThology`](third_party/ANThology)
(the shared Dart package). `git submodule update --checkout --recursive` restores them. To drift on
purpose, move the gitlink and fix the fallout in the same change.

- For the newest code, run the hub's `git-sync-branches.sh`
  ([§ *Putting every checkout on its branch*](third_party/ANTfrastructure/docs/adopting-in-a-new-project.md#putting-every-checkout-on-its-branch)),
  then commit the gitlinks innermost repo first, or the next `git submodule update` resets them.
- [`.github/workflows/submodule-pins.yml`](.github/workflows/submodule-pins.yml) checks each checkout
  against its gitlink and each gitlink against its remote.
- Submodule URLs are `https://github.com/Kataglyphis/<repo>.git`, never `git@`
  ([why](third_party/ANTfrastructure/docs/adopting-in-a-new-project.md#submodule-urls-are-https-never-git)).
- OxidANT pins its own ANTfrastructure, which a hub bump here does not move.

## 4. Pitfalls specific to this project

App and Rust core:

- The Rust core has no features and no opt-out. Never pass `--features`, add a feature variable or
  bring back a Rust-less path.
- COCO class names come only from OxidANT's `detectorLabels()`; keep German names in id order in
  `class_labels.dart`, never an English copy.
- Never call `listCameras()` on the Stream page's start: it delays the first frame.
- Never recreate ANThology's router for a language, theme or breakpoint change.
- Never duplicate the texture ABI's declarations; `third_party/OxidANT/abi/texture.json` generates them.
- Pass a Rust `i64` as `PlatformInt64Util.from(...)`; only web catches a bare `int`.
- Regenerate `lib/src/rust/` with `bash scripts/linux/generate-frb-bindings.sh` in the commit of any
  staged OxidANT pin that changes `src/api`; never with a floating-latest codegen
  ([`project-operations.md`](docs/source/project-operations.md#flutter_rust_bridge-version-mismatch)).
- A Rust crate rename changes `kDefaultExternalLibraryLoaderConfig` in `frb_generated.dart`,
  `[lib] name` and `RustDllName`/`RustPluginSubDir` in `Get-WindowsBuildConfig.ps1` together.
- Models are fetched through OxidANT's `models.lock`, never tracked or named in a script
  ([`camera-streaming.md`](docs/source/camera-streaming.md#the-detection-model)).
- `version:` and `msix_config.msix_version` in `pubspec.yaml` move together, the MSIX's fourth field
  at 0. `omniIndexedDbName` and `omniSqliteDatabasePath` keep their old names: a rename orphans the
  visitor's browser data. `test/pinned_artefacts_test.dart` pins all of them.

Packages and licences ([`project-operations.md`](docs/source/project-operations.md#package-license-and-launcher-checks)):

- Regenerate `assets/licenses/` with `scripts/licenses/generate-third-party-licenses.py --write`
  after a lockfile, gitlink or native-table change; a new shipped native file needs its original text.
- Each finished package is checked for the complete project licence, launch tests or not, and for
  the ORT wheel's texts matched by hash to every shipped ORT library. MSI cabinet IDs come from the
  package.
- ORT in a Linux bundle or a Windows runner is the image's chain build with the hub's G6 proof; never
  copy one in by hand. A G6 census calling `liboxidant.so` or `oxidant.dll` `UNPROVEN` or `STALE`
  means an old hub pin: move the pin, never OxidANT
  ([`camera-streaming.md`](docs/source/camera-native.md#relocatable-linux-bundles)).
- An AMD package carries the rocm image's `libmigraphx-ep.so` unpatched; never add
  `libonnxruntime_providers_migraphx.so`, a GPU prefix or a `patchelf` of it. Its checks unset
  `ORT_AMDGPU_EP_ROOT` ([`camera-streaming.md`](docs/source/camera-native.md#linux-gpu-build-selection)).
- `rust_builder/linux/oxidant-ort-devices.cmake` is the one reader of OxidANT's `ort-devices`.
- GPU candidate artifacts name the run attempt, never overwritten; uploads and clean-host downloads
  share one validated selection, scope and attempt.
- Launcher icons derive only from `images/logo.svg`.
- ObservANT's flatpak: trust the hub's verdict, never `flatpak-builder`'s exit code. It gets
  `--device=all` through `KATAGLYPHIS_FLATPAK_FINISH_ARGS`, which `package-linux.sh` checks in the
  built app's `[Context]`.
- Never set `GST_REGISTRY_FORK=no` for an ObservANT bundle with webrtcsink
  ([`camera-streaming.md`](docs/source/observant.md#tests)).

Scripts and tests:

- Downloaded tools are pinned with their checksums in `scripts/linux/tool-pins.env` and fetched
  through the hub's `download_verified_file`; never a `releases/latest` URL.
- Script help lives in a `usage()` heredoc, never in the header comment.
- Linux entry scripts share `scripts/linux/lib/entry-options.sh` and `bundle-options.sh`.
- Never edit a lane script while its container runs; the log would contradict the file.
- Never `dart format .`; format `git ls-files -- '*.dart' ':!:rust_builder/**'`. After an
  `environment: sdk:` floor move, regenerate `lib/src/rust/` and `lib/l10n/` in the image.
- Routes come from `lib/app_pages.dart`, the one page table; never a per-page config.

Image and toolchains ([`platforms.md`](docs/source/platforms.md#build-pitfalls-in-detail)):

- An image gap is fixed in the image; never bring back a workaround, `--gcc-toolchain` or a
  `GSTREAMER_ROOT_ANDROID` probe.
- Android SDK components are pinned to the image in `android/build.gradle.kts`; the APK is
  arm64-v8a only, and the KGP is never lowered for CodeQL.
- Cargokit builds `liboxidant` with OxidANT's rustup toolchain, never a floating `stable`; keep the
  local patches when bumping the vendored copy.
- The Rust manifest path counts from the resolved plugin dir on Linux and the unresolved one on
  Windows; never unify them.
- The web lane uses the image's dated nightly, never `nightly`, and never `cargo install --force`
  the codegen.

Windows ([`platforms.md`](docs/source/platforms.md#troubleshooting-containerized-windows-builds)):

- ASAN works only against Microsoft's runtime; no `/MT` override may exist anywhere.
- Each preset installs into its own `runner\<preset>\`, and `Start-Windows.ps1 -Configuration` names
  the same preset; `runner\Release` is the MSIX copy of the first preset built.
- Dart file ops fail on bind mounts: junction `.dart_tool` and `build` to container-local dirs.

Boards ([`camera-streaming.md`](docs/source/camera-webrtc.md#cat-detection-stream-rust-native),
[`esp32.md`](docs/source/esp32.md)):

- A VC4/unicam Pi runs the image only with the host's libcamera; `serve.sh --producer-host` takes an
  IP, never an mDNS name.
- The ESP32 bridge stays a desktop-only dependency, never in `[dependencies]`. A protocol change
  touches `crates/esp32-protocol`, `crates/esp32`, `third_party/OxidANT/src/api/esp32.rs` and `firmware/esp32-s3`
  together.
- ESP-WHO, the BSP and `cat_detect` move only together.

## 5. Build, run, test

Prefer local runs: [how](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/docs/consumer-image-contract.md#run-it-locally-first).

Programs: the app `omni_accelerant`, and the firmware binaries `omni-esp32s3` (`firmware/esp32-s3`)
and `omni-esp32s3-probe` (`firmware/esp32-s3-probe`).

Workflows ([`ci-lanes.md`](docs/source/ci-lanes.md)): the lanes `linux-x64.yml`, `linux-arm64.yml`
(over `reusable-linux.yml`), `windows-x64.yml`, `windows-arm64.yml`, `android.yml` and `web.yml`;
`on-request.yml` for a commit's `[ci <lane>]`; `release.yml` for every push to `main`;
`linux-gpu-candidates.yml`, `windows-gpu-candidates.yml` and `gpu-receipt.yml`;
and `docs.yml`, `security-audit.yml`, `python-static.yml`, `powershell-quality.yml`,
`code-quality-report.yml`, `ort-license-mutations.yml`, `python-refactor.yml`,
`renovate-entrypoint.yml`, `submodule-pins.yml`, `retry-disk-refusal.yml`;
`firmware.yml` (ESP32), `android-kotlin.yml` (manual).

**Run one lane at a time, and reproduce locally first**: every local lane bind-mounts the same
checkout, so two at once break each other.

Windows builds run in the `:winamd64` container with Stevedore's `docker.exe`, as in CI; never on
the host, never mounted at a path the image has. Trust `failedSteps` in `logs/build-summary-*.json`,
not the log tail ([`platforms.md`](docs/source/platforms.md#containerized-build-stevedore-recommended)).

```powershell
& "$env:ProgramFiles\Stevedore\bin\docker.exe" run --rm --isolation process `
  --mount "type=bind,source=$PWD,target=C:\ws-mnt" -w C:\ws-mnt `
  ghcr.io/kataglyphis/kataglyphis_beschleuniger:winamd64 `
  pwsh -NoProfile -ExecutionPolicy Bypass -File C:\ws-mnt\scripts\windows\Build-Windows.ps1 `
    -SkipMsixPackaging
```

The agentic loop (`scripts/agentic-loop/Invoke-AgenticLoop.ps1`, `-DryRun`) auto-commits with
`git add -A`: check whether it is live before working in the same tree. Edit its overlays, never the
generated `.opencode/agents/`.

### What each lane tests

Every test runs on every lane that can host it; a blank cell cannot. Why:
[`docs/source/testing.md`](docs/source/testing.md) § *Why a lane cannot run a test*.

| Test | Linux x64 / arm64 | Windows x64 | Windows arm64 | Android | Web |
| --- | --- | --- | --- | --- | --- |
| App Dart tests (`test/`) | yes | yes, in the image | yes, arm64 Dart VM | yes | in Chrome |
| Plugin Dart tests (`packages/kataglyphis_native_inference/test/`) | yes | yes, in the image | yes, arm64 Dart VM | yes | in Chrome |
| Built app in Chrome, all routes, files and external hosts (`check-web-browser.sh`); its three planted-failure checks | | | | | yes |
| Plugin gtest (`kataglyphis_native_inference_test`) | yes | built in the image, run on the host | yes, on the device | | |
| Plugin C ABI (`knt_*`) | `check-knt-abi.sh` | `Test-KntAbi.ps1`, host | `Test-KntAbi.ps1`, device | | |
| G6 over the shipped tree | `check-bundle-closure.sh` | at build, again on the host | at the natives build, again on the device | | |
| Every pipeline element from the bundled plugins alone (`check-bundle-gst-elements.sh`) | yes | | | | |
| Bundle gate's mutation suite, the element gate's stub suite | yes | | | | |
| Script and fixture suites, discovered (`scripts/linux/lib/suite-inventory.sh`; 0 unreferenced, a `# suite-runner:` suite runs where that file names it), through `scripts/linux/pre-push-checks.sh --lane`; the push hook runs the same file without the suites that need the image | yes | `test-ort-device.py`, on the runner | | | |
| Dart coverage of `lib/` against a floor (the hub's `check-dart-coverage.sh`), uploaded as `omni-accelerant-linux-<arch>-coverage` for `quality-report.toml` | yes | | | | |
| Web artefacts: `<title>` vs manifest name, the fetched `sqlite3.wasm` vs its pin and the lock, 8-bit icons (the hub's `check-web-artefacts.py`) | yes | | | | |
| Plugin C++ format (`check-plugin-cpp-format.sh`) and its planted-deviation suite | yes | | | | |
| Import walk | (the closure gate) | host, `-Standalone` | device | | |
| Launch smoke, 20 s | under Xvfb, on the host's and the bundled glibc, and the app flatpak | host | device | | |
| Integration test (`integration_test/simple_test.dart`) | under Xvfb | `flutter drive` against the clang-cl app | `flutter drive` (the Debug app) | | |
| Webcam frame through `knt_push_frame` (`integration_test/webcam_frame_test.dart`) | under Xvfb, test pattern | `flutter drive`, test pattern (`desktop_test.dart`) | `flutter drive`, test pattern (`desktop_test.dart`) | | |
| The native Images page finds two cats in OxidANT's `two_cats.jpg` through `detectRgba` (`integration_test/image_detection_test.dart`) | under Xvfb | `flutter drive` (`desktop_test.dart`) | `flutter drive` (`desktop_test.dart`) | | |
| Text generation (`integration_test/text_generate_test.dart`): the tiny model's `defg` and schema answer `7`, a changed archive refused, SmolLM2-135M downloaded and its `Paris`, the request body | under Xvfb | `flutter drive` (`desktop_test.dart`, models from `-TextModels`) | `flutter drive`, schema case skipped until hub LAI-H2 | | |
| The agent loop (`integration_test/agent_test.dart`): scripted read, approved and denied acts in order; the tiny model's forced read | under Xvfb | `flutter drive` (`desktop_test.dart`) | `flutter drive`, tiny case skipped until hub LAI-H2 | | |
| Frame timings in profile mode (`integration_test/performance_test.dart`, `flutter drive --profile`), against the median of the last 20 default-branch runs (the hub's `frontend-perf-report` action, bench-history key `frontend-perf-x64`, declared in `quality-report.toml` for fleet-health) | x64, under Xvfb | | | | |
| Pester (`scripts/windows/tests`) | | `windows-2025` | `windows-11-arm` | | |
| Plugin JVM test | | | | yes | |
| APK ABI gate (`check-apk-abi.sh`) and its synthetic-APK suite | | | | yes | |
| `liboxidant`'s rustc stamp (`check-rust-toolchain.sh`) and its suite | yes | | | yes, in the APK | |
| APK on the emulator, 20 s (`check-apk-on-emulator.sh`) and its stub suite | | | | yes, API 35 x86_64 + ARM translation, on KVM | |
| The real ObservANT packagers on a fixture lock naming another model (`test-observant-fixture-lock.sh`, `Test-ObservANTFixtureLock.ps1`); not the flatpak's model files, the fixture MSI or MSIX | | | | | in `web.yml`'s `observant-*` jobs |
| ObservANT .deb, AppImage and flatpak install checks (`test-observant-package.sh`) | | | | | in `web.yml`'s `observant` jobs, x64 and arm64 |
| ObservANT MSI install checks (`Test-ObservANTWindows.ps1`) | | | | | x64 in `web.yml`'s `observant-windows` job, in `:winamd64`; arm64 on `windows-11-arm` after the hub's arch gate (`observant-windows-arm64-test`) |
| ObservANT MSIX package checks (`Test-ObservANTMsix.ps1`, without `-Install`) | | | | | in `web.yml`'s `observant-windows` jobs, in `:winamd64` and `:winarm64` |
| The app's MSI and MSIX: installed, started from Program Files and the app entry, `--onnx-check`, `--detect-check` and `--text-check` on the tiny model, removed (`Test-OmniAccelerANTInstallers.ps1`) | | host, after `Package-OmniAccelerANT.ps1` | device, the same | | |
| `.deb`, AppImage and tarball on a bare `ubuntu-26.04` runner, 20 s under Xvfb, then `--text-check` on the tiny model and `--detect-check` with two cats (the hub's `clean-host-package-check`) | yes | | | | |
| Browser inference: the worker's fallbacks (`test-web-inference-fallbacks.sh`), the fake camera (`check-web-camera.sh`), two cats (`test-web-image-detection.sh`), the playground's model (`test-web-text-generation.sh`) | | | | | yes, in Chrome, CPU and SwiftShader |
| GPU candidates, CPU only: image runtime and package proofs (`verify-gpu-candidate.sh`), clean-host `--onnx-check` and AMD's `migraphx` refusal; Windows runner re-proof, `--onnx-check`, MSI and MSIX with the CPU | x64, `linux-gpu-candidates.yml` | `windows-gpu-candidates.yml` | | | |

### The Dart gate in 23 seconds, without a lane

`scripts/windows/Invoke-DartChecks.ps1` runs the Dart gate alone in the image (`-SkipFormat`,
`-SkipAnalyze`, `-SkipTest`, `-Fix`, `-Engine wslc`). Iterate with it, believe the lane
([`project-operations.md`](docs/source/project-operations.md#the-dart-gate-without-a-lane)).

### The Linux lane, locally

`scripts/windows/Invoke-LinuxLane.ps1` runs a lane's script with its workflow's arguments;
`-CheckParity` diffs the two, so change driver and workflow together
([`project-operations.md`](docs/source/project-operations.md#the-linux-lanes-run-locally)).
On Linux, `bash scripts/linux/run-in-container.sh <command>` runs it with both sccache levels
([standard](third_party/ANTfrastructure/docs/sccache-standard.md)); a host run is refused.

| `-Lane` | script | workflow |
| --- | --- | --- |
| `native` (default) | `ci-container-run-native-linux.sh` | [`linux-x64.yml`](.github/workflows/linux-x64.yml) / [`linux-arm64.yml`](.github/workflows/linux-arm64.yml), by `-Arch` — both run [`reusable-linux.yml`](.github/workflows/reusable-linux.yml) |
| `android` | `ci-container-run-android.sh` | [`android.yml`](.github/workflows/android.yml) |
| `web` | `ci-container-run-web-linux.sh` | [`web.yml`](.github/workflows/web.yml) |

```powershell
.\scripts\windows\Invoke-LinuxLane.ps1                                  # native, x64
.\scripts\windows\Invoke-LinuxLane.ps1 -Lane android
.\scripts\windows\Invoke-LinuxLane.ps1 -Lane web
.\scripts\windows\Invoke-LinuxLane.ps1 -Arch arm64                      # needs QEMU
.\scripts\windows\Start-Windows.ps1 -Configuration x64-ClangCL-Windows-Release  # run a Windows build
```

Write-heavy paths use named volumes. Flutter comes from the image and `--app-name` from
`pubspec.yaml`; never pin or hard-code either.

CodeQL runs only when asked for, never in CI (`-Lane android -RunCodeQL`, `Build-Windows.ps1 -CodeQL`;
[`project-operations.md`](docs/source/project-operations.md#codeql-only-on-request)).

Run `git config core.hooksPath scripts/git-hooks` once per clone; never push with `--no-verify`.
The Dart, CMake and plugin C++ format gates are fatal; never widen them onto generated or vendored
trees ([`project-operations.md`](docs/source/project-operations.md#gate-strictness-and-the-git-hooks)).

### Dependency upgrades

Submodule and package upgrades go through Renovate as a local CLI, never by hand. A run only reports;
`-Apply` only when the owner asked for it in that turn.

```powershell
.\scripts\windows\Invoke-Renovate.ps1                      # what is behind
.\scripts\windows\Invoke-Renovate.ps1 -Apply -DryRun       # the plan
.\scripts\windows\Invoke-Renovate.ps1 -Apply               # apply the plan
.\scripts\windows\Invoke-Renovate.ps1 -Recurse             # owned submodules, in place
```

After `-Recurse`, commit and push each submodule, then move its gitlinks
([detail](docs/source/project-operations.md#dependency-upgrades-in-detail)).

## 6. Docs owned by this repo

`run-lint-gates.sh --agents-drift` holds this file to the tree: section 1 names every package and
module, section 5 every workflow and program, the docs build list every page, and `BACKLOG.md` every
open `LAI-F` ID. It also grades `docs/parity.toml`: every target × feature cell is a test, an
owner-approved n/a or an open backlog row, and `docs/source/support-matrix.md` is its rendering (the
hub's `parity_manifest.py --write`). A finding is fixed by naming the thing, never by an exception.

**Write docs like a developer: short and precise**; each topic has one home.

Guides are plain Markdown in `docs/source/`; a new page joins `DARTDOC_BUILD_GUIDES` in
`scripts/linux/generate-docs.sh`. There is no Sphinx site. [`ci-lanes.md`](docs/source/ci-lanes.md) owns the
workflows. Update docs in the same PR as a behaviour change.
