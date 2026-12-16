<div align="center">
  <a href="https://jonasheinle.de">
    <img src="https://raw.githubusercontent.com/Kataglyphis/OmniAccelerANT/develop/images/logo.svg" alt="A sprinting ant and a lightning bolt" width="200" />
  </a>

  <h1>OmniAccelerANT</h1>

  <h4>An inference engine with a Flutter/Dart frontend and a Rust/C++ backend, showcasing GStreamer capabilities enhanced with AI.</h4>
</div>

<!-- readme-badges:start -->
<table align="center">
<tr><td align="right"><b>Build</b></td><td><a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/linux-x64.yml"><img alt="Linux x64" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/linux-x64.yml?branch=develop&amp;label=Linux%20x64&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/linux-arm64.yml"><img alt="Linux arm64" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/linux-arm64.yml?branch=develop&amp;label=Linux%20arm64&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/linux-gpu-candidates.yml"><img alt="Linux GPU" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/linux-gpu-candidates.yml?branch=develop&amp;label=Linux%20GPU&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/windows-gpu-candidates.yml"><img alt="Windows GPU" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/windows-gpu-candidates.yml?branch=develop&amp;label=Windows%20GPU&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/windows-x64.yml"><img alt="Windows x64" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/windows-x64.yml?branch=develop&amp;label=Windows%20x64&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/windows-arm64.yml"><img alt="Windows arm64" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/windows-arm64.yml?branch=develop&amp;label=Windows%20arm64&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/android.yml"><img alt="Android" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/android.yml?branch=develop&amp;label=Android&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/docs.yml"><img alt="Docs" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/docs.yml?branch=develop&amp;label=Docs&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/firmware.yml"><img alt="Firmware" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/firmware.yml?branch=develop&amp;label=Firmware&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/web.yml"><img alt="Web" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/web.yml?branch=develop&amp;label=Web&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/android-kotlin.yml"><img alt="Android Kotlin" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/android-kotlin.yml?branch=develop&amp;label=Android%20Kotlin&amp;style=flat-square"></a></td></tr>
<tr><td align="right"><b>Release</b></td><td><a href="https://github.com/Kataglyphis/OmniAccelerANT/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/Kataglyphis/OmniAccelerANT?label=Latest%20release&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/on-request.yml"><img alt="On request · Android" src="https://img.shields.io/endpoint?url=https%3A%2F%2Fraw.githubusercontent.com%2FKataglyphis%2FOmniAccelerANT%2Fgh-pages%2Fbadges%2Fandroid.json&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/on-request.yml"><img alt="On request · Linux GPU" src="https://img.shields.io/endpoint?url=https%3A%2F%2Fraw.githubusercontent.com%2FKataglyphis%2FOmniAccelerANT%2Fgh-pages%2Fbadges%2Fgpu-lin.json&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/on-request.yml"><img alt="On request · Windows GPU" src="https://img.shields.io/endpoint?url=https%3A%2F%2Fraw.githubusercontent.com%2FKataglyphis%2FOmniAccelerANT%2Fgh-pages%2Fbadges%2Fgpu-win.json&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/on-request.yml"><img alt="On request · Linux arm64" src="https://img.shields.io/endpoint?url=https%3A%2F%2Fraw.githubusercontent.com%2FKataglyphis%2FOmniAccelerANT%2Fgh-pages%2Fbadges%2Flinux-arm64.json&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/on-request.yml"><img alt="On request · Web" src="https://img.shields.io/endpoint?url=https%3A%2F%2Fraw.githubusercontent.com%2FKataglyphis%2FOmniAccelerANT%2Fgh-pages%2Fbadges%2Fweb.json&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/on-request.yml"><img alt="On request · Windows arm64" src="https://img.shields.io/endpoint?url=https%3A%2F%2Fraw.githubusercontent.com%2FKataglyphis%2FOmniAccelerANT%2Fgh-pages%2Fbadges%2Fwindows-arm64.json&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/on-request.yml"><img alt="On request · Windows x64" src="https://img.shields.io/endpoint?url=https%3A%2F%2Fraw.githubusercontent.com%2FKataglyphis%2FOmniAccelerANT%2Fgh-pages%2Fbadges%2Fwindows-x64.json&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/on-request.yml"><img alt="On request" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/on-request.yml?branch=develop&amp;label=On%20request&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/release.yml"><img alt="Release" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/release.yml?branch=main&amp;label=Release&amp;style=flat-square"></a></td></tr>
<tr><td align="right"><b>Quality</b></td><td><a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/submodule-pins.yml"><img alt="Submodule pins" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/submodule-pins.yml?branch=develop&amp;label=Submodule%20pins&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/code-quality-report.yml"><img alt="Code quality" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/code-quality-report.yml?branch=develop&amp;label=Code%20quality&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/ort-license-mutations.yml"><img alt="License mutations" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/ort-license-mutations.yml?branch=develop&amp;label=License%20mutations&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/python-static.yml"><img alt="Python static" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/python-static.yml?branch=develop&amp;label=Python%20static&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/powershell-quality.yml"><img alt="PowerShell" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/powershell-quality.yml?branch=develop&amp;label=PowerShell&amp;style=flat-square"></a></td></tr>
<tr><td align="right"><b>Security</b></td><td><a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/security-audit.yml"><img alt="Security audit" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/security-audit.yml?branch=develop&amp;label=Security%20audit&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/github-code-scanning/codeql"><img alt="CodeQL" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/github-code-scanning/codeql?label=CodeQL&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/dependency-graph/auto-submission"><img alt="Dependency graph" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/dependency-graph/auto-submission?label=Dependency%20graph&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/renovate-entrypoint.yml"><img alt="Renovate" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/renovate-entrypoint.yml?branch=develop&amp;label=Renovate&amp;style=flat-square"></a></td></tr>
<tr><td align="right"><b>Tools</b></td><td><a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/gpu-receipt.yml"><img alt="GPU receipt" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/gpu-receipt.yml?branch=develop&amp;label=GPU%20receipt&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/python-refactor.yml"><img alt="Refactor preview" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/python-refactor.yml?branch=develop&amp;label=Refactor%20preview&amp;style=flat-square"></a> <a href="https://github.com/Kataglyphis/OmniAccelerANT/actions/workflows/retry-disk-refusal.yml"><img alt="Disk retry" src="https://img.shields.io/github/actions/workflow/status/Kataglyphis/OmniAccelerANT/retry-disk-refusal.yml?branch=develop&amp;label=Disk%20retry&amp;style=flat-square"></a></td></tr>
<tr><td align="right"><b>Community</b></td><td><a href="https://github.com/Kataglyphis/OmniAccelerANT"><img alt="Top language" src="https://img.shields.io/github/languages/top/Kataglyphis/OmniAccelerANT?style=flat-square"></a> <a href="https://www.youtube.com/channel/UC3LZiH4sZzzaVBCUV8knYeg"><img alt="YouTube" src="https://img.shields.io/badge/YouTube-Kataglyphis-FF0000?logo=youtube&amp;logoColor=white&amp;style=flat-square"></a> <a href="https://twitter.com/Cataglyphis_"><img alt="X" src="https://img.shields.io/badge/X-@Cataglyphis__-000000?logo=x&amp;logoColor=white&amp;style=flat-square"></a> <a href="https://www.paypal.com/donate/?hosted_button_id=BX9AVVES2P9LN"><img alt="Donate" src="https://img.shields.io/badge/Donate-PayPal-00457C?logo=paypal&amp;logoColor=white&amp;style=flat-square"></a></td></tr>
</table>
<!-- readme-badges:end -->

[**Try the app in your browser**](https://kataglyphisinferenceengine.jonasheinle.de/app/) · [Docs](https://kataglyphisinferenceengine.jonasheinle.de)

[![The OmniAccelerANT web app in the browser](https://raw.githubusercontent.com/Kataglyphis/OmniAccelerANT/develop/images/web-app.png)](https://kataglyphisinferenceengine.jonasheinle.de/app/)

A Flutter/Dart app on a Rust/C++ inference core with GStreamer camera pipelines, for Windows,
Linux, Android and the web. It is an end-to-end reference for cross-platform inference on desktop, web
and embedded devices. ObservANT is the same stack as an installable camera that spots cats.

## Highlights

- **ObservANT, installable**: a `.deb`, AppImage, flatpak, MSI or small-board bundle that streams a camera to a browser and spots cats.
- **GStreamer WebRTC livestreaming** with ready pipelines for USB and Raspberry Pi cameras, and native GTK integration on Linux.
- **ESP32-S3-EYE on-device cat detection**, its USB protocol in Rust, shown on the app's Device page.
- **AI Playground:** chat with any OpenAI-compatible endpoint or the chain GenAI. The hosted browser app runs DEIM and SmolLM2 on the visitor's device.
- **flutter_rust_bridge** between the Dart UI and the Rust core; device sessions survive language, theme and layout changes.
- **Containerized builds** in [ANTfrastructure](https://github.com/Kataglyphis/ANTfrastructure)'s images: a local run invokes the script CI invokes.

## Quick start

```bash
git clone --recurse-submodules --branch develop https://github.com/Kataglyphis/OmniAccelerANT.git
cd OmniAccelerANT
pwsh -File scripts/windows/Invoke-LinuxLane.ps1   # the native Linux lane, in the family image
```

It needs `pwsh` 7 and `nerdctl` (Rancher Desktop on Windows). The other lanes, the Windows
build and the host prerequisites: [Getting Started](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/getting-started.md). Only want
ObservANT? A release's package installs it:
[a new camera in four steps](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/observant-install.md#a-new-camera-in-four-steps).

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
| Language models: an endpoint, or on the device | [ai-playground.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/docs/source/ai-playground.md) |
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
