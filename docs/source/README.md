<h1 align="center">
  OmniAccelerANT Docs
</h1>

<p align="center">
  The guides for the Kataglyphis inference stack: Flutter, Rust/C++ and GStreamer.
</p>

---

## Documentation Map

| Topic | Description |
|-------|-------------|
| [Overview](overview.md) | ObservANT, targets, the repository's structure and design goals, feature status per platform, literature. |
| [Getting Started](getting-started.md) | Prerequisites, clone, the lanes CI runs, run commands. |
| [Install and Run](install.md) | Installing a release's .deb, AppImage, flatpak, tarball, MSI or MSIX, the MSIX test certificate, the camera, the AI page's model, the GPU variants. |
| [Platforms](platforms.md) | Container, Windows, Raspberry Pi and Web builds. |
| [Camera Streaming](camera-streaming.md) | The ObservANT in one minute, the detection model and the camera pages below. |
| [The ObservANT package](observant.md) | The installable ObservANT: packages, endpoints, arrival picture and video, [Home Assistant](observant.md#home-assistant) notifications and statistics, its tests. |
| [The Windows ObservANT](observant-windows.md) | The Windows twin of the board service. |
| [WebRTC pipelines](camera-webrtc.md) | The GStreamer WebRTC pipelines and the native cat detection stream. |
| [Rust webcam inference](camera-native.md) | The local webcam, ONNX and texture pipeline, the knt ABI and relocatable Linux bundles. |
| [Measuring performance](camera-performance.md) | Where the benchmarks live and how CI tracks them. |
| [Browser Port](browser-port.md) | The planned browser app at `/app/` of this site: the inventory of functions, local inference on ONNX Runtime Web, hosting, tests. |
| [ESP32-S3 Companion & Camera](esp32.md) | The two firmware variants (Rust companion; ESP32-S3-EYE camera + ESP-DL), the shared USB-serial protocol (`Detection` and `CameraDetection`), the desktop-only Rust bridge, the Device page, the hardware probe, the on-device cat detection. |
| [Testing](testing.md) | What each kind of test proves (unit, property, fuzz, integration, end-to-end, performance), what the app's Dart suite checks, the rules that keep a green run honest, how to run them, the known gaps. |
| [What CI Runs](ci-lanes.md) | Every workflow and when it runs, the security, Python, PowerShell and quality lanes, the Windows lanes in CI. |
| [Readmes](readmes.md) | Links to the key README files in this repository. |
| [Third-party Components](third-party-components.md) | Every open-source component the packages ship, with its license and source; generated. |
| [Project Operations](project-operations.md) | Tests, contribution process, repository hygiene, upgrade notes. |
| [Upgrade Guide](upgrade-guide.md) | Dependency and bridge updates. |

Update the docs in the same pull request as a change to behaviour or setup.
