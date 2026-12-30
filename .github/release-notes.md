## Which file do I need?

**OmniAccelerANT**, the app:

| System | Download |
| --- | --- |
| Windows, most computers | [Installer (MSI)](https://github.com/Kataglyphis/OmniAccelerANT/releases/download/v{version}/omni-accelerant-{version}-windows-x64.msi) |
| Windows on ARM | [Installer (MSI)](https://github.com/Kataglyphis/OmniAccelerANT/releases/download/v{version}/omni-accelerant-{version}-windows-arm64.msi) |
| Debian, Ubuntu | [x64](https://github.com/Kataglyphis/OmniAccelerANT/releases/download/v{version}/omni-accelerant_{version}_amd64.deb), [ARM](https://github.com/Kataglyphis/OmniAccelerANT/releases/download/v{version}/omni-accelerant_{version}_arm64.deb) (`.deb`) |
| Any other Linux | [x64](https://github.com/Kataglyphis/OmniAccelerANT/releases/download/v{version}/omni-accelerant-{version}-x86_64.AppImage), [ARM](https://github.com/Kataglyphis/OmniAccelerANT/releases/download/v{version}/omni-accelerant-{version}-aarch64.AppImage) (AppImage) |
| Android 14 or newer | [APK](https://github.com/Kataglyphis/OmniAccelerANT/releases/download/v{version}/omni-accelerant-{version}-android-arm64-v8a.apk) |

**ObservANT**, the camera that spots cats:

| System | Download |
| --- | --- |
| Raspberry Pi OS and Debian on ARM, 64-bit | [`.deb`](https://github.com/Kataglyphis/OmniAccelerANT/releases/download/v{version}/omni-observant_{version}_arm64.deb) |
| Debian, Ubuntu on x64 | [`.deb`](https://github.com/Kataglyphis/OmniAccelerANT/releases/download/v{version}/omni-observant_{version}_amd64.deb) |
| Any other Linux on x64 | [AppImage](https://github.com/Kataglyphis/OmniAccelerANT/releases/download/v{version}/omni-observant-{version}-x86_64.AppImage) |
| Windows, most computers | [Installer (MSI)](https://github.com/Kataglyphis/OmniAccelerANT/releases/download/v{version}/omni-observant-{version}-windows-x64.msi) |

- **Debian, Ubuntu or Raspberry Pi OS?** With [this apt source](https://github.com/Kataglyphis/OmniAccelerANT/blob/v{version}/docs/source/install.md#with-apt)
  `sudo apt upgrade` brings every later version.
- **You have an NVIDIA or AMD graphics card?** The files with `nvidia` or `amd` in the name run the detection on it:
  [what they need](https://github.com/Kataglyphis/OmniAccelerANT/blob/v{version}/docs/source/install.md#gpu-variants).
- **Windows warns about an unknown publisher?** The installers carry the project's own signature, which Windows does not
  know. Choose *More info*, then *Run anyway*.
- **Every other format, and how to install each:**
  [the app](https://github.com/Kataglyphis/OmniAccelerANT/blob/v{version}/docs/source/install.md),
  [ObservANT](https://github.com/Kataglyphis/OmniAccelerANT/blob/v{version}/docs/source/observant-install.md).
- [`SHA256SUMS`](https://github.com/Kataglyphis/OmniAccelerANT/releases/download/v{version}/SHA256SUMS) lists the checksum
  of every file.

