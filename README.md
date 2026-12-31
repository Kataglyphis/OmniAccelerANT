<div align="center">
  <a href="https://jonasheinle.de">
    <img src="https://raw.githubusercontent.com/Kataglyphis/OmniAccelerANT/develop/images/logo.svg" alt="A sprinting ant and a lightning bolt" width="200" />
  </a>

  <h1>OmniAccelerANT</h1>

  <h4>An inference engine with a Flutter/Dart frontend and a Rust/C++ backend, showcasing GStreamer capabilities enhanced with AI.</h4>
</div>

<!-- readme-badges:start -->
<table align="center">
<tr><td align="right"><b>Build</b></td><td><a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/linux-x64.yml"><img alt="Build" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/linux-x64.yml?branch=develop&amp;event=push&amp;label=Build&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/nightly.yml"><img alt="Nightly" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/nightly.yml?branch=develop&amp;label=Nightly&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/docs.yml"><img alt="Docs" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/docs.yml?branch=develop&amp;event=push&amp;label=Docs&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions"><img alt="All workflows" src="https://img.shields.io/badge/All%20workflows-lightgrey?style=flat-square"></a></td></tr>
<tr><td align="right"><b>Platforms</b></td><td><a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/linux-x64.yml"><img alt="Linux x64" src="https://img.shields.io/badge/Linux%20x64-blue?style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/on-request.yml"><img alt="Linux arm64" src="https://img.shields.io/endpoint?url=https%3A%2F%2Fraw.githubusercontent.com%2FKataglyphis%2FOmniAccelerANT%2Fgh-pages%2Fbadges%2Flinux-arm64.json&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/on-request.yml"><img alt="Windows x64" src="https://img.shields.io/endpoint?url=https%3A%2F%2Fraw.githubusercontent.com%2FKataglyphis%2FOmniAccelerANT%2Fgh-pages%2Fbadges%2Fwindows-x64.json&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/on-request.yml"><img alt="Windows arm64" src="https://img.shields.io/endpoint?url=https%3A%2F%2Fraw.githubusercontent.com%2FKataglyphis%2FOmniAccelerANT%2Fgh-pages%2Fbadges%2Fwindows-arm64.json&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/on-request.yml"><img alt="Android" src="https://img.shields.io/endpoint?url=https%3A%2F%2Fraw.githubusercontent.com%2FKataglyphis%2FOmniAccelerANT%2Fgh-pages%2Fbadges%2Fandroid.json&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/on-request.yml"><img alt="Web" src="https://img.shields.io/endpoint?url=https%3A%2F%2Fraw.githubusercontent.com%2FKataglyphis%2FOmniAccelerANT%2Fgh-pages%2Fbadges%2Fweb.json&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/on-request.yml"><img alt="Linux GPU" src="https://img.shields.io/endpoint?url=https%3A%2F%2Fraw.githubusercontent.com%2FKataglyphis%2FOmniAccelerANT%2Fgh-pages%2Fbadges%2Fgpu-lin.json&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/on-request.yml"><img alt="Windows GPU" src="https://img.shields.io/endpoint?url=https%3A%2F%2Fraw.githubusercontent.com%2FKataglyphis%2FOmniAccelerANT%2Fgh-pages%2Fbadges%2Fgpu-win.json&amp;style=flat-square"></a></td></tr>
<tr><td align="right"><b>Release</b></td><td><a href="https://github.com/Kataglyphis/OmniAccelerANT/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/Kataglyphis/OmniAccelerANT?label=Latest%20release&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/release.yml"><img alt="Release" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/release.yml?branch=main&amp;event=push&amp;label=Release&amp;style=flat-square"></a></td></tr>
<tr><td align="right"><b>Quality</b></td><td><a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/lint-gates.yml"><img alt="Lint gates" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/lint-gates.yml?branch=develop&amp;event=push&amp;label=Lint%20gates&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/code-quality-report.yml"><img alt="Code quality" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/code-quality-report.yml?branch=develop&amp;event=push&amp;label=Code%20quality&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/python-static.yml"><img alt="Python static" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/python-static.yml?branch=develop&amp;event=push&amp;label=Python%20static&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/powershell-quality.yml"><img alt="PowerShell" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/powershell-quality.yml?branch=develop&amp;event=push&amp;label=PowerShell&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/submodule-pins.yml"><img alt="Submodule pins" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/submodule-pins.yml?branch=develop&amp;event=push&amp;label=Submodule%20pins&amp;style=flat-square"></a></td></tr>
<tr><td align="right"><b>Security</b></td><td><a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/security-audit.yml"><img alt="Security audit" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/security-audit.yml?branch=develop&amp;event=push&amp;label=Security%20audit&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/codeql.yml"><img alt="CodeQL" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/codeql.yml?branch=develop&amp;label=CodeQL&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/renovate-entrypoint.yml"><img alt="Renovate" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/renovate-entrypoint.yml?branch=develop&amp;event=push&amp;label=Renovate&amp;style=flat-square"></a></td></tr>
<tr><td align="right"><b>Community</b></td><td><a href="https://github.com/Kataglyphis/OmniAccelerANT"><img alt="Top language" src="https://img.shields.io/github/languages/top/Kataglyphis/OmniAccelerANT?style=flat-square"></a> <a href="https://www.youtube.com/channel/UC3LZiH4sZzzaVBCUV8knYeg"><img alt="YouTube" src="https://img.shields.io/badge/YouTube-Kataglyphis-FF0000?logo=youtube&amp;logoColor=white&amp;style=flat-square"></a> <a href="https://twitter.com/Cataglyphis_"><img alt="X" src="https://img.shields.io/badge/X-@Cataglyphis__-000000?logo=x&amp;logoColor=white&amp;style=flat-square"></a> <a href="https://www.paypal.com/donate/?hosted_button_id=BX9AVVES2P9LN"><img alt="Donate" src="https://img.shields.io/badge/Donate-PayPal-00457C?logo=paypal&amp;logoColor=white&amp;style=flat-square"></a></td></tr>
</table>
<!-- readme-badges:end -->

- [🟢 Stable demo: the latest release](https://kataglyphisinferenceengine.jonasheinle.de/app/)
- [🤘 Develop demo, pure YOLO: bleeding edge, more features, less stable](https://kataglyphisinferenceengine.jonasheinle.de/develop/app/)
- [📖 Docs](https://kataglyphisinferenceengine.jonasheinle.de)

[![The OmniAccelerANT web app in the browser, with boxes around the cats in a photo](https://raw.githubusercontent.com/Kataglyphis/OmniAccelerANT/develop/images/web-app.png)](https://kataglyphisinferenceengine.jonasheinle.de/app/)

A Flutter/Dart app on a Rust/C++ inference core with GStreamer camera pipelines, for Windows, Linux, Android and the web. It is an
end-to-end reference for inference on desktop, web and embedded devices. ObservANT is the same stack as an installable camera that spots cats.

## Highlights

| Hardware | Runs | Inference on | Status |
| --- | --- | --- | --- |
| PC, x64 and arm64 (Linux, Windows) | App, ObservANT | CPU | ✅ Released |
| NVIDIA GPU, x64 | App | CUDA | ✅ Released, run on an RTX 2080 |
| AMD GPU, x64 | App | MIGraphX (Linux), DirectML (Windows) | ✅ Released, run on an RX 9070 XT |
| Snapdragon X, arm64 (Windows) | App, ObservANT | NPU (QNN), DirectML | 🟡 Runs, comes with 2.5.0 |
| Browser, Safari on macOS and iOS too | App | WebGPU, WASM | ✅ Live, in Safari only the CPU is tested |
| Android 14 or newer, arm64 | App | CPU | 🟡 Released, some features missing |
| Raspberry Pi 3, 4, 5 | ObservANT | CPU | ✅ Released |
| SpacemiT K3 (riscv64) | ObservANT | CPU | 🟡 Runs, package built on the board |
| ESP32-S3-EYE | Cat detection firmware | Its own chip | 🟡 Runs, built from source |
| Hailo | ObservANT | NPU | 🔬 Planned |

Feature by feature: the [support matrix](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/support-matrix.md).

- **ObservANT, installable**: a `.deb`, AppImage, flatpak, MSI or small-board bundle that streams a camera to a browser and spots cats.
- **GStreamer WebRTC livestreaming** with ready pipelines for USB and Raspberry Pi cameras, and native GTK integration on Linux.
- **ESP32-S3-EYE on-device cat detection**, its USB protocol in Rust, shown on the app's Devices page.
- **The Assistant:** chat with an endpoint or a model on the device. On Linux and Windows it also answers from your own files.
- **flutter_rust_bridge** between the Dart UI and the Rust core; device sessions survive language, theme and layout changes.
- **Containerized builds** in [ANTfrastructure](https://github.com/Kataglyphis/ANTfrastructure)'s images: a local run invokes the script CI invokes.

## Quick start

```bash
git clone --recurse-submodules --branch develop https://github.com/Kataglyphis/OmniAccelerANT.git
cd OmniAccelerANT
pwsh -File scripts/windows/Invoke-LinuxLane.ps1   # the native Linux lane, in the family image
```

It needs `pwsh` 7 and `nerdctl` (Rancher Desktop on Windows). Only want ObservANT? A release's package installs it:
[a new camera in four steps](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/observant-install.md#a-new-camera-in-four-steps).
The other lanes, the Windows build: [Getting Started](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/getting-started.md).

## Documentation

| Topic | Read |
| --- | --- |
| What it is, the layout, literature | [overview.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/overview.md) |
| Prerequisites, clone, first run | [getting-started.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/getting-started.md) |
| A release's packages, the GPU variants | [install.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/install.md) |
| What runs where, and its test | [support-matrix.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/support-matrix.md) |
| Containers, Android, Raspberry Pi, web | [platforms.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/platforms.md) |
| Windows builds, installers, the CI lanes | [windows-builds.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/windows-builds.md) |
| ObservANT in one minute | [camera-streaming.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/camera-streaming.md) |
| ObservANT: cameras, detection, the web pages | [observant.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/observant.md) |
| Installing and updating ObservANT | [observant-install.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/observant-install.md) |
| Arrival messages, Home Assistant | [observant-alerts.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/observant-alerts.md) |
| Building and testing its packages | [observant-packaging.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/observant-packaging.md) |
| ObservANT as a Windows service | [observant-windows.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/observant-windows.md) |
| The WebRTC pipelines | [camera-webrtc.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/camera-webrtc.md) |
| The local webcam, without WebRTC | [camera-native.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/camera-native.md) |
| Benchmarks, and how CI tracks them | [camera-performance.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/camera-performance.md) |
| The SpacemiT K3's two benchmarks, with data | [k3-benchmarks.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/k3-benchmarks.md) |
| Language models: an endpoint, or on the device | [ai-playground.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/ai-playground.md) |
| Asking your own files | [own-files.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/own-files.md) |
| The web app in Safari: what runs, what was tested | [safari.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/safari.md) |
| The browser app: local inference, hosting, tests | [browser-port.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/browser-port.md) |
| ESP32-S3 companion and camera firmware | [esp32.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/esp32.md) |
| What each test proves, and the known gaps | [testing.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/testing.md) |
| Every workflow, and which lane runs which test | [ci-lanes.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/ci-lanes.md) |
| Gates, docs, releases, git hooks | [project-operations.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/project-operations.md) |
| The Linux, web and Android lanes on your machine | [linux-lanes.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/linux-lanes.md) |
| Building and serving the web app | [web-build.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/web-build.md) |
| GPU packages and their receipts | [gpu-packages.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/gpu-packages.md) |
| Licence texts in the packages | [licences.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/licences.md) |
| Dependency and bridge updates | [upgrade-guide.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/upgrade-guide.md) |
| Every shipped component | [third-party-components.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/third-party-components.md) |
| Quality reports, Ruff, ty, PowerShell checks | [quality tooling](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/docs/code-quality-tooling.md) |
| Rules for agents and contributors | [AGENTS.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/AGENTS.md) |
| Known work | [BACKLOG.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/BACKLOG.md) |
| Changes | [CHANGELOG.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/CHANGELOG.md) |

## Contributing and contact

OmniAccelerANT is one of the [Kataglyphis repositories](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/docs/repository-family.md),
which share one way to contribute and one contact. Licence: MIT, see [LICENSE](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/LICENSE).
