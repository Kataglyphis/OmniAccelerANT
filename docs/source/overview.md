# Overview

OmniAccelerANT is a Flutter frontend over native Rust/C++ inference and GStreamer media pipelines.

## Architecture at a Glance

- **Frontend:** Flutter/Dart app
- **Native core:** Rust/C++ components exposed via `flutter_rust_bridge`
- **Media stack:** GStreamer pipelines for camera ingest and WebRTC transport
- **Targets:** Linux, Windows, Android, Web, and embedded Linux variants
- **ObservANT:** a `.deb`, AppImage, flatpak or Windows MSI that streams a camera to any browser
  and spots cats with a detection model. It logs their visits, keeps a picture and a 10 s video of each
  arrival, and posts them to a webhook such as Home Assistant's. Its web page has a Settings page
  that turns the picture, sets how sure detection must be and renames the camera while it runs.
  It runs on x64 PCs, the Raspberry Pi 3, 4 and 5, and the SpacemiT X100 (riscv64).

## The app's pages

| Entry | Page | Address | Where |
| --- | --- | --- | --- |
| Camera | Live | `/stream` | everywhere |
| Camera | Photo | `/imageDetection` | everywhere but on the page ObservANT serves |
| Camera | Settings | `/cameraSettings` | the web build and the page ObservANT serves, not the public site |
| Assistant | Chat | `/aiPlayground` | everywhere but on the page ObservANT serves |
| Assistant | Agent | `/aiPlayground` | Linux, Windows, the web ([agent mode](ai-playground.md#agent-mode)) |
| Assistant | Files | `/aiPlayground` | Linux, Windows ([your own files](own-files.md)) |
| Assistant | Dictation | `/speechToText` | Linux |
| Devices | | `/device` | Linux, Windows, the web build and the public site |
| Profiling | | `/profiling` | debug and profile builds, but not on the page ObservANT serves |
| About me | | `/aboutMe` | everywhere |

## Repository Structure

| Path | Purpose |
|------|---------|
| `lib/` | Flutter/Dart application code |
| `android/`, `linux/`, `windows/`, `web/` | Platform integration layers (`ios/` and `macos/` hold only generated plugin registrants — neither is a target) |
| `scripts/` | Build, tooling, and documentation automation |
| `docs/source/` | Human-authored guide pages included in generated docs |
| `.docs-markdown/html/`, `doc/api/` | The generated site and its API reference: `scripts/linux/generate-docs.sh` runs the SDK's `dart doc`, `Build-Windows.ps1` a pub-activated `dartdoc` (see [Getting Started](getting-started.md#6-build-api-docs)) |
| `packages/kataglyphis_native_inference` | Flutter plugin (Android, Linux, Windows) that bridges native textures (and GStreamer on Android) to Dart; it links no inference library. Plain files and a `pubspec.yaml` path dependency, not a submodule |
| `third_party/OxidANT` | Rust core (`oxidant` crate), bridged into `lib/src/rust/` by `flutter_rust_bridge` |
| `third_party/ANTfrastructure` | Shared build images, container actions, and CI helpers |
| `third_party/ANThology` | Shared Flutter/Dart code (`anthology` package), a path dependency in `pubspec.yaml` |

## Desktop C++ integration

Live webcam inference runs in Rust. The desktop plugins carry no AccelerANTgine demo method;
`test/plugin_channel_test.dart` holds that. The channel's methods, per platform, are the table
`kNativeInferenceMethods` in the plugin package.

## Core Design Goals

1. **Cross-platform parity** where practical, across desktop, web and embedded targets.
2. **Fast iteration**: scriptable local workflows, containerized environments.
3. **Clear API boundaries** between UI and inference logic.
4. **Operational transparency**: documented platform and streaming workflows.

## Feature Status

What each target and accelerator can do, feature by feature, with the test or backlog row behind every cell:
[Support Matrix](support-matrix.md). ObservANT runs on x64 PCs, the Raspberry Pi 3, 4 and 5 and the SpacemiT X100
(riscv64); no lane builds the Flutter app for riscv64.

## Where to Continue

Set up a machine with [Getting Started](getting-started.md); every other guide is in the
[README's table](../../README.md#documentation).

## Literature

Tutorials, documentation and resources (from the README, 2026-10-19):

### Multimedia
- [GStreamer](https://gstreamer.freedesktop.org/)

### Rust
- [GStreamer-rs tutorial](https://gstreamer.freedesktop.org/documentation/rswebrtc/index.html?gi-language=c)
- [gst-plugins-rs](https://github.com/GStreamer/gst-plugins-rs)
- [GStreamer WebRTC](https://github.com/GStreamer/gst-plugins-rs/tree/main/net/webrtc)

### Raspberry Pi
- [GStreamer on Raspberry Pi](https://www.raspberrypi.com/documentation/computers/camera_software.html)
- [libcamera](https://libcamera.org/)
- [libcamera on Raspberry Pi](https://github.com/raspberrypi/libcamera)

### CMake/C++
- [clang-cl](https://clang.llvm.org/docs/MSVCCompatibility.html)

### Flutter/Dart
- [Linux Native Textures](https://github.com/flutter/flutter/blob/master/examples/texture/lib/main.dart)
- [flutter_rust_bridge](https://cjycode.com/flutter_rust_bridge/)
- [Flutter on RISCV](https://github.com/ardera/flutter-ci/)

### Protocols
- [WebRTC](https://webrtc.org/?hl=de)

### Tooling
- [ripgrep](https://github.com/BurntSushi/ripgrep) (`rg`), the search tool for this tree
- [tmux](https://github.com/tmux/tmux/wiki)
- [zellij](https://zellij.dev/)
- [psmux](https://github.com/marlocarlo/psmux)

### Android
- [Gstreamer+flutter+android](https://github.com/hpdragon1618/flutter_gstreamer_player)
