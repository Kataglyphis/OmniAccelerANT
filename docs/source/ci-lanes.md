# What CI runs

What each workflow runs, when it runs and what turns it red. The family's trigger rules, tokens and
release mechanism are the hub's:
[`branch-and-release-strategy.md`](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/docs/branch-and-release-strategy.md).
Which lane runs which test is the table in AGENTS.md § *What each lane tests*; why a lane cannot run
a test is in [Testing](testing.md).

## When the lanes run

A push to `develop` runs Linux x64 alone, plus the gates. A change to Windows-, arm64-, Android- or
web-only code asks for its lane in its commit message: `[ci windows]`, `[ci arm64]`, `[ci android]`,
`[ci web]` or `[ci all]`. `on-request.yml` reads that token and starts the lanes.
Its `badges` job then writes each lane's last result to `badges/<lane>.json` on the `gh-pages` branch, and the
README's *On request* badges show it. Only develop's runs write it (`scripts/linux/ci/publish-lane-badges.sh`).

`main` moves only by the owner's fast-forward, and every push to it is a release (`release.yml`).
This repo's release steps: [Release Hygiene](project-operations.md#release-hygiene).

Both lanes run the same scripts locally and in CI. Reproduce a failure locally first; CI is not a
debugger.

## Workflows

| Workflow | What it does |
| --- | --- |
| `linux-x64.yml`, `linux-arm64.yml` | The native Linux lane per architecture; both call `reusable-linux.yml`. `linux-x64.yml` also runs the `frb-bindings` job and the agents-drift gate |
| `windows-x64.yml`, `windows-arm64.yml` | The Windows lanes ([below](#the-windows-x64-lane)) |
| `android.yml`, `web.yml` | The Android and web lanes; `web.yml` also runs the ObservANT package jobs |
| `on-request.yml` | Starts what a commit message's `[ci <lane>]` token asks for |
| `release.yml` | Every push to `main`; its `gpu-promote` job releases a GPU package only with the newest hand receipt |
| `linux-gpu-candidates.yml`, `windows-gpu-candidates.yml` | Build unverified GPU candidates (NVIDIA and AMD x64; none for Linux arm64 NVIDIA), on request and from `release.yml` |
| `gpu-receipt.yml` | Files the owner's hand receipt for a GPU candidate ([GPU receipts](project-operations.md#gpu-receipts)) |
| `docs.yml` | Builds and publishes the docs site ([Documentation Workflow](project-operations.md#documentation-workflow)) |
| `security-audit.yml`, `python-static.yml`, `powershell-quality.yml`, `code-quality-report.yml` | The quality lanes below |
| `ort-license-mutations.yml` | Proves the licence and ORT recipes by mutation |
| `python-refactor.yml` | An on-demand preview that publishes nothing |
| `renovate-entrypoint.yml` | Checks the Renovate wrapper and its config; it never applies an upgrade |
| `submodule-pins.yml` | Runs the hub's pin suite when a gitlink moves |
| `retry-disk-refusal.yml` | Re-runs a job that was refused for runner disk |

No job profiles on a GPU: there are no self-hosted runners. A GPU package reaches a release only
through a receipt the owner's account filed.

## Security audit

`security-audit.yml` calls the hub's reusable `security-audit.yml` on push, pull request, Mondays
and dispatch. It scans with the hub-pinned osv-scanner:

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

`python-static.yml` calls the hub's reusable `python-static.yml` with `strict: true` on push, PR and
dispatch. One Ruff finding or ty diagnostic in a tracked `.py` file fails the lane.

Locally: `bash third_party/ANTfrastructure/linux/scripts/python-static.sh --root "$PWD" --strict`.

Fix a finding in the code; never add a suppression. A script with a shebang gets the executable
mode. Flutter's generated `ios/Flutter/ephemeral/` LLDB helpers are ignored like the other ephemeral
files, so they never enter the scope.

## PowerShell complexity

`powershell-quality.yml` reports every unit under `scripts/` over 15 cyclomatic, 5 nesting or 80
function lines. The remaining offenders are listed in its JSON artifact. Fix one by extracting a
named function, never by an exception or a higher limit. `strict: true` follows when the count
reaches 0.

## Code quality report

`bash scripts/linux/quality-report.sh` measures this checkout into
`logs/code-quality/measurements.json` and `queue.md`. `--compare <file>` or
`--compare previous-develop` grades it: exit 0 is ok, 1 regressed, 2 incomplete.
`quality-report.toml` declares this repo's lane outputs and metrics; the format is the hub's
`third_party/ANTfrastructure/docs/code-quality-tooling.md` § quality-report. `code-quality-report.yml` runs it in CI.

A regressed verdict on `develop` is fixed, or recorded in `BACKLOG.md`, before new feature work.

`quality-report.sh --perf-host` runs the latency commands the toml declares inside `:latest`. It
grades them against `perf/baseline-<cpu>.json` and refuses a dirty tree, a loaded host or a running
image chain. It times two-cats p50 and p95 through the release bundle's bridge with
`--detect-latency`. Run it as a `systemd-run --user` unit. `--update-baseline` rewrites the
baseline. The rules are `third_party/ANTfrastructure/docs/fleet-health.md` § perf-host.

The bench-history keys are `frontend-perf-x64` and `frontend-perf-arm64`, with the artifacts
`bench-history-frontend-perf-<arch>`. They hold the profile-mode frame timings, graded against the
median of earlier default-branch runs.

## The Linux CI entry points

The five Linux CI entry points parse value flags through `scripts/linux/lib/ci-options.sh` and the
hub's `parse_cli_value_options`. Keep each lane's accepted options, defaults and validation in that
contract. `--no-package` belongs only to the native lane. Web and native Linux reject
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

Both Windows lanes with their measurements: [Platforms](platforms.md#the-windows-lanes-in-detail).
