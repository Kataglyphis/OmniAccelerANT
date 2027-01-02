# What CI runs

What each workflow runs, when it runs and what turns it red. The family's trigger rules, tokens and
release mechanism are the hub's:
[`branch-and-release-strategy.md`](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/docs/branch-and-release-strategy.md).
Which lane runs which test: [§ What each lane tests](#what-each-lane-tests).

## When the lanes run

CI runs in the family's three tiers
([nightly](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/docs/branch-and-release-strategy.md#nightly)):

- **Tier 1**, every pull request into `develop` or `main` and every push to `develop`: the cheap gates,
  all in the one job of `lint-gates.yml`, and `linux-x64.yml`. Its one build is x64 release, the configuration that runs
  every app test. A newer push to a branch or pull request cancels the older run; `develop`'s runs
  are never cancelled.
- **Tier 2**, `nightly.yml` at 01:41 UTC when `develop` moved: `linux-x64.yml` with its clean-host
  package check, `ort-license-mutations.yml`, `code-quality-report.yml`, the full docs site and
  `windows-x64.yml`. The first two keep push and pull request triggers on `main` and `develop`, where
  their job skips, because the hub's consumer-lanes gate still asks for them. Its `Nightly verdict` job grades the night.
- **Tier 3**, every push to `main`: `release.yml` publishes the candidate or runs every lane, then the docs site, and
  `codeql.yml` scans. CodeQL also runs on Sundays at 03:41 UTC.

A change to Windows-, arm64-, Android- or
web-only code asks for its lane in its commit message: `[ci windows]`, `[ci arm64]`, `[ci android]`,
`[ci web]` or `[ci all]`. `on-request.yml` reads that token and starts the lanes. Every Saturday at 05:41 UTC
it runs all of them unasked, so none breaks unseen until the release.
Its `badges` job passes the seven results and README labels to the hub's
[lane-badge publisher](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/docs/lane-badges.md);
`scripts/linux/tests/test-lane-badges.sh` pins that local contract.

`main` moves only by the owner's fast-forward, and every push to it is a release (`release.yml`).
This repo's release steps: [Release Hygiene](project-operations.md#release-hygiene).

Both lanes run the same scripts locally and in CI. Reproduce a failure locally first; CI is not a
debugger.

## Workflows

| Workflow | What it does |
| --- | --- |
| `linux-x64.yml`, `linux-arm64.yml` | The native Linux lane per architecture; both call `reusable-linux.yml`, whose two jobs run the source checks and the app build side by side (`--part`). `linux-x64.yml` also runs the `frb-bindings` job and the agents-drift gate |
| `windows-x64.yml`, `windows-arm64.yml` | The Windows lanes ([below](#the-windows-x64-lane)) |
| `android.yml`, `web.yml` | The Android and web lanes; `web.yml` also runs the ObservANT package jobs |
| `on-request.yml` | Starts what a commit message's `[ci <lane>]` token asks for; every lane on Saturdays |
| `release.yml` | By hand on `develop`: a release candidate. Every push to `main`: publishes it, or builds without one. Its `gpu-promote` job releases a GPU package only with the newest hand receipt |
| `winget.yml` | From `release.yml`: the winget manifests, and their pull requests once the owner switches them on; a pull request that touches it only validates |
| `linux-gpu-candidates.yml`, `windows-gpu-candidates.yml` | Build unverified GPU candidates (NVIDIA and AMD x64; none for Linux arm64 NVIDIA), on request and from `release.yml` |
| `gpu-receipt.yml` | Files the owner's hand receipt for a GPU candidate ([GPU receipts](gpu-packages.md#gpu-receipts)) |
| `nightly.yml` | Tier 2: the heavy lanes when `develop` moved, then `Nightly verdict` |
| `codeql.yml` | CodeQL for `actions` and `c-cpp` through the hub's reusable workflow, weekly and on `main` |
| `docs.yml` | Builds and checks the docs site nightly, which only `release.yml` publishes; publishes the develop demo on every push to `develop` ([Documentation Workflow](project-operations.md#documentation-workflow)) |
| `lint-gates.yml` | The hub's lint gates on every push and pull request, and [in the same job](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/docs/one-lint-job.md) Ruff and ty, PowerShell, the lockfile audit, the Renovate wrapper and the submodule pins; nightly and release runs have the lint gates inside `linux-x64.yml` |
| `security-audit.yml`, `code-quality-report.yml` | The quality lanes below |
| `powershell-quality.yml` | The strict PowerShell check of cargokit's `resolve_symlinks.ps1`, when `rust_builder/cargokit/` changes |
| `ort-license-mutations.yml` | Proves the licence and ORT recipes by mutation |
| `python-refactor.yml` | An on-demand preview that publishes nothing |
| `licences-follow-renovate.yml` | Commits the regenerated [licence list](licences.md#the-third-party-inventory) to a Renovate branch that made it stale |
| `retry-disk-refusal.yml` | Re-runs a job that was refused for runner disk |

No job profiles on a GPU: there are no self-hosted runners. A GPU package reaches a release only
through a receipt the owner's account filed.

## What each lane tests

Every test runs on every lane that can host it; a blank cell cannot. Why:
[Testing § Why a lane cannot run a test](testing.md#why-a-lane-cannot-run-a-test).

| Test | Linux x64 / arm64 | Windows x64 | Windows arm64 | Android | Web |
| --- | --- | --- | --- | --- | --- |
| App Dart tests (`test/`) | yes | yes, in the image | yes, arm64 Dart VM | yes | in Chrome |
| Plugin Dart tests (`packages/kataglyphis_native_inference/test/`) | yes | yes, in the image | yes, arm64 Dart VM | yes | in Chrome |
| Built app in Chrome, all routes, files and external hosts (`check-web-browser.sh`); its three planted-failure checks | | | | | yes |
| Plugin gtest (`kataglyphis_native_inference_test`) | yes | built in the image, run on the host | yes, on the device | | |
| Plugin C ABI (`knt_*`) | `check-knt-abi.sh` | `Test-KntAbi.ps1`, host | `Test-KntAbi.ps1`, device | | |
| No profiling code in a release | `check-no-profiling.sh`; x64 also finds it in the profile build | `Test-NoProfiling.ps1`, host | `Test-NoProfiling.ps1`, device | `check-no-profiling.sh --apk` | `check-no-profiling.sh` |
| G6 over the shipped tree | `check-bundle-closure.sh` | at build, again on the host | at the natives build, again on the device | | |
| Every pipeline element from the bundled plugins alone (`check-bundle-gst-elements.sh`) | yes | | | | |
| Bundle gate's mutation suite, the element gate's stub suite | yes | | | | |
| Script and fixture suites, discovered (the hub's `run-tests.sh --root`; 0 unreferenced, a `# suite-runner:` suite runs where that file names it), through `scripts/linux/pre-push-checks.sh --lane`; the push hook runs the same file without the suites that need the image | yes | `test-ort-device.py`, on the runner | | | |
| Dart coverage of `lib/` against a floor (the hub's `check-dart-coverage.sh`), uploaded as `omni-accelerant-linux-<arch>-coverage` for `quality-report.toml` | yes | | | | |
| Web artefacts: `<title>` vs manifest name, the fetched `sqlite3.wasm` vs its pin and the lock, 8-bit icons (the hub's `check-web-artefacts.py`) | yes | | | | |
| Plugin C++ format (`check-plugin-cpp-format.sh`) and its planted-deviation suite | yes | | | | |
| Import walk | (the closure gate) | host, `-Standalone` | device | | |
| Launch smoke, 20 s | under Xvfb, on the host's and the bundled glibc, and the app flatpak | host | device | | |
| Integration test (`integration_test/simple_test.dart`) | under Xvfb | `flutter drive` against the clang-cl app | `flutter drive` (the Debug app) | | |
| Webcam frame through `knt_push_frame` (`integration_test/webcam_frame_test.dart`) | under Xvfb, test pattern | `flutter drive`, test pattern (`desktop_test.dart`) | `flutter drive`, test pattern (`desktop_test.dart`) | | |
| The native Photo page finds two cats in OxidANT's `two_cats.jpg` through `detectRgba` (`integration_test/image_detection_test.dart`) | under Xvfb | `flutter drive` (`desktop_test.dart`) | `flutter drive` (`desktop_test.dart`) | | |
| Text generation (`integration_test/text_generate_test.dart`): the tiny model's `defg` and schema answer `7`, a changed archive refused, SmolLM2-135M downloaded and its `Paris`, the request body | under Xvfb | `flutter drive` (`desktop_test.dart`, models from `-TextModels`) | `flutter drive`, schema case skipped until hub LAI-H2 | | |
| The agent loop (`integration_test/agent_test.dart`): scripted read, approved and denied acts in order; the tiny model's forced read | under Xvfb | `flutter drive` (`desktop_test.dart`) | `flutter drive`, tiny case skipped until hub LAI-H2 | | |
| The user's own files (`integration_test/knowledge_test.dart`): a small folder counted, read, asked and removed through the bridge, with a scripted model server | under Xvfb | `flutter drive` (`desktop_test.dart`) | `flutter drive` (`desktop_test.dart`) | | |
| Frame timings in profile mode (`integration_test/performance_test.dart`, `flutter drive --profile`), against the median of the last 20 default-branch runs (the hub's `frontend-perf-report` action, bench-history key `frontend-perf-x64`, declared in `quality-report.toml` for fleet-health) | x64, under Xvfb | | | | |
| Pester (`scripts/windows/tests`) | | `windows-2025` | `windows-11-arm` | | |
| Plugin JVM test | | | | yes | |
| APK ABI gate (`check-apk-abi.sh`) and its synthetic-APK suite | | | | yes | |
| `liboxidant`'s rustc stamp (`check-rust-toolchain.sh`) and its suite | yes | | | yes, in the APK | |
| APK on the emulator, 20 s (`check-apk-on-emulator.sh`) and its stub suite | | | | yes, API 35 x86_64 + ARM translation, on KVM | |
| The real ObservANT packagers on a fixture lock naming another model (`test-observant-fixture-lock.sh`, `Test-ObservANTFixtureLock.ps1`); not the flatpak's model files, the fixture MSI or MSIX | | | | | in `web.yml`'s `observant-*` jobs |
| ObservANT .deb, AppImage and flatpak install checks (`test-observant-package.sh`) | | | | | in `web.yml`'s `observant` jobs, x64 and arm64 |
| ObservANT MSI install checks (`Test-ObservANTWindows.ps1`) | | | | | x64 in `web.yml`'s `observant-windows` job, in `:winamd64`; arm64 on `windows-11-arm` after the hub's arch gate (`observant-windows-arm64-test`) |
| ObservANT MSIX install checks (`Test-ObservANTMsix.ps1 -Install`) | | | | | in `web.yml`: x64 on the `observant-windows` runner itself, arm64 on `windows-11-arm` (`observant-windows-arm64-test`) |
| The app's MSI and MSIX: installed, started from Program Files and the app entry, `--onnx-check`, `--detect-check` and `--text-check` on the tiny model, removed (`Test-OmniAccelerANTInstallers.ps1`) | | host, after `Package-OmniAccelerANT.ps1` | device, the same | | |
| `.deb`, AppImage and tarball on a bare `ubuntu-26.04` runner, 20 s under Xvfb, then `--text-check` on the tiny model and `--detect-check` with two cats (the hub's `clean-host-package-check`) | yes | | | | |
| Browser inference: the worker's fallbacks (`test-web-inference-fallbacks.sh`), the fake camera (`check-web-camera.sh`), two cats (`test-web-image-detection.sh`), the Assistant's model (`test-web-text-generation.sh`) | | | | | yes, in Chrome, CPU and SwiftShader |
| GPU candidates, CPU only: image runtime and package proofs (`verify-gpu-candidate.sh`), clean-host `--onnx-check` and the refusal of the package's own GPU; Windows runner re-proof, `--onnx-check`, MSI and MSIX with the CPU | x64, `linux-gpu-candidates.yml` | `windows-gpu-candidates.yml` | | | |

## Security audit

The lint job audits the lockfiles in tier 1, and `security-audit.yml` on Mondays and by hand. Both
scan with the hub-pinned osv-scanner:

- both `pubspec.lock` files and `rust_builder/cargokit/build_tool/pubspec.lock`;
- the three firmware `Cargo.lock` files;
- the vendored llguidance lock under `scripts/licenses/vendor/llguidance/`.

It records `cargo_security_checks.sh` for each `Cargo.lock`. A push or PR fails when it adds a HIGH
or CRITICAL advisory the base commit did not have. The weekly and dispatched runs list every
finding. Each run uploads `security-audit.json`.

Locally: `bash third_party/ANTfrastructure/linux/scripts/security-audit.sh`.

The lint gates enforce the hub's `sha-pin` workflow convention: every third-party `uses:` names a
40-hex commit SHA.

## Python static analysis

The lint job runs Ruff and ty with `python-static: strict`. One finding in a tracked `.py` file fails
it.

Locally: `bash third_party/ANTfrastructure/linux/scripts/python-static.sh --root "$PWD" --strict`.

Fix a finding in the code; never add a suppression. A script with a shebang gets the executable
mode. Flutter's generated `ios/Flutter/ephemeral/` LLDB helpers are ignored like the other ephemeral
files, so they never enter the scope.

## PowerShell complexity

The lint job reports every unit under `scripts/` over 15 cyclomatic, 5 nesting or 80
function lines. The remaining offenders are listed in its JSON artifact. Fix one by extracting a
named function, never by an exception or a higher limit. `powershell-strict: true` follows when
the count reaches 0.

## Code quality report

`bash scripts/linux/quality-report.sh` measures this checkout into
`logs/code-quality/measurements.json` and `queue.md`. `--compare <file>` or
`--compare previous-develop` grades it: exit 0 is ok, 1 regressed, 2 incomplete.
`quality-report.toml` declares this repo's lane outputs and metrics; the format is the hub's
`third_party/ANTfrastructure/docs/code-quality-tooling.md` § quality-report. `code-quality-report.yml` runs it in CI with `quality-report-mode: auto`, grading declared remote artifact rows. The caller follows the hub workflow at `@develop`. Hosted use needs a hub `develop` with the mode and capability probe.

A regressed verdict on `develop` is fixed, or recorded in `BACKLOG.md`, before new feature work.

`quality-report.sh --perf-host` runs the latency commands the toml declares inside `:latest`. It
grades them against `perf/baseline-<cpu>.json` and refuses a dirty tree, a loaded host or a running
image chain. It times two-cats p50 and p95 through the release bundle's bridge with
`--detect-latency`. Run it as a `systemd-run --user` unit. `--update-baseline` rewrites the
baseline. The rules are `third_party/ANTfrastructure/docs/fleet-health.md` § perf-host.

The bench-history keys are `frontend-perf-groups-x64` and `frontend-perf-groups-arm64`, with the artifacts
`bench-history-frontend-perf-groups-<arch>`. They hold the profile-mode frame timings, graded against the
median of earlier default-branch runs.

## The Linux CI entry points

The five Linux CI entry points parse value flags through `scripts/linux/lib/ci-options.sh` and the
hub's `parse_cli_value_options`. Keep each lane's accepted options, defaults and validation in that
contract. `--no-package` and `--part` belong only to the native lane. Web and native Linux reject
`--run-codeql true`, because neither implements a scan.

## The Windows x64 lane

Windows builds run in the `:winamd64` container, and CI runs the same `Build-Windows.ps1` through the
hub's `run-in-windows-container`. `windows-x64.yml` runs, in order:

- the hub's PowerShell lint on the host, before the image pull of about 54 GB;
- the Release build with the lane's quality gates;
- four host checks of the runner: the C ABI, the plugin gtest, the import walk and the launch smoke
  with the ORT stamp;
- `build-clang-debug`, which builds the ASan Debug app and its integration twin in one container
  (`Build-WindowsDebugApps.ps1`) for the launch smoke and `flutter drive`.

The checkout prunes `third_party/DocumANTation` (`'$GIT_DIR' too big`), so every path is absolute
under the short-path clone.

MSIX packaging runs only locally: CI passes `-SkipMsixPackaging`.

The installer checks share the hub's assertions. The app MSI and MSIX checks and both ObservANT
checks call `WindowsSmokeTest.Common` and exit with its failed count. The app's PE architecture
check reads the file and target facts through `WindowsTargetArch.Common`.

The Release job keeps sccache's cache across runs. `.ci-cache` goes through `actions/cache`, saved
from `develop` and pruned to one entry. `Build-Windows.ps1` moves it in and out through the hub's
`Restore-CiCompilerCache` and `Save-CiCompilerCache`. It is used only on an sccache that keys
clang-cl's module importers right (mozilla/sccache#2876): the hub's build or 0.19.0 on
(`-RequireModuleSafeSccache`). An image with 0.18.0 serves stale importer objects, so such a run
neither uses nor saves the cache and says so.

## The Windows arm64 lane

`windows-arm64.yml` is a hybrid, since Flutter cannot cross-build `windows-arm64`. The natives
cross-build in the hub's arm64 container. The app builds on `windows-11-arm` with clang-cl through
`Build-WindowsArm64App.ps1`, never a plain `flutter build windows`, which picks MSVC. The device runs
the tests x64 runs.

Both Windows lanes with their measurements: [Platforms](windows-builds.md#the-ci-lanes).
