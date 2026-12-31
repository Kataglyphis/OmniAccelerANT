# Project Operations

The gates, the docs site, releases and the git hooks. The parts with their own page:

| Topic | Page |
| --- | --- |
| Linux, web and Android lanes on your machine | [linux-lanes.md](linux-lanes.md) |
| Serving the web build, fonts, the browser check | [web-build.md](web-build.md) |
| The web app in Safari | [safari.md](safari.md) |
| Licence texts, inventories, launcher icons | [licences.md](licences.md) |
| GPU packages and their receipts | [gpu-packages.md](gpu-packages.md) |
| Dependency and bridge updates | [upgrade-guide.md](upgrade-guide.md) |
| Which workflow runs what, and when | [ci-lanes.md](ci-lanes.md) |

## Daily Developer Flow

1. `git pull`, then `git submodule update --checkout --recursive`.
2. Run the checks below that your change touches.
3. Try the change on at least one target: web, Linux, Windows or Android.
4. Open a pull request with a clear scope, how you verified it, and the docs it changes.

Keep dependency upgrades and features in separate pull requests.

## Quality Gates

| Gate | Command |
| --- | --- |
| Dart analysis | `dart analyze` |
| Dart format | `dart format --output=none --set-exit-if-changed $(git ls-files -- '*.dart' ':!:rust_builder/**')` |
| Shell, workflows, secrets, Python, sizes, links | `bash scripts/linux/run-lint-gates.sh` |
| CMake format | part of the lanes, see below |
| The plugin's C++ format | `bash scripts/linux/check-plugin-cpp-format.sh`, in the image |
| Tests | [Testing](testing.md) |

Every lane is strict: a failing format, analysis or test fails it. `Invoke-LinuxLane.ps1` grades the same way.

**Never `dart format .`.** It also formats thousands of files that are not ours
([why](../../third_party/ANTfrastructure/docs/cpp-and-python-tooling.md#dart-format-the-tracked-files-in-the-floors-style)).

### Lint gates (shell, workflows, secrets)

The script runs what CI's `lint` job runs: the hub's `run-lint-gates.sh` over this tree, without `third_party/`. Every
gate runs even after one fails. The measured gates keep their allowed values in the `*.allow` files at the root. The
secret scan first proves itself on a planted token, so "nothing found" means that it ran.

### The CMake format gate

It fails the native Linux, Windows and Android lanes and takes no arguments. It covers only CMake files written by
hand: `run_cmake_format_check` in `scripts/linux/lib/container-steps.sh` and the matching step in `Build-Windows.ps1`
leave out vendored and generated trees, such as Flutter's own files and Cargokit. Never widen it onto one of those.

The tool is gersemi. `.gersemirc` is a copy of the hub's. What this repository copies stands in
[`.antfrastructure-shared.manifest`](../../.antfrastructure-shared.manifest). Refresh all copies with:

```bash
bash third_party/ANTfrastructure/shared/config/sync-shared-config.sh --repo-root . --write
```

CMake files keep LF line endings on every system, or the gate fails on all of them.

### The plugin's C++ format gate

It checks the hand-written C and C++ of `packages/kataglyphis_native_inference` and changes nothing. It refuses to run
with another `clang-format` than the hub's `LLVM_RELEASE`, because releases format differently. To fix a red run, use
`clang-format -i` from the image on the files it names.

## Documentation Workflow

Build and preview the site: [Getting Started](getting-started.md#6-build-api-docs).

### Publishing

The hub's [docs workflow](../../third_party/ANTfrastructure/docs/docs-sites.md) builds the site. A release publishes it
([Hosting](browser-port.md#hosting)). [`docs.yml`](../../.github/workflows/docs.yml) only checks it at night.

1. `scripts/linux/build-docs-site.sh` turns the README and the guides into pages and runs `dart doc` into `api/`.
2. It builds the web app into `app/` ([Serving the web build](web-build.md#serving-the-web-build)).
3. The workflow adds the server files and the 404 page, and fails on a dead internal link.

Planned work lives in [`BACKLOG.md`](../../BACKLOG.md).

## Slide decks

`slides/spacemit-k3/` holds a PowerPoint deck in Markdown, with speaker notes. It shows the RISC-V board and its
[two benchmarks](k3-benchmarks.md). The numbers come from the CSV files of that page, so change both together. A checkout
of [DocumANTation](https://github.com/Kataglyphis/DocumANTation) builds the deck in its own image:

```bash
DECK_DIR="$PWD/slides/spacemit-k3" DECK_NAME=SpacemiT-K3-OmniAccelerANT STRICT_WARNINGS=1 \
  bash path/to/DocumANTation/scripts/build_in_container.sh deck
```

The deck lands in `out/`, which Git ignores. DocumANTation's *Deck components* page has the syntax. The demo
slides hold stills, as the films are too large for Git. `film=` beside a still plays one. The text to speak
in a video is in `slides/spacemit-k3-video-script.md`. Keep decks out of `docs/`: every Markdown file there becomes a
page of the docs site.

## Large tracked binaries

Only these images are tracked on purpose:

| File | Why |
| --- | --- |
| `assets/icons/kataglyphis_app_icon.png` | Every platform's icons are rendered from it, so it stays at 1024 px |
| `images/web-app.png` | The picture of the hosted app in the README, made by `scripts/linux/web-app-screenshot.js` |
| `assets/images/two-cats.jpg` | The Photo page's example picture, 900 px, made from ANThology's `Summy&Thundy_compressed.png` |
| The pictures in `slides/spacemit-k3/` | Real pictures from the board for the slides |

- `.gitignore` leaves out media, archives, documents and model weights. Add a file the app really ships with
  `git add -f` and give it a row above.
- The hub's `large-files` gate fails on a new data file over 500 KiB. Models go to ModelANT, scenes and documents to
  AssetANT, and a lock file fetches them.
- The history was rewritten once to remove old binaries. Bring an old checkout over with the hub's
  [`git-adopt-rewritten-history.sh`](../../third_party/ANTfrastructure/docs/adopting-in-a-new-project.md#after-a-history-rewrite),
  never with `git pull`.

## Entry-script flags

`scripts/linux/lib/entry-options.sh` reads the flags of the APK, closure, toolchain, format, ESP32 and ObservANT scripts.

| Form | Meaning |
| --- | --- |
| `--flag=var` | Takes a value |
| `--flag=var:phrase` | Also refuses an empty value, as `--flag needs phrase` |
| `+--flag=var=value` | Takes no value |

The `other-fn` gets every remaining argument and returns 0 when it used it. The library does not check values and works
before the hub submodule exists. The lanes' entry points use `ci-options.sh` instead, the bundle gates
`bundle-options.sh`; both call the hub's value parser.

## Release Hygiene

Branches, `[ci <lane>]` tokens and the release itself follow the
[family's rule](../../third_party/ANTfrastructure/docs/branch-and-release-strategy.md). This repository's part:

1. Keep `appVersion` in Omni's local `lib/src/updates/update_check.dart` facade.
   Raise it with `version:` and `msix_config.msix_version` in `pubspec.yaml`, and write the CHANGELOG section.
   ANThology shares generic logic; app tests fake fetches. Native About retries errors on revisits. It follows the
   selected checker's saved opt-out. An older app offers the new version. Browser builds never ask.
2. Build the release on `develop`: `gh workflow run release.yml --ref develop -f candidate=true`. It runs every lane, waits
   for the [GPU receipts](gpu-packages.md#gpu-receipts) and keeps the finished files
   ([how](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/docs/release-build-once.md)). `-f dry-run=true` lists the files without the
   GPU packages and keeps nothing. Neither shows what only `main` does. Run the
   Pester suites as if on `main`: `GITHUB_REF=refs/heads/main pwsh -c "Invoke-Pester scripts/windows/tests"`.
3. The owner fast-forwards `main` to that commit
   ([how](../../third_party/ANTfrastructure/docs/branch-and-release-strategy.md#merging-into-main)). `release.yml`
   publishes the candidate's files in a few minutes. Then it uploads the docs site with `/app/`. Without a green candidate of that commit it runs every lane first.

| Platform | The app | ObservANT |
| --- | --- | --- |
| Linux x64 and arm64 | DEB, AppImage, Flatpak, tarball | DEB, AppImage, Flatpak, tarball |
| Windows x64 and arm64 | MSI, MSIX with its certificate, ZIP | MSI, MSIX with its certificate, ZIP |
| Android | The arm64-v8a APK | |

The `collect:` block in `release.yml` names these files. An upload that no option names fails the release, and so does
a missing package. The block also names every file `omni-observant-update` downloads;
`scripts/linux/tests/test-release-observant-assets.sh` compares the two. No lane builds riscv64.

## CodeQL, only on request

`codeql.yml` scans the workflows and the C++ sources every week and on `main`, without a build. The scan that traces a
build takes hours and never runs in CI. Start it by hand:

| Where | Command | Languages |
| --- | --- | --- |
| Android, in the Linux image | `Invoke-LinuxLane.ps1` with `-RunCodeQL` | C, C++, Rust |
| Windows | `Build-Windows-Container.ps1 -Configurations clangcl-release -CodeQL -CodeQLDownload -CleanCodeQLDb -FreshContainer` | C++, Rust |

- Java and Kotlin are left out: CodeQL's extractor refuses this project's Kotlin plugin and stops the build.
- The native and web lanes refuse `--run-codeql true`, so nobody takes their run for a scan.
- [`.github/codeql/codeql-config.yml`](../../.github/codeql/codeql-config.yml) leaves vendored code out of the results.
  It does not shorten the scan. A reused database keeps its old scope, hence `-CleanCodeQLDb`.
- The Windows results stay in the container:
  `docker exec omniaccelerant-agentic-build pwsh -Command "Get-Content -Raw C:\ws\codeql-results\cpp.sarif"`.

## Gate strictness and the git hooks

Two hooks run CI's first gates on your machine. Enable them once per clone with
`git config core.hooksPath "$(git rev-parse --show-toplevel)/scripts/git-hooks"`. The path is absolute
because a linked worktree finds no relative hooks directory. They call the
[hub's hooks](../../third_party/ANTfrastructure/docs/adopting-in-a-new-project.md#the-git-hooks-by-reference).

| Hook | What it runs | Time on a Raspberry Pi 5 |
| --- | --- | --- |
| `pre-commit` | File size and secrets of what is staged; the PowerShell lint when a script changed | Seconds |
| `pre-push` | All lint gates, then the script suites of the native lane that need no image | About 8 minutes |

- `pre-push` checks the working tree, not the pushed commits, and says how many files are uncommitted. Give `git push`
  30 minutes on a Pi, or run it in the background.
- Without `pwsh` the PowerShell step is skipped with one line. `windows-x64.yml` then finds the problem first.
- A suite that needs the image says so in its header, `# suite-lane-only: <what it needs>`. Never add an exception to
  the runner, `scripts/linux/pre-push-checks.sh`.
