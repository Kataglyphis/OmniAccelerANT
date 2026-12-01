<div align="center">
  <a href="https://jonasheinle.de">
    <img src="https://raw.githubusercontent.com/Kataglyphis/OmniAccelerANT/develop/images/logo.svg" alt="OmniAccelerANT logo: a sprinting ant and a lightning bolt" width="200" />
  </a>

  <h1>OmniAccelerANT</h1>

  <h4>An inference engine with a Flutter/Dart frontend and a Rust/C++ backend, showcasing GStreamer capabilities enhanced with AI.</h4>
</div>

<!-- readme-badges:start -->
<table align="center">
<tr><td align="right"><b>Build</b></td><td><a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/linux-x64.yml"><img alt="Linux x64" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/linux-x64.yml?branch=develop&amp;label=Linux%20x64&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/linux-arm64.yml"><img alt="Linux arm64" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/linux-arm64.yml?branch=develop&amp;label=Linux%20arm64&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/linux-gpu-candidates.yml"><img alt="Linux GPU" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/linux-gpu-candidates.yml?branch=develop&amp;label=Linux%20GPU&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/windows-gpu-candidates.yml"><img alt="Windows GPU" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/windows-gpu-candidates.yml?branch=develop&amp;label=Windows%20GPU&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/windows-x64.yml"><img alt="Windows x64" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/windows-x64.yml?branch=develop&amp;label=Windows%20x64&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/windows-arm64.yml"><img alt="Windows arm64" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/windows-arm64.yml?branch=develop&amp;label=Windows%20arm64&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/android.yml"><img alt="Android" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/android.yml?branch=develop&amp;label=Android&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/docs.yml"><img alt="Docs" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/docs.yml?branch=develop&amp;label=Docs&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/web.yml"><img alt="Web" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/web.yml?branch=develop&amp;label=Web&amp;style=flat-square"></a></td></tr>
<tr><td align="right"><b>Release</b></td><td><a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/on-request.yml"><img alt="On request" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/on-request.yml?branch=develop&amp;label=On%20request&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/release.yml"><img alt="Release" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/release.yml?branch=main&amp;label=Release&amp;style=flat-square"></a></td></tr>
<tr><td align="right"><b>Quality</b></td><td><a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/submodule-pins.yml"><img alt="Submodule pins" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/submodule-pins.yml?branch=develop&amp;label=Submodule%20pins&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/code-quality-report.yml"><img alt="Code quality" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/code-quality-report.yml?branch=develop&amp;label=Code%20quality&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/ort-license-mutations.yml"><img alt="License mutations" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/ort-license-mutations.yml?branch=develop&amp;label=License%20mutations&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/python-static.yml"><img alt="Python static" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/python-static.yml?branch=develop&amp;label=Python%20static&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/powershell-quality.yml"><img alt="PowerShell" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/powershell-quality.yml?branch=develop&amp;label=PowerShell&amp;style=flat-square"></a></td></tr>
<tr><td align="right"><b>Security</b></td><td><a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/security-audit.yml"><img alt="Security audit" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/security-audit.yml?branch=develop&amp;label=Security%20audit&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/github-code-scanning/codeql"><img alt="CodeQL" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/github-code-scanning/codeql?label=CodeQL&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/dependency-graph/auto-submission"><img alt="Dependency graph" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/dependency-graph/auto-submission?label=Dependency%20graph&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/renovate-entrypoint.yml"><img alt="Renovate" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/renovate-entrypoint.yml?branch=develop&amp;label=Renovate&amp;style=flat-square"></a></td></tr>
<tr><td align="right"><b>Tools</b></td><td><a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/gpu-receipt.yml"><img alt="GPU receipt" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/gpu-receipt.yml?branch=develop&amp;label=GPU%20receipt&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/python-refactor.yml"><img alt="Refactor preview" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/python-refactor.yml?branch=develop&amp;label=Refactor%20preview&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/retry-disk-refusal.yml"><img alt="Disk retry" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/retry-disk-refusal.yml?branch=develop&amp;label=Disk%20retry&amp;style=flat-square"></a></td></tr>
<tr><td align="right"><b>Community</b></td><td><a href="https://github.com/Kataglyphis/OmniAccelerANT"><img alt="Top language" src="https://img.shields.io/github/languages/top/Kataglyphis/OmniAccelerANT?style=flat-square"></a> <a href="https://www.youtube.com/channel/UC3LZiH4sZzzaVBCUV8knYeg"><img alt="YouTube" src="https://img.shields.io/badge/YouTube-Kataglyphis-FF0000?logo=youtube&amp;logoColor=white&amp;style=flat-square"></a> <a href="https://twitter.com/Cataglyphis_"><img alt="X" src="https://img.shields.io/badge/X-@Cataglyphis__-000000?logo=x&amp;logoColor=white&amp;style=flat-square"></a> <a href="https://www.paypal.com/donate/?hosted_button_id=BX9AVVES2P9LN"><img alt="Donate" src="https://img.shields.io/badge/Donate-PayPal-00457C?logo=paypal&amp;logoColor=white&amp;style=flat-square"></a></td></tr>
</table>
<!-- readme-badges:end -->

[**Try the app in your browser**](https://kataglyphisinferenceengine.jonasheinle.de/app/) · [Docs](https://kataglyphisinferenceengine.jonasheinle.de)

[![The OmniAccelerANT web app in the browser](images/web-app.png)](https://kataglyphisinferenceengine.jonasheinle.de/app/)

A Flutter/Dart app on a Rust/C++ inference core with GStreamer camera pipelines, for Windows,
Linux, Android and the web: an end-to-end reference for cross-platform inference on desktop, web
and embedded devices. ObservANT is the same stack as an installable camera that spots cats.

Dependency updates: run `bash scripts/linux/renovate-local.sh` to report, `--apply --dry-run` to plan,
and `--apply` to update. A real apply initializes a missing pinned hub and follows direct
submodules' remote default branches. The Windows wrapper forwards exact submodule selections when supported by the pinned hub. CI checks the wrapper and config; see
[the shared Renovate guide](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/docs/dependency-updates.md).
Both platforms use ANTfrastructure's locked uv project for CMake formatting.

Android CI checks launcher resources before building and verifies the project's MIT text in
the APK. The Linux package, MSI and MSIX builders check that text in their completed packages; see
[project operations](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/project-operations.md#package-license-and-launcher-checks).
Linux and Windows packages also carry the ONNX Runtime license and notices from their matching image wheel.
Every package ships the [third-party component list](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/third-party-components.md) with its license texts.

## Highlights

- **An installable ObservANT**: a `.deb`, AppImage, flatpak or Windows MSI that streams a camera to any browser and spots cats. The Flatpak packager verifies the committed app and nonempty bundle.
- **A small-board ObservANT bundle** whose producer build reuses [OxidANT's container helper](https://github.com/Kataglyphis/OxidANT/blob/develop/scripts/linux/observant/lib/producer-container.sh).
- **GStreamer WebRTC livestreaming** with ready-to-use pipelines for USB and Raspberry Pi cameras.
- **GStreamer native GTK integration**, for writing Linux AI inference apps.
- **ESP32-S3-EYE on-device cat detection**, its USB protocol in Rust, shown on the app's Device page.
- **AI Playground:** chat with a language model through any OpenAI-compatible endpoint, or locally on the chain GenAI where it is installed (the build image; no app package carries it yet).
- **The hosted browser app** runs DEIM detection and SmolLM2 locally on the visitor's device.
- **flutter_rust_bridge** as the API boundary between the Dart UI and the Rust core.
- **Retained device sessions:** language, theme and layout changes preserve routed page state.
- **Containerized builds** in [ANTfrastructure](https://github.com/Kataglyphis/ANTfrastructure)'s images: a local run invokes the script CI invokes; all five Linux entry points and the two bundle checks reuse its CLI value parser.

## GPU package candidates

On request, the [Linux](https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/linux-gpu-candidates.yml)
and [Windows](https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/windows-gpu-candidates.yml)
workflows build unverified NVIDIA and AMD x64 packages (none for Linux arm64 NVIDIA); a run's **Artifacts** hold them.
Their hosted checks run the CPU only. A release takes a GPU package only with a hardware receipt; none exists yet, so no release is cut.
Formats and checks: [project operations](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/project-operations.md);
NVIDIA host runtime versions: the hub's [accelerator images](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/docs/linux-accelerator-images.md).

## Quick start

```bash
git clone --recurse-submodules --branch develop https://github.com/Kataglyphis/OmniAccelerANT.git
cd OmniAccelerANT
pwsh -File scripts/windows/Invoke-LinuxLane.ps1   # the native Linux lane, in the family image
```

It needs `pwsh` 7 and `nerdctl` (Rancher Desktop on Windows). The other lanes, the Windows
build and the host prerequisites: [Getting Started](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/getting-started.md). Only want
ObservANT? A release's package installs it:
[a new camera in five steps](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/camera-streaming.md#installing-it).

## Documentation

| Topic | Read |
| --- | --- |
| What it is, literature; what runs on which target and accelerator, with the test behind each cell | [docs/source/overview.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/overview.md), [docs/source/support-matrix.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/support-matrix.md) |
| Installing and first start: Linux packages, MSI, MSIX and its test certificate, GPU variants | [docs/source/install.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/install.md) |
| Prerequisites, the lanes, the API docs | [docs/source/getting-started.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/getting-started.md) |
| Container source selection, Windows and ARM64 bundle checks, Android, Raspberry Pi and web builds | [docs/source/platforms.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/platforms.md#tar-pipe-inbound-exclusions) |
| ObservANT, the Rust webcam path and the WebRTC pipelines | [docs/source/camera-streaming.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/camera-streaming.md) |
| The AI Playground: language models, endpoints, the local GenAI | [docs/source/ai-playground.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/ai-playground.md) |
| ESP32-S3 companion, camera and shared host toolchain | [docs/source/esp32.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/esp32.md) |
| What each test proves, including shared Windows PE fixtures | [docs/source/testing.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/testing.md) |
| Gates, releases, local lanes, dependency upgrades | [docs/source/project-operations.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/project-operations.md) |
| CI quality reports, Ruff/ty, PowerShell syntax checks and refactor previews | [Shared quality tooling](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/docs/code-quality-tooling.md) |
| Dependency and bridge updates | [docs/source/upgrade-guide.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/upgrade-guide.md) |
| The other READMEs in the tree | [docs/source/readmes.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/readmes.md) |
| Rules for agents and contributors | [AGENTS.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/AGENTS.md) |
| Known work | [BACKLOG.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/BACKLOG.md) |
| Changes | [CHANGELOG.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/CHANGELOG.md) |

## Contributing and contact

OmniAccelerANT is one of the [Kataglyphis repositories](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/docs/repository-family.md),
which share one way to contribute and one contact. Licence: MIT, see [LICENSE](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/LICENSE).
