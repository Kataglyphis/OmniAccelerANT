# WebRTC pipelines (Linux / web)

## Cat detection stream (Rust, native)

`third_party/OxidANT/crates/observant` (`kataglyphis_observant`) is the maintained producer:
V4L2 or libcamera capture → ONNX detector (cats = COCO class 15) → boxes burned into the RGBA
frames → `webrtcsink`. It runs its own signalling server (`run-signalling-server=true`, plain
`ws://`, default port 8443), so no separate signalling process is needed.

```bash
cd third_party/OxidANT
cargo build --profile observant -p kataglyphis_observant
# The image's chain ONNX Runtime - OxidANT's loader refuses any other (2026-09-23),
# so this runs in the :latest image, where the path is the loader's fallback too.
ORT_DYLIB_PATH=/usr/local/lib/onnxruntime-cpu/lib/libonnxruntime.so \
  target/observant/kataglyphis_observant --v4l2 /dev/video0
```

Since OxidANT d788e1a this binary is the service the package above installs:
- **It also answers on `:8080`**: the web build from `--web-root`, plus `/webrtc-ws` and
  `/healthz`. `--http-port 0` turns it off.
- **Its signalling server listens on loopback only.** A `serve.sh` on the same host still
  reaches it; a `serve.sh --producer-host` on another host needs the producer started with
  `--signalling-host 0.0.0.0`, which `run-producer-pi.sh` passes.
- **The old camera flags keep working**; `--camera auto`, `--config` and `--print-config` are
  added beside them.

**Flags.**
- `--test` streams a `videotestsrc` pattern; `--image <file>` (or `$KATAGLYPHIS_CAT_IMAGE`)
  loops a still image. There is no default picture any more (OxidANT 4e68a02, 2026-09-15;
  ANThology's `Thundy.jpg` is only named in the error hint). Without one of these the producer
  takes `camera` from its settings, `"auto"` by default: a Raspberry Pi camera if attached,
  else a USB webcam. The model default still resolves relative to the crate, so any checkout
  works.
- `--score`, `--width/--height/--fps`, `--all-classes` and `--name` tune the stream.
- `--cert/--key` enable WSS on the built-in server, but terminate TLS in a proxy instead, as
  `serve.sh` does (why: *No secure context needed*).
- `--libcamera` captures through `libcamerasrc` instead of `v4l2src`; use it for the Raspberry
  Pi CSI camera, whose `rp1-cfe` V4L2 nodes carry raw Bayer that `videoconvert` cannot
  process.
- `--no-inference` skips the model entirely (no ORT, no detector, frames published
  unannotated), for camera/WebRTC bring-up and for hosts too weak to run the model.
- `--rotate 90|180|270` turns the stream clockwise with `videoflip` (180 for a camera mounted
  upside down), and so do the page's ⟲ and ⟳ while it runs; inference sees the turned frame,
  so the boxes still line up.

Inference runs on a background thread, so the WebRTC stream keeps camera rate while the boxes
lag one inference behind (seconds per frame on a Pi 5 CPU).

Serve the web build with the `/webrtc-ws` proxy. `serve.sh` also sends COOP/COEP, which only
the optional Rust core needs (*No secure context needed*); the Stream page streams without
them, so `--http` drops TLS and the certificate warning with it:

```bash
# once, in the repo root: the web frontend. web/pkg/ is a generated frb
# artefact (gitignored); this is what ci-container-run-web-linux.sh runs, with the
# image's dated nightly (the floating one breaks in :latest, AGENTS.md § 4)
nightly="$(sed -n 's/^RUST_NIGHTLY_TOOLCHAIN=//p' third_party/ANTfrastructure/linux/scripts/01-core/versions.env)"
rustup toolchain install "$nightly" --component rust-src --target wasm32-unknown-unknown  # :latest has it
command -v flutter_rust_bridge_codegen || cargo install --locked --version 2.13.0 flutter_rust_bridge_codegen  # the pin in third_party/OxidANT/Cargo.toml
flutter_rust_bridge_codegen build-web --release --rust-root third_party/OxidANT --wasm-pack-rustup-toolchain "$nightly"
flutter build web --release --wasm --no-web-resources-cdn

scripts/linux/observant/serve.sh          # :8444 TLS, proxies to :8443
scripts/linux/observant/serve.sh --http   # :8444 plain HTTP, no certificate
```

One native Linux host does everything, a Raspberry Pi included: the producer above, this web
build and `serve.sh`. `serve.sh` also takes `--producer-host`/`--producer-port` to front a
producer on another board, and `--state-dir` so several instances (one per producer) can run
side by side.

**The boards run the ObservANT package** (the current list: [*Where it runs*](observant.md#where-it-runs)):
producer, web build and page together on `http://<board>:8080/`. The producer on `:8443` with
`serve.sh` + the web build on `:8444` is the manual shape, for a board without the package or
an ad-hoc look at another board via `--producer-host`. The boards that shape was brought up on,
before the package:

| Board | Arch | Camera | Producer | Board-side quirks |
| --- | --- | --- | --- | --- |
| Raspberry Pi 5 | arm64 | imx219 (CSI) | Rust, inference | host-libcamera swap (rp1/pisp entity rename + libpisp 1.7) |
| Raspberry Pi Zero 2 W | arm64 | imx708 (CSI, mounted upside down) | `gst-launch`, no AI (512 MB) | host swap (vc4), `videoflip method=rotate-180` |
| Raspberry Pi 4 | arm64 | imx708 (CSI, mounted upside down) | Rust, inference | host swap (vc4), `/dev/dma_heap` ACLs, GCC 16 libs for ORT, `--rotate 180` |
| SpacemiT X100 | riscv64 | Logitech C270 (USB) | Rust, inference | no libcamera; camera ACL + udev rule, UFW `8443/8444` + UDP |

All four run the same `:latest` (a multi-arch index) and the same web build; the board-side
pieces are the producer, `serve.sh` and nginx.

**Starting is one command, and autostart is opt-in.** Each board carries a small local
`~/cat-cam.sh start|stop|status` that brings up (or tears down) its producer and its nginx
together and prints the board's own URL; after a reboot that script is the whole procedure. A
board that should come up on boot opts in with a systemd unit whose `ExecStart` is that script:
the Zero runs `cat-cam.service` (`Type=oneshot`, `RemainAfterExit=yes`, `User=<user>`,
`ExecStop=~/cat-cam.sh stop`), the others deliberately have none. `start` removes a stale
container first: one left in `Created` state after a crash blocks the named run with
`name-store error` and would fail the boot start.

`signalingServerUrl` in `assets/settings/webrtc_settings.json` is host-relative by default
(`/webrtc-ws`); the web client resolves it against the page's origin, so the same build works
on localhost, a LAN IP and a Raspberry Pi. Open `https://<host>:8444/`, on the phone too, and
accept the certificate warning, or run `serve.sh --http` and open `http://<host>:8444/`, which
has none.

USB cameras work with `--v4l2 /dev/videoX`. For a Pi's CSI camera use `--libcamera`; on a
Raspberry Pi 5 running the `:latest` image the container route is:

```bash
# The producer runner lives in OxidANT, which owns crates/observant.
third_party/OxidANT/scripts/linux/observant/run-producer-pi.sh --build
scripts/linux/observant/serve.sh   # :8444 TLS, proxies to :8443
```

**Why the Pi 5 needs a runner script.** The image ships upstream libcamera 0.7.2 / libpisp 1.5,
which cannot drive a Pi 5 on kernel 6.18: the kernel renamed the `rp1-cfe` media entities to
underscores (`rp1-cfe-fe_image0`) and moved to the libpisp 1.7 uAPI, so the pipeline handler
cannot acquire the CFE and the upstream IPA segfaults when isolation is forced.
`third_party/OxidANT/scripts/linux/observant/run-producer-pi.sh` collects the host's Raspberry
Pi OS libcamera stack (0.7.2+rpt, which matches the kernel) plus its library closure into
OxidANT's own `third_party/OxidANT/build/observant/hostlibs`, mounts that ahead of the image's
copy, grants the rootless container ACL access to `/dev/{video,media,dma_heap}*`, and runs with
`seccomp=unconfined` (the IPA proxy forks). GStreamer 1.29, `webrtcsink`, ONNX Runtime and the
Rust binary still come from the image.

Build with the runner (`--build`): it mounts OxidANT at `/workspace`, and a binary built from
the superproject layout instead carries a compiled-in model path pointing at
`/workspace/third_party/OxidANT/resources/...`, which does not exist under that mount; the
producer then dies with `No ONNX backend available`. Cargo caches by source mtime, so after
switching contexts `touch crates/observant/src/main.rs` forces the recompile.

**Raspberry Pi Zero 2 W.** The image runs there too, but the Rust producer does not fit the
board (512 MB RAM, no practical way to build on it), and the image's libcamera cannot drive the
Zero's camera either: with `rpi/vc4` on the imx708 its isolated IPA process worker dies on
start (`Failed to call start: -110`, then the socket is unreachable), while the host's rpt
build runs the threaded proxy and works. The working no-AI recipe is the container plus the
*same* host-libcamera swap, driven by `gst-launch`. Copy the closure collected by OxidANT's
`third_party/OxidANT/scripts/linux/observant/run-producer-pi.sh` (or refresh it there with
`--libs-only`) to the Zero, then:

```bash
# On the Zero. ~/cat-cam/hostlibs is the dev host's
# third_party/OxidANT/build/observant/hostlibs, and IMAGE is the family CI
# reference — composed on the dev host by
#   bash third_party/ANTfrastructure/linux/scripts/ci-image-ref.sh
# and carried over, never typed out, so a tag bump in the hub's versions.env
# reaches this recipe too.
IMAGE=<the line that command printed>
sudo nerdctl run --rm --name zero-producer --user 0:0 --privileged \
  --network host -v /dev:/dev -v /run/udev:/run/udev:ro \
  -v /usr/lib/aarch64-linux-gnu/libcamera:/usr/lib/aarch64-linux-gnu/libcamera:ro \
  -v /usr/share/libcamera:/usr/share/libcamera:ro \
  -v "$HOME/cat-cam/hostlibs":/hostlibs:ro \
  -e LD_LIBRARY_PATH=/hostlibs:/opt/gstreamer/lib/multiarch:/opt/gstreamer/lib:/usr/local/lib:/opt/opencv5/lib:/usr/lib/aarch64-linux-gnu \
  --entrypoint bash "${IMAGE}" \
  -lc 'exec gst-launch-1.0 -e \
    webrtcsink name=ws run-signalling-server=true signalling-server-host=0.0.0.0 signalling-server-port=8443 meta="meta,name=Zero-Cat-Cam" \
    libcamerasrc ! video/x-raw,format=RGB,width=640,height=480,framerate=15/1 ! videoconvert ! videoflip method=rotate-180 ! video/x-raw,format=I420 ! vp8enc deadline=1 ! ws.'
```

The `videoflip` is there because this Zero's camera is mounted upside down (drop it, or change
the method, for an upright camera; `--rotate` is the producer's equivalent).

Two traps bite anyone wiring this by hand:
- the image's `entrypoint.sh` sources `libcamera-env.sh`, which re-prepends
  `/opt/libcamera/lib` and silently overrides the `LD_LIBRARY_PATH` above, hence
  `--entrypoint bash`. `:latest` since 2026-09-29 appends its libcamera *after* a caller's
  path instead (hub CON23), so the bypass should no longer be needed; it stays here until a
  board has run the recipe without it;
- `webrtcsink`'s `meta` must be a space-free structure in gst-launch
  (`meta="meta,name=Zero-Cat-Cam"`; a space fails to parse).

For its own homepage, install nginx on the board (`sudo apt install nginx`; it lands in
`/usr/sbin`, which is not on the user's `PATH`), open UFW (`8444/tcp` plus the WebRTC UDP
range), copy the web build and `serve.sh` over, and run it there:

```bash
# from the dev host (<board> is the target's ssh name)
rsync -a build/web/ <board>:cat-cam/build/web/
rsync -a scripts/linux/observant/serve.sh \
  <board>:cat-cam/scripts/linux/observant/serve.sh
# on the Zero (serve.sh derives its repo root from its own path, so the
# scripts/linux/observant/ layout under ~/cat-cam is deliberate)
cd ~/cat-cam && PATH=/usr/sbin:$PATH bash scripts/linux/observant/serve.sh
```

Media is WebRTC UDP, browser ↔ Zero, direct on the LAN. `--no-inference` is the next step up
from this `gst-launch` bring-up. If the container is too heavy for the board,
`scripts/linux/observant/package-producer-bundle.sh` exports a container-less aarch64 bundle
(producer + the packages' GStreamer plugins + the image's glibc, in `build/observant/pi-bundle/`)
that runs against the host's libcamera with no container and no toolchain; `--deploy HOST`
rsyncs it to `HOST:observant/`. Its ONNX Runtime is the image's chain copy
(`ORT_LIB_LOCATION`), and the assembling image run ends with ANTfrastructure's G6 census over
the finished bundle: every ORT binary byte-identical to that image's chain ORT, and the
producer, given an `$ORIGIN/../lib` RUNPATH (the same directory `run.sh` passes to the bundled
loader), resolving to it.
Its binary probe and container Cargo build reuse
[`OxidANT`'s producer helper](https://github.com/Kataglyphis/OxidANT/blob/develop/scripts/linux/observant/lib/producer-container.sh).
The packager builds a missing binary automatically and forwards `--platform`;
OxidANT's Pi runner still requires `--build` before compiling.

**Other VC4/unicam Pis (e.g. Pi 4).** The same host-libcamera swap applies, but the Rust
producer fits there, and it needs **no board-specific runner**: the Pi 5's runner works as-is.
It collects the host libcamera closure, ACLs `/dev/{video,media,dma_heap}*` (the dma_heap nodes
matter here, or libcamera reports `Could not open any dma-buf provider` and registration fails
with `-12`/ENOMEM) and takes the image's loader paths from its own `media-env.sh`, which put
the source-built GCC's `lib64` (`/opt/gcc-16.2.0/lib64` today) on `LD_LIBRARY_PATH`, as the
image's ONNX Runtime needs (`GLIBCXX_3.4.36 not found` otherwise). The Pi 4's camera here is
mounted upside down, so:

```bash
third_party/OxidANT/scripts/linux/observant/run-producer-pi.sh --build --rotate 180
```

Its homepage works like the Zero's: nginx is preinstalled on Pi OS, and `serve.sh` runs with
`PATH=/usr/sbin:$PATH` from a repo checkout (`~/OmniAccelerANT` here; its board-local producer
wrapper is `~/zweckle-producer.sh`).

**RISC-V SoC (SpacemiT X100).** `:latest` is a multi-arch index (amd64/arm64/riscv64), so the
same tag runs there natively and the producer builds inside the container in minutes on 8
cores; GStreamer, `v4l2src` and ONNX Runtime are all riscv64 builds in the image. A USB webcam
(e.g. a Logitech C270) needs no libcamera: run with `--v4l2 /dev/videoN`. On Ubuntu the
host-level work is permissions and firewall: the node is `root:video 660` and the user is
usually not in `video`, so grant an ACL (`sudo setfacl -m u:$USER:rw /dev/videoN`), and UFW
needs `8443/tcp` plus the WebRTC UDP range (`sudo ufw allow 32768:60999/udp`), because the
browser connects directly to the board for media. The udev rule keeps the ACL across a re-plug
(the C270 re-enumerates, and a hand-set ACL dies with the old node):

```bash
printf 'SUBSYSTEM=="video4linux", RUN+="/usr/bin/setfacl -m u:%s:rw /dev/%%k"\n' "$USER" \
  | sudo tee /etc/udev/rules.d/99-catcam-acl.rules
sudo udevadm control --reload-rules && sudo udevadm trigger --subsystem-match=video4linux
```

For its own homepage: `sudo apt install nginx`, UFW `8444/tcp` plus the WebRTC UDP range, then
the same web-build + `serve.sh` copy as the Zero. Its producer, from an OxidANT checkout carried
over to `~/OxidANT` (`IMAGE` as above):

```bash
# build once (model paths resolve because OxidANT is mounted at /workspace)
nerdctl run --rm --user 0:0 --network host -v "$HOME/OxidANT":/workspace \
  -v kataglyphis-cat-target:/cargo-target -v kataglyphis-cat-cargo:/cargo-home \
  -e CARGO_TARGET_DIR=/cargo-target -e CARGO_HOME=/cargo-home \
  --entrypoint bash "$IMAGE" -lc \
  'cd /workspace && cargo build --profile observant --locked -p kataglyphis_observant'

# run (detached; the board's wrapper is ~/x100-producer.sh)
nerdctl run -d --rm --name x100-producer --user 0:0 --privileged --network host \
  -v /dev:/dev -v "$HOME/OxidANT":/workspace \
  -v kataglyphis-cat-target:/cargo-target \
  -e ORT_DYLIB_PATH=/usr/local/lib/onnxruntime-cpu/lib/libonnxruntime.so -e RUST_LOG=info \
  --entrypoint /cargo-target/observant/kataglyphis_observant "$IMAGE" \
  --v4l2 /dev/video9 --listen-port 8443 --name "Cat Cam"
```

To front it from another host instead (`serve.sh --producer-host`), add
`--signalling-host 0.0.0.0` to the producer and give `serve.sh` its **IP, not its mDNS
name**: nginx resolves `proxy_pass` hostnames once at startup, so a DHCP or mDNS address
change leaves it proxying into the void, with a `101` in the access log and no connection on
the producer.

**Without the Rust producer**, any GStreamer pipeline can feed the page: `webrtcsink` runs the
signalling server itself, and `serve.sh` proxies `/webrtc-ws` to it, as the Zero's recipe above
does. A USB webcam, in `:latest` (checked there with `videotestsrc` on 2026-10-16):

```bash
gst-launch-1.0 -e webrtcsink name=ws run-signalling-server=true signalling-server-host=127.0.0.1 \
  signalling-server-port=8443 meta="meta,name=USB-Cam" \
  v4l2src device=/dev/video0 ! image/jpeg,width=640,height=360,framerate=30/1 ! jpegdec ! videoconvert ! ws.
```

Then `serve.sh`, or `flutter run -d web-server` as [`getting-started.md`](getting-started.md)
shows. A standalone signalling server, if one is wanted, is the image's
`/opt/gstreamer/bin/gst-webrtc-signalling-server`.
