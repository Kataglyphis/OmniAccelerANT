# Build and test the ObservANT packages

Four packages from one bundle: `.deb`, AppImage, Flatpak and tarball. Installing them:
[Install and update ObservANT](observant-install.md).

## Build

Run it in the `:latest` image, privileged, because the Flatpak builder needs its own sandbox. `build/web` is the web
build of the same checkout.

```bash
bash scripts/linux/observant/package-observant.sh --web-root build/web     # the packages land in out/
```

CI builds all four for x64 and arm64 in `web.yml`. Only the amd64 image has ONNX Runtime Web's JavaScript, so the web lane
finishes the page once and every other architecture takes it: `--web-root build/observant-web`, the run's artifact
`observant-web`. For riscv64, run it with that page on the board in the board's own image; it writes the `.deb` and the
tarball. A Raspberry Pi 5 cannot emulate riscv64, because its memory pages are larger than QEMU expects.

## What the bundle carries

Everything lives in `/opt/omni-observant`:

- the producer, the GStreamer plugins it uses and NSS's crypto modules. `scripts/linux/observant/lib/gst-plugins.sh` names
  the plugins, for the Raspberry Pi bundle too, and
  [the hub's script](../../third_party/ANTfrastructure/docs/linux-package-launchers.md#gstreamer-in-a-bundle) copies them;
- the image's ONNX Runtime, proved before packaging, and the detection model with its licence;
- the web app with the models and ONNX Runtime Web of the hosted `/app/`, and its licence list;
- the image's loader, glibc and libstdc++, which are newer than any current distribution's.

The `observant` launcher starts the producer through that loader with `--library-path`. Never use `LD_LIBRARY_PATH`: a
child such as the host's `rpicam-vid` would then load the wrong libraries. libcamera stays the host's, since it must match
the kernel.

**The web app is compressed ahead.** `--precompress` writes a `.gz` beside each file, so the board compresses nothing. Debug
maps and two unused renderers are left out; the packager stops if the app starts to ask for them.

The page ObservANT serves has no Assistant and no Photo page, with or without HTTPS
([pages](overview.md#the-apps-pages)).

## Rules

- **`observant.toml` is not a conffile.** dpkg asks about a changed conffile on every upgrade, and an unattended upgrade
  then hangs. `setup` writes the file only when it is missing.
- **Never set `GST_REGISTRY_FORK=no`** for a bundle with webrtcsink. In some file orders the stream then fails with
  `No codec available for encoding stream video_0`. The launchers name the bundled scanner in `GST_PLUGIN_SCANNER`.
- **Trust the hub's check for the Flatpak,** never `flatpak-builder`'s exit code. It can succeed without an app and fail
  after committing one.
- **The unit is sandboxed.** Its comments say what stays open. `systemd-analyze security` must rate it 2.5 or lower.
- **The files in `package/` keep LF line endings,** since they land on the board as they are.
- **After `.deb`, AppImage and back** the service must still start. `observant-install` therefore clears the removed
  package's `deb-systemd-helper` record.

## Tests

```bash
bash scripts/linux/observant/test-observant-package.sh   # as root in :latest, privileged; checks the packages in out/
bash scripts/linux/observant/test-observant-update.sh    # the updater, against a stand-in for GitHub
```

Both run in `web.yml` after packaging, on both architectures. The package suite takes about four minutes.

| Area | What it proves |
| --- | --- |
| Bundle | No library loads from outside it, idle or streaming; every documented setting is one the service reads |
| Install | Install, upgrade over edited settings without a terminal, remove, purge; the same for the AppImage, the user install and the Flatpak |
| Stream | Headless Chrome plays it over the network address, also in a tab that comes back after its connections went silent |
| Detection | The model finds the cats in a photo; the visit, its picture, video and webhook event appear and survive a restart |
| Settings | Rotation, score, name and "not a cat" apply and persist; a form post and another site's page are refused |
| Web app | The models and compressed files are served byte for byte |
| Updates | An update, no downgrade, a wrong checksum, a missing architecture, a release that is broken or does not install and is put back, and a run without `HOME`, as systemd starts it |

Not covered by any test: the Flatpak's start at a real sign-in, and a USB webcam on amd64 and arm64. Open work stands in
[`BACKLOG.md`](../../BACKLOG.md).
