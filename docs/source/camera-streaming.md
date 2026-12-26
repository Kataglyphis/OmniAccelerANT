# Camera Streaming

WebRTC streaming and inference pipelines for Kataglyphis.

The ObservANT in one minute: A board with a camera runs the `omni-observant`
service: it finds the camera, looks for cats with a detection model and serves the web app
on port 8080.
- Install: [a new camera in four steps](observant-install.md#a-new-camera-in-four-steps): the release's `.deb` on Debian,
  Ubuntu or Raspberry Pi OS (amd64 [from Haswell on](camera-native.md#the-amd64-cpu-floor), arm64; riscv64 builds on the board), or without sudo the
  tarball's `observant --install --user`. It starts at once and at every boot, and updates
  itself from the releases every night.
- Watch: `http://<board>:8080/`. The Stream page plays the camera, says whether a cat
  is there, lists the visits with their pictures and videos, and shows the other ObservANT cameras
  ([The Stream page](observant.md#the-stream-page)).
- Adjust: the Camera page turns the picture, sets how sure detection must be, renames
  the camera and marks a spot as "not a cat" ([The Camera page](observant.md#the-camera-page)).
- Get told: `notify_url` sends each arrival to a webhook; Home Assistant turns it into
  a phone notification with the picture and the video ([Home Assistant](observant-alerts.md#home-assistant)).
- Check: `/healthz` says whether the camera delivers, and what it saw
  ([Detection, visits and `/healthz`](observant.md#detection-visits-and-healthz)).
- Configure: `/etc/omni-accelerant/observant.toml` documents every setting you would
  change; what the page changes wins over it.

- [The detection model](#the-detection-model)
- [No secure context needed](#no-secure-context-needed)
- [Troubleshooting](#troubleshooting)

The other camera pages:

- [The ObservANT package](observant.md): cameras, visits and the web pages. [Install](observant-install.md),
  [messages](observant-alerts.md), [packaging](observant-packaging.md).
- [The Windows ObservANT](observant-windows.md).
- [WebRTC pipelines](camera-webrtc.md) and the native cat detection stream.
- [Rust-owned webcam inference](camera-native.md), the knt ABI and relocatable Linux bundles.
- [Measuring performance](camera-performance.md).
- [The SpacemiT K3's two benchmarks](k3-benchmarks.md).

## The detection model

**DEIM-D-FINE-N, licensed Apache-2.0, fetched by checksum and never tracked** (owner,
2026-10-14). It replaced YOLO26n and YOLOv10m, both AGPL-3.0, which sat in AccelerANTgine's
and OxidANT's git trees. It is DEIM's COCO checkpoint: 80 classes, 4 M parameters, 7 GFLOPs,
43.0 AP, a 640x640 input, a 15 MB file.

- **Where it comes from.** [ModelANT](https://github.com/Kataglyphis/ModelANT) builds it
  from DEIM's pinned commit and checkpoint, exports it with its post-processing into the
  `[1, 300, 6]` layout the Rust parser already read (x1, y1, x2, y2, score, class) and
  releases it with its license and notice. Its preprocessing is a plain resize, the Rust
  default; the ONNX names it in its metadata (`kataglyphis.preprocess`). Every product takes the nearest
  pixel for it, as [ModelANT's contract](https://github.com/Kataglyphis/ModelANT/blob/develop/contracts/README.md) asks.
- **How a build gets it.** `third_party/OxidANT/resources/models/models.lock` names each
  file with its URL and SHA-256. `third_party/OxidANT/scripts/linux/fetch-models.sh` puts
  them into `resources/models` (or `--dest DIR`) through a cache in
  `~/.cache/kataglyphis-models`, and fails on any other bytes; on Windows,
  `third_party\OxidANT\scripts\windows\Get-Models.ps1`. The native lane, the Linux bundle,
  the ObservANT packages and OxidANT's Windows build call it, so a fresh clone needs the network once.
  Before you start the app from a checkout, run it yourself. Packaging and its tests take the
  file names from the lock's first `.onnx` row, so a lock naming another model needs no script edit;
  `test-verify-gpu-candidate.sh`, `test-profile-gpu-packages.sh` and the detector model suites run
  on a fixture lock that does. `web.yml`'s package jobs also run the real packagers on such a lock
  (`test-observant-fixture-lock.sh`, `Test-ObservANTFixtureLock.ps1`), reusing the producer just built
  (about 2 minutes on Linux), and check the finished tar, .deb, AppImage and Windows zip; the flatpak's
  model files, the fixture MSI and MSIX, and running that model are not covered.
- **What it changed on the boards** (2026-10-14, against YOLO26n, ONNX Runtime on 2
  threads on a Pi 5, 12 arrival pictures from the three ObservANT cameras and one cat
  photo): it found the cats more often and more surely. A cat at the feeding trough went from
  0.42 to 0.63; a cat lying on the sofa, which YOLO26n missed, scored 0.64. No new false
  cats. A run costs about 260 ms instead of 190 ms.
- **Another model.** Put it into ModelANT and move the lock's lines. For a one-off,
  `model = "..."` in `observant.toml` or `KATAGLYPHIS_ONNX_MODEL` names any `[1, N, 6]` ONNX
  file. The old models left the repositories' history in the family's history rewrite of
  2026-10-17.

## No secure context needed

**The Stream page needs no secure context; only the Rust wasm core wants isolation, and the
web boots without it.** The page is receive-only gstwebrtc-api JS. The core's `oxidant_bg.wasm` in `pkg/` is a
threads build. Firefox and Safari refuse its shared memory unless the page is cross-origin
isolated (COOP/COEP, honoured only on HTTPS or localhost); Chromium creates it anyway. On web
`main()` therefore treats a failed `RustLib.init()` as optional (`lib/src/boot/rust_core.dart`):
the app starts, and only the About page's Rust demo goes dark. No code ever checked
`crossOriginIsolated`, whatever older notes said.

Measured 2026-10-05 on the web lane's build with `:latest`'s Chrome for Testing 154, over plain
HTTP from a non-loopback address: the app boots with the core, and boots without it when
`oxidant_bg.wasm` is blocked, the path Firefox and Safari take (neither was run).

`serve.sh --http` serves that plain-HTTP page, no certificate warning. Without `--http` it
terminates TLS on 8444, because the GStreamer signalling server cannot end TLS for this repo's
certificates (the signaller's rustls rejects a self-signed CA certificate with
`CaUsedAsEndEntity`); the producer's `--cert/--key` exist, the proxy is the supported path.
Either way it proxies `/webrtc-ws` to the producer's plain `ws://` server (port 8443).

## Troubleshooting

- **An ObservANT camera reports cats that are not there.** Open its page, *Camera* in the
  bottom bar. While the false box shows in the preview, press "Not a cat": ObservANT ignores
  that spot for good. A false arrival from earlier is under "Recent detections", with the same
  button. Since 2026-10-14 only a detection where something moved starts a visit, so a still
  object rarely does. For a false cat that moves, the line under the detection slider names the
  last detection's score: move the slider above it. Too high and a cat in poor light is missed
  too: a real cat at the feeding trough scored 0.72, the drying rack 0.26 to 0.65.
- **The picture is sideways after the board was moved.** ⟲ and ⟳ on the same page turn it a
  quarter at a time; detection, the arrival picture and the clips turn with it.
- `GST_DEBUG=2` or `GST_DEBUG=3` shows pipeline performance and caps negotiation.
- A stream that fails to start: check the camera device permissions (`/dev/video*`).
- The port `serve.sh` proxies to (`--producer-port`, 8443 by default) must be the one the
  producer's signalling server listens on.
- **The page loads but the app never starts**: check the `main.dart.mjs` `Content-Type`.
  Flutter's wasm bootstrap loads it with a dynamic `import()`, which browsers reject for
  `application/octet-stream`; `serve.sh` maps `.mjs` to `application/javascript` for exactly
  that reason.
- **The same trap one extension over**, likelier on an older board: nginx added
  `application/wasm` to its bundled `mime.types` in 1.21.x, so Debian bullseye, Raspberry Pi OS
  bullseye and Ubuntu 22.04 (all nginx 1.18.0) serve `main.dart.wasm` as
  `application/octet-stream`, and `WebAssembly.compileStreaming()` refuses it: a blank page
  with nothing in the console naming the cause. `serve.sh` declares `.wasm` itself, so the
  nginx version stops mattering; if you serve the build some other way, check it with
  `curl -kI https://<host>:8444/main.dart.wasm | grep -i content-type`.
- **`ERR_CERT_COMMON_NAME_INVALID` with no click-through**: the browser holds a certificate
  generated before `serve.sh` started writing a `subjectAltName`. The cert is cached in
  `--state-dir`, and `serve.sh` now regenerates a CN-only one on sight; if you pinned or
  exported the old one, delete `build/observant/tls/` and let it rebuild.
- On a host firewall (e.g. UFW on Raspberry Pi OS), allow `8444/tcp` and the WebRTC media
  UDP range (`32768:60999/udp`, LAN-scoped is enough); otherwise the browser connects for
  signalling but ICE never completes.
- Each `serve.sh` instance (one per board) listens on its own port, and the dev host's
  firewall has to allow every one of them, not just the first: a second board's page stays
  unreachable while the first board's still works, which reads like a producer problem but is
  a missing `ufw allow 8446/tcp`.
