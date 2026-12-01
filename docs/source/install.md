# Install and Run

How to install the OmniAccelerANT app from a [release](https://github.com/Kataglyphis/OmniAccelerANT/releases),
start it the first time, and get the camera and the AI page going. Only want the camera server?
That is ObservANT: [a new camera in five steps](camera-streaming.md#installing-it). Building the app
yourself: [Getting Started](getting-started.md).

Every release carries a `SHA256SUMS`. Check a download before installing it:

```bash
sha256sum --ignore-missing -c SHA256SUMS
```

## Which file

`<version>` is the release's version, e.g. `2.2.1`.

| System | File | Installs to |
| --- | --- | --- |
| Debian, Ubuntu (x64, arm64) | `omni-accelerant_<version>_amd64.deb`, `_arm64.deb` | `/opt/omni-accelerant`, command `omni-accelerant` |
| Any Linux desktop | `omni-accelerant-<version>-x86_64.AppImage`, `-aarch64.AppImage` | nowhere; runs from the file |
| Any Linux with flatpak | `omni-accelerant-<version>-x86_64.flatpak`, `-aarch64.flatpak` | app id `org.kataglyphis.omni-accelerant` |
| Any Linux, unpacked | `omni-accelerant-<version>-linux-x64.tar.gz`, `-linux-arm64.tar.gz` | where you unpack it |
| Windows (x64, arm64) | `omni-accelerant-<version>-windows-x64.msi`, `-windows-arm64.msi` | `C:\Program Files\OmniAccelerANT`, per machine |
| Windows 10 1809+ (x64, arm64) | `omni-accelerant-<version>-windows-x64.msix` + `-testcert.cer` | the Windows app store folder |
| Windows, portable | `omni-accelerant-<version>-windows-x64.zip`, `-windows-arm64.zip` | where you unpack it |

Every package carries its whole runtime: GStreamer, ONNX Runtime, ONNX Runtime GenAI and the detection model.
Nothing else needs installing; the `.deb` pulls only GTK 3 and the GL libraries through apt.

## Linux

```bash
# .deb
sudo apt install ./omni-accelerant_<version>_amd64.deb
omni-accelerant                       # or the app's entry in the desktop menu

# AppImage; without FUSE, start it with APPIMAGE_EXTRACT_AND_RUN=1
chmod +x omni-accelerant-<version>-x86_64.AppImage
./omni-accelerant-<version>-x86_64.AppImage

# flatpak; needs the org.freedesktop.Platform 26.08 runtime, from Flathub
flatpak install --user ./omni-accelerant-<version>-x86_64.flatpak
flatpak run org.kataglyphis.omni-accelerant

# tarball
tar xzf omni-accelerant-<version>-linux-x64.tar.gz
./omni_accelerant-bundle/omni_accelerant
```

The `.deb` is removed through apt and the flatpak through flatpak, each by the package name or app id
above. The flatpak gets `--device=all`, because flatpak has no camera-only permission and the Stream
page opens `/dev/video*`.

## Windows

**MSI.** Double-click it, or `msiexec /i omni-accelerant-<version>-windows-x64.msi`. It needs
administrator rights, installs per machine and adds *OmniAccelerANT* to the Start menu. The MSI is not
code-signed, so SmartScreen may ask first (*More info* → *Run anyway*).

**MSIX and its test certificate.** The MSIX is signed with a self-signed certificate made for that one
build; its public half is the `-testcert.cer` beside it in the release. Windows installs the MSIX only
once that certificate is trusted. From an **elevated** PowerShell:

```powershell
Import-Certificate -FilePath .\omni-accelerant-<version>-windows-x64-testcert.cer `
  -CertStoreLocation Cert:\LocalMachine\TrustedPeople
Add-AppxPackage -Path .\omni-accelerant-<version>-windows-x64.msix
```

Each release has its own certificate: import the `.cer` of the release you install. `0x800B0109` means
the certificate is not in `LocalMachine\TrustedPeople`; more failures:
[ANTfrastructure's certificate notes](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/windows/scripts/certificates/README.md).
Start it from the Start menu. Both installers are removed under *Settings* → *Apps*; the MSIX's
identity is `Kataglyphis.OmniAccelerANT`.

The MSI and the MSIX are separate installs of the same app; one of them is enough. The Windows lanes
install both on x64 and arm64, start each from Program Files or its app entry and remove it again (`scripts/windows/Test-OmniAccelerANTInstallers.ps1`).

## Check that it runs

`--onnx-check` runs the bundled detection model once on a synthetic frame and exits 0 on success:

```bash
omni-accelerant --onnx-check
# ONNX model inference succeeded (<n> detections); GPU placement was not checked.
```

```powershell
(Start-Process -Wait -PassThru "$env:ProgramFiles\OmniAccelerANT\omni_accelerant.exe" '--onnx-check').ExitCode
```

## The camera

Open **Stream** (Linux and Windows). Pick **Webcam**, press the refresh button to list the cameras,
choose one and press **Start**; **Test pattern** runs the same detector without a camera. Boxes come
from the bundled model; the class picker starts on *person*, and **ONNX model path** stays empty for the
bundled model.

- **Linux:** a V4L2 camera at `/dev/video*` that your user may open. The desktop session normally may;
  otherwise add the user to the `video` group.
- **Windows:** *Settings* → *Privacy & security* → *Camera* must allow camera access. The MSI's app
  counts as a desktop app (*Let desktop apps access your camera*); the MSIX asks for the `webcam`
  capability and is listed by name.
- **No camera found** means the listing came back empty; the page then switches to the test pattern.

## The AI page

The **AI** page answers from one of two sources:

- **Endpoint:** an OpenAI-compatible server. The default is `http://127.0.0.1:18200` with the model
  `smollm2_135m_instruct-cpu`; enter another server's base URL (without `/v1`), model and API key. The
  key is never saved.
- **Local model** (Linux, Windows): a GenAI model directory, run inside the app. The packages ship the
  runtime but no language model. Download ModelANT's
  [`smollm2_135m_instruct-cpu.tar.xz`](https://github.com/Kataglyphis/ModelANT/releases/download/smollm2_135m_instruct-v1/smollm2_135m_instruct-cpu.tar.xz),
  check its SHA-256 against `b3853a1cd5c0af0d604fdae0b3d495a2f3d4ec7ab0653704b4e6b896d5a27f8f`
  (OxidANT's `resources/models/llm.lock`), unpack it and enter the folder that holds
  `genai_config.json` as **GenAI model directory**. Keep **Execution provider** on CPU: the packaged
  GenAI is proven on the CPU only. An in-app download from that lock replaces this step (BACKLOG
  TP-W2.2).

Details: [AI Playground](ai-playground.md).

## GPU variants

The packages above run inference on the CPU. GPU variants are separate, opt-in downloads, x64 only:

| Vendor | Linux | Windows |
| --- | --- | --- |
| NVIDIA | CUDA: `omni-accelerant-nvidia_<version>_amd64.deb`, `omni-accelerant-nvidia-<version>-x86_64.AppImage`, `omni-accelerant-nvidia-linux-x64.tar.gz` | CUDA: `omni-accelerant-<version>-windows-x64-nvidia.msi`, `.msix` |
| AMD | MIGraphX: the same names with `-amd` | DirectML: the same names with `-amd` |

- **They are unverified, and no release carries them yet.** CI builds them on request
  (`linux-gpu-candidates.yml`, `windows-gpu-candidates.yml`) as workflow artifacts named
  `unverified-omni-…`, and proves only their CPU path. A release takes a GPU package only with a
  hardware receipt from a matching card (owner, 2026-11-30); until then `release.yml` releases nothing.
- **Linux uses the host's GPU runtime.** An NVIDIA package needs the NVIDIA driver and CUDA libraries,
  an AMD package ROCm (`libmigraphx_c.so.3`, `libamdhip64.so.7`). Neither has a flatpak. Linux arm64
  NVIDIA has no package (owner, 2026-11-30).
- **The default device is the variant's.** `KATAGLYPHIS_ORT_DEVICE` takes `cpu`, `auto` or the
  variant's own provider (`cuda`, `migraphx`, `directml`); any other value stops the app, on Windows
  with *Invalid or unavailable KATAGLYPHIS_ORT_DEVICE for this GPU package.* On a card the CUDA build
  has no kernels for (an RTX 20xx today), `cuda` fails naming the card: set `auto` or `cpu`.
- **On Windows they share the CPU package's identity today**: the same install folder, MSI upgrade
  code and MSIX identity. Remove the installed variant before installing another. A product identity
  per variant, so CPU, NVIDIA and AMD install side by side, is decided (owner, 2026-11-30) and open as
  BACKLOG TP-W3.8.

How the GPU packages are built and checked: [Camera Streaming § *Linux GPU build selection*](camera-streaming.md#linux-gpu-build-selection)
and [Project Operations](project-operations.md).
