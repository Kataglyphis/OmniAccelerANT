# OmniAccelerANT documentation

The guides for OmniAccelerANT: a Flutter/Dart app over a Rust/C++ inference core, with GStreamer camera
pipelines, for Windows, Linux, Android and the web. New here? Read [Overview](source/overview.md), then
[Getting Started](source/getting-started.md).

## Guides

| Guide | What it covers |
| --- | --- |
| [Overview](source/overview.md) | Architecture, repository layout, design goals, literature |
| [Support Matrix](source/support-matrix.md) | What each target and accelerator can do, with the test behind each cell |
| [Getting Started](source/getting-started.md) | Prerequisites, clone, the lanes CI runs, first run |
| [Install and Run](source/install.md) | A release's packages, the MSIX test certificate, the camera, the AI page's model, the GPU variants |
| [Platforms](source/platforms.md) | Container, Windows, Android, Raspberry Pi and web builds and their pitfalls |
| [Camera Streaming](source/camera-streaming.md) | ObservANT in one minute, the detection model, the camera pages |
| [The ObservANT Package](source/observant.md) | The installable ObservANT: packages, endpoints, notifications, statistics, tests |
| [The Windows ObservANT](source/observant-windows.md) | The Windows twin of the board service |
| [WebRTC Pipelines](source/camera-webrtc.md) | The GStreamer WebRTC pipelines and the native cat detection stream |
| [Rust Webcam Inference](source/camera-native.md) | The local webcam, ONNX and texture pipeline, the knt ABI, relocatable Linux bundles |
| [Measuring Performance](source/camera-performance.md) | Where the benchmarks live and how CI tracks them |
| [AI Playground](source/ai-playground.md) | Chat with an endpoint on every platform, or the chain GenAI on Linux and Windows |
| [Browser Port](source/browser-port.md) | The browser app at `/app/`: its functions, local inference on ONNX Runtime Web, hosting, tests |
| [ESP32-S3 Companion & Camera](source/esp32.md) | The two firmware variants, the shared USB-serial protocol, the Device page |
| [Testing](source/testing.md) | What each test proves, the rules that keep a green run honest, the known gaps |
| [What CI Runs](source/ci-lanes.md) | Every workflow, when it runs, which lane runs which test |
| [Project Operations](source/project-operations.md) | Gates, releases, local lanes, contribution checklist |
| [Upgrade Guide](source/upgrade-guide.md) | Dependency and bridge updates |
| [Third-party Components](source/third-party-components.md) | Every open-source component the packages ship, with its licence; generated |

## Other READMEs

- [kataglyphis_native_inference](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/packages/kataglyphis_native_inference/README.md), the C++ plugin
- [Cargokit](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/rust_builder/cargokit/README), vendored with local patches ([Platforms](source/platforms.md))
- [ESP32-S3-EYE Rust protocol](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/firmware/esp32-s3-eye/rust_protocol/README.md)
- [ESP32-S3 hardware probe](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/firmware/esp32-s3-probe/README.md)

Rules and commands for agents and contributors: [AGENTS.md](https://github.com/Kataglyphis/OmniAccelerANT/blob/develop/AGENTS.md).
