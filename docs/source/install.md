# Install and Run

How to install the OmniAccelerANT app from a [release](https://github.com/Kataglyphis/OmniAccelerANT/releases),
start it the first time, and get the camera and the Assistant going. Only want the camera server?
That is ObservANT: [a new camera in four steps](observant-install.md#a-new-camera-in-four-steps). Building the app
yourself: [Getting Started](getting-started.md). What the apps do with your data: [the privacy policy](../../PRIVACY.md).

Every release carries a `SHA256SUMS`. Check a download before installing it:

```bash
sha256sum --ignore-missing -c SHA256SUMS
```

## Which file

`<version>` is the release's version, e.g. `2.3.0`.

| System | File | Installs to |
| --- | --- | --- |
| Debian, Ubuntu (x64, arm64) | `omni-accelerant_<version>_amd64.deb`, `_arm64.deb` | `/opt/omni-accelerant`, command `omni-accelerant` |
| Any Linux desktop | `omni-accelerant-<version>-x86_64.AppImage`, `-aarch64.AppImage` | nowhere; runs from the file |
| Any Linux with flatpak | `omni-accelerant-<version>-x86_64.flatpak`, `-aarch64.flatpak` | app id `org.kataglyphis.omni-accelerant` |
| Any Linux, unpacked | `omni-accelerant-<version>-linux-x64.tar.gz`, `-linux-arm64.tar.gz` | where you unpack it |
| Windows (x64, arm64) | `omni-accelerant-<version>-windows-x64.msi`, `-windows-arm64.msi` | `C:\Program Files\OmniAccelerANT`, per machine |
| Windows 10 1809+ (x64, arm64) | `omni-accelerant-<version>-windows-x64.msix` + `-testcert.cer` | the Windows app store folder |
| Windows, portable | `omni-accelerant-<version>-windows-x64.zip`, `-windows-arm64.zip` | where you unpack it |
| Android 14 or newer (arm64) | `omni-accelerant-<version>-android-arm64-v8a.apk` | the phone's apps; it asks whether you allow the file |

Every package carries its whole runtime: GStreamer, ONNX Runtime, ONNX Runtime GenAI and the detection model.
Nothing else needs installing; the `.deb` pulls only GTK 3 and the GL libraries through apt.

## Linux

### With apt

For Debian, Ubuntu and Raspberry Pi OS. It needs apt 2.4 or later (`apt --version`). The first release with it is 2.4.0.

```bash
sudo curl -fsSL -o /etc/apt/sources.list.d/omni-accelerant.sources \
  https://github.com/Kataglyphis/OmniAccelerANT/releases/latest/download/omni-accelerant.sources
sudo apt update
sudo apt install omni-accelerant      # or omni-accelerant-nvidia, omni-accelerant-amd, omni-observant
```

From then on `sudo apt upgrade` brings each new release. The release page itself is the repository: the file above holds
its public key, and `scripts/linux/apt/make-apt-lists.sh` signs the lists. If apt answers *404* right after a release,
run `sudo apt update` again. To leave, delete the file.

### As a file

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
administrator rights, installs per machine and adds *OmniAccelerANT* to the Start menu. The
project's own certificate signs it. Windows does not know that certificate, so SmartScreen may ask first. Choose
*More info*, then *Run anyway*.

**MSIX and its certificate.** The same certificate signs the MSIX. Its public half is the `-testcert.cer`
beside it. Windows installs the MSIX only once that certificate is trusted. From an **elevated** PowerShell:

```powershell
Import-Certificate -FilePath .\omni-accelerant-<version>-windows-x64-testcert.cer `
  -CertStoreLocation Cert:\LocalMachine\TrustedPeople
Add-AppxPackage -Path .\omni-accelerant-<version>-windows-x64.msix
```

You import it once: from 2.3.0 on, both programs keep this certificate. Older releases had one per build. Windows then
accepts whatever the project signs. To undo that, remove it under *Manage computer certificates* → *Trusted People*. `0x800B0109` means
the certificate is not in `LocalMachine\TrustedPeople`; more failures:
[ANTfrastructure's certificate notes](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/windows/scripts/certificates/README.md).
Start it from the Start menu. Both installers are removed under *Settings* → *Apps*; the MSIX's
identity is `Kataglyphis.OmniAccelerANT`. A GPU build installs beside it as `OmniAccelerANT NVIDIA` or
`OmniAccelerANT AMD` ([variant identities](gpu-packages.md#the-candidates)).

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

## When something goes wrong

The app does not start: a window says so when its Rust library is missing or damaged. Install the app again. *Copy technical
details* copies the loader's message, without the names of your folders.

Something fails while it runs: open *About me* → *Error report*. You can copy or delete it there.

- It lists the errors nothing else caught. Each has its time, the version, the system, its kind and the places in the code.
- An error's own message is left out. It can quote a question, a file name or a key.
- The file is `errors.log` in the app's support directory. It holds at most 32 KB, with one older copy.
- An error that repeats is noted once per run. A crash inside a driver leaves no note. The web app keeps nothing.

## The camera

Open **Camera** (Linux and Windows) and press **Start**: the app looks for cameras and shows the first
one, with boxes from the bundled model. With several cameras, choose one in the list beside **Webcam**.
**Test pattern** runs the same detector without a camera. The class picker starts on *person*, and
**Path of an ONNX model** stays empty for the bundled model.

- **Linux:** a V4L2 camera at `/dev/video*` that your user may open. The desktop session normally may;
  otherwise add the user to the `video` group.
- **Windows:** *Settings* → *Privacy & security* → *Camera* must allow camera access. The MSI's app
  counts as a desktop app (*Let desktop apps access your camera*); the MSIX asks for the `webcam`
  capability and is listed by name.
- **No camera found** means the listing came back empty; the page then switches to the test pattern.

## The Assistant

The **Assistant** answers from one of two sources. A new installation starts with the first where it runs:

- **This device** (Linux, Windows): a language model run inside the app. The packages ship the runtime but no
  model: pick one under **Language models on this device** and press **Download**. The app fetches it from the
  release OxidANT's `resources/models/llm.lock` names, checks its SHA-256 before unpacking and keeps it in its
  support directory. **Execution provider** offers the CPU and each graphics card that works.
- **A server** (everywhere): any OpenAI-compatible one. Enter its address, the model's name and, under
  *Model and settings*, its API key. The key is never saved.

Details: [The Assistant](ai-playground.md).

## GPU variants

The packages above run inference on the CPU, and those for Windows also on the graphics card. GPU variants are separate, opt-in downloads, x64 only:

| Vendor | Linux | Windows |
| --- | --- | --- |
| NVIDIA | CUDA: `omni-accelerant-nvidia_<version>_amd64.deb`, `omni-accelerant-nvidia-<version>-x86_64.AppImage`, `omni-accelerant-nvidia-linux-x64.tar.gz` | CUDA: `omni-accelerant-<version>-windows-x64-nvidia.msi`, `.msix` |
| AMD | MIGraphX: the same names with `-amd` | DirectML: the same names with `-amd` |

- On Windows, try the standard package first. It already runs on any DirectX 12 card through DirectML. It needs only the
  driver.
- **They come with releases from 2.3.0.** A release takes one only after a run by hand on a matching card
  ([GPU receipts](gpu-packages.md#gpu-receipts)). Packages from a workflow run are named `unverified-omni-…`. CI has
  proved only their CPU path.
- The NVIDIA packages need CUDA and cuDNN on the computer, on Linux and on Windows. The versions are in the hub's
  [§ *A GPU package's host runtime*](../../third_party/ANTfrastructure/docs/linux-accelerator-images.md#a-gpu-packages-host-runtime).
  Without them the app names the first missing library. It still runs on the CPU.
- The AMD package for Linux needs ROCm (`libmigraphx_c.so.3`, `libamdhip64.so.7`). The one for Windows uses DirectML and
  needs only the driver.
- No GPU package is a flatpak. Linux arm64 has none for NVIDIA (owner, 2026-11-30).
- **The default device is the variant's.** `KATAGLYPHIS_ORT_DEVICE` takes `cpu`, `auto` or the
  variant's own provider (`cuda`, `migraphx`, `directml`). CUDA and DirectML also take a card's number, as in `cuda:1`. With any
  other value the app shows a message that names the setting. A device you choose in the app comes first. On a card the CUDA build
  has no kernels for (older than the RTX 20xx), `cuda` fails naming the card: set `auto` or `cpu`.
- **On Windows each variant is its own product.** It has its own folder, MSI upgrade code and MSIX
  identity. CPU, NVIDIA and AMD install side by side.

How the GPU packages are built and checked: [Camera Streaming § *Linux GPU build selection*](camera-native.md#linux-gpu-build-selection)
and [Release Hygiene](project-operations.md#release-hygiene).
