# The ObservANT package

`scripts/linux/observant/package-observant.sh` + `package/` (2026-10-05) turns the producer
below (*Cat detection stream (Rust, native)*) into one installable service: the producer,
its GStreamer plugins, the chain ORT (G6-proved), the model, the web build and the image's
loader, glibc and libstdc++ in `/opt/omni-observant` (*What the bundle carries*, under
*Installing it*). Run it inside `:latest` with the web lane's `build/web` as its web root,
**privileged** (`nerdctl run --privileged`): it also builds a flatpak, and `flatpak-builder`
runs in bubblewrap.

```bash
bash scripts/linux/observant/package-observant.sh --web-root build/web
# out/omni-observant_<version>_<deb-arch>.deb            Debian, Ubuntu, Raspberry Pi OS
# out/omni-observant-<version>-<uname-arch>.AppImage     any glibc distro
# out/omni-observant-<version>-<uname-arch>.flatpak      any flatpak desktop; USB cameras, sign-in start
# out/omni-observant-<version>-linux-<deb-arch>.tar.gz   the same bundle, unpacked
```

The Flatpak build uses ANTfrastructure's committed OSTree ref as its verdict:
`flatpak-builder` can return success without an app or fail after committing one.
The packager also requires a nonempty copied bundle. The stubbed
`scripts/linux/tests/test-observant-flatpak-verdict.sh` checks both exit/ref
combinations and an empty bundle without building an image.

- The `.deb` carries a systemd unit, enabled at install, and a ufw profile.
  **`/etc/omni-accelerant/observant.toml` is not a conffile, on purpose** (why: *What the
  .deb does on install*, under *Installing it*).
- The unit is sandboxed; its comment names what stays open for the camera, the RAM check and
  GStreamer's ORC (its score: *Tests*).
- On riscv64 it writes the `.deb` and the tarball only, built natively on the board in that
  board's own riscv64 `:latest` (a 16 KiB-page Pi cannot emulate it): the freedesktop runtime
  has no riscv64 build and no AppImage runtime is staged for one. No CI lane builds it;
  `web.yml` uploads all four for x64 and arm64.
- `package/*` is pinned to LF in `.gitattributes`, because those files land on the target
  verbatim.

Install it with `sudo apt install ./omni-observant_<version>_<arch>.deb`, or anywhere else
with `sudo ./omni-observant-<version>-<arch>.AppImage --install`, then open
`http://<host>:8080/` from any browser on the network (*Installing it*).

Everything it serves is on that one port, plain HTTP:

| Path | Answers |
| --- | --- |
| `/` | the web app; its Stream page plays the camera and shows the cat's status, visits and last arrival |
| `/healthz` | JSON: `ok`, or `false` with the `problem`; the seconds since the last frame and model run (`frame_age_s`, `model_age_s`); the build (`version`), the browser tabs on the stream (`viewers`), the other ObservANT cameras (`peers`), the privacy filter (`privacy`: `off` or `pixelate`), whether the picture is too dark to detect anything (`dark`: the model then idles, and `ok` stays) and `stats`, sampled every 2 s: `capture_fps`, `model_ms` per run, `model_runs_per_s`, `cpu_percent` of one core, `cores`, `rss_mb`, `load_1m`, `temperature_c` and `uptime_s` (the CPU, memory, load and temperature from `/proc` and `/sys`, so `null` off Linux); the live camera, its `frame` size and rate, the engine that runs the model (`backend`, `execution_provider`; `null` without a detector), `model_runs`, `rotate`, `score`, and under `detection` the watched `in_view`, `last_seen`, `visits`, `last_score`, `recent` visits, the newest `clip`'s arrival and every kept one's (`clips`), and the `boxes` drawn now, as fractions of the picture |
| `/visits` | JSON: every visit of the last 30 days, newest first, as `[arrival, stay in seconds]` (`null` while still in view), and `days`; read by the Stream page's *Visits* panel, which counts them per day and per hour in the viewer's time zone (2026-10-15). Kept in `visits.json` beside `recent`, at most 10 000 visits; a file from before starts from its `recent` |
| `/snapshot.jpg` | the latest frame, boxes drawn; encoded once per frame however many ask |
| `/arrival.jpg` | the frame the last arrival was confirmed on; `?t=<arrival time>` that arrival's own, of the last five; `404` until a cat has come, or once that arrival's is dropped |
| `/arrival.mp4` | the last arrival as an H.264 clip, 3 s before it to 7 s after; `?t=<arrival time>` that arrival's own, of the last five; byte ranges answered; `404` until one is encoded, or once that arrival's is dropped |
| `/settings` | `GET`: the `name`, `rotate`, `score`, `ignore` and `classes` the settings page can change, and the `privacy` filter, which locks `classes`. `POST` any of them as JSON (`application/json` only), e.g. `{"rotate": 90}`: 0, 90, 180 or 270 degrees clockwise, a `score` from 0.05 to 0.95, a name of up to 64 characters, up to 16 spots marked "not a cat" as `[x1, y1, x2, y2]` fractions of the picture (`{"ignore": []}` forgets them), and the watched `classes`, one to all 80 COCO names (`{"classes": ["cat", "dog"]}`) |
| `/webrtc-ws` | the WebRTC signalling, forwarded to the producer's own server on loopback `:8443`; at most `max_viewers` tabs at once (8), `503` for one more; a tab that vanished without closing, a laptop asleep, frees its place within about 2.5 min (TCP keepalive, 2026-10-14) |

**Only ObservANT's own page may act** (2026-10-13). `/webrtc-ws` and a `POST /settings`
answer `403` when a browser's `Origin` is not the address the request was sent to, so another
site's page cannot open the camera or change it. A tool such as curl, which sends no
`Origin`, passes, and reads stay open to the other ObservANT cameras' pages.

**Every request must name the board by a local address** (2026-10-14): an IP, a name without
a dot, or one ending in `.local`, `.lan`, `.home`, `.internal`, `.home.arpa` or
`.fritz.box`, else `403`. Before, only acting requests were checked, so a website that pointed
a public name at the board (DNS rebinding) could read `/snapshot.jpg` and the clips as its
own. A reverse proxy under a public name goes into `allowed_hosts` in `observant.toml`.

**At most 128 connections at once, and a request head within 10 s** (2026-10-14), so a device
that opens more, or holds sockets without sending, no longer uses up the service's files; the
129th is closed unanswered until one frees.

**A model that keeps failing shows** (2026-10-14). After three failed runs in a row `/healthz`
says `ok: false` with `problem: "the model fails: …"`, so the Home Assistant outage alert
fires. Each failed run clears the drawn boxes, so none stays sharp under the privacy filter;
the journal gets the first failure and then one line a minute.

**The Camera page changes ObservANT while it runs** (2026-10-13): the web app's own page in
the bottom bar, for a board that is easily moved or a spot with false alarms. The Stream page
carries the same ⟲ and ⟳ beside the camera's name (2026-10-16), so a picture on its side is
turned where it is seen; both post `{"rotate": …}` to `/settings`, which the camera keeps in
its `settings.json`, so every device keeps its own.
- ⟲ and ⟳ turn the picture a quarter each way. ObservANT turns it itself, before the model
  sees it, so detection, `/arrival.jpg` and the clips turn with the stream. The running
  capture follows on its next frame, with no restart and no reconnect. At 90 and 270 the
  upright picture is bordered into the frame, black at its sides, instead of stretched: until
  then a quarter turn squeezed a 4:3 picture into 4:3 the other way round, and a cupboard
  looked square. A Pi camera turned a quarter (`rpicam-vid` or libcamera) captures at
  480x360, which its ISP scales for free, so only the borders are added (2026-10-14):
  resampling the turned 480x640 cost a Pi 20 % of a core, the borders 3 %. Turning such a
  camera between landscape and portrait restarts its capture once, about a second; a USB
  webcam keeps its size and turns live.
- A slider sets the detection score, how sure the model must be before a cat counts, from the
  next model run. Higher means fewer false alarms, lower finds a cat in poor light. Under it
  the page names the last detection's score ("Last detection: 34 %"), real or false, so the
  slider can go just above a false one.
- **"Not a cat"** (2026-10-14) appears under the preview while a box is drawn. It marks the
  boxed spot, such as a drying rack, as no cat: a detection that overlaps it by more than half
  (intersection over union 0.5) is then dropped before it counts, is drawn or scores. A real
  cat in front of it still counts, since its box differs. The marked spots show grey over the
  preview; "Watch again" forgets them all, and so does turning the picture, as they no longer
  fit it.
- **"Recent detections"** (2026-10-14) lists the latest five arrivals with their pictures,
  each with "Not a cat", since a false one is seldom on screen when it happens: the test Pi's
  drying rack counted once at 09:09 for under three minutes. Each visit in `/healthz`'s
  `recent` keeps the `boxes` it arrived with, and the button adds those as ignored spots; one
  already ignored reads "Ignored". Visits from before that keep no boxes and are not listed.
- A field renames the camera. The next webhook event, `/healthz` and the web page (within
  5 s) carry the new name; the WebRTC stream's own name, which a GStreamer viewer shows, stays
  the one `observant.toml` gave it at start.
- A preview of `/snapshot.jpg`, reloaded every 3 s, shows the result, and a table what the
  camera runs: its sensor, frame size and rate, whether detection runs, the model's runs and
  the visits counted.

Each change is kept in the state directory (`settings.json`) and wins over the same key in
`observant.toml`, which the service cannot write; a key the page never set still follows the
file. `/settings` takes JSON only, so another site's page cannot change the camera with a
plain form post, and it checks a whole post before it applies any of it. On a page that is
not an ObservANT camera's own, the Camera page says no ObservANT answers.

**The web build carries `/app/`'s models (TP-W8.10).** The packager stages into its copy the same mirror the docs
site's `/app/` gets (`omni_web_app_mirror`): the detector, SmolLM2-135M and Qwen3-0.6B under `models/`, and the
image's ORT Web under `ort/`. Then it rewrites the licence page's inventory. The owner chose both text models for the
board (2026-12-07). The browser's loader verifies each file with `crypto.subtle`, so the AI and Images pages need
the page over HTTPS (ObservANT's `web_cert` and `web_key`). `test-observant-package.sh` checks that the board serves
the manifests and each model's first file byte for byte.

**The web build ships compressed.** The packager runs the producer's `--precompress` over its
copy of the web build, so each file the server gzips has a zopfli `.gz` beside it: about 5 %
smaller than the server's own gzip, and nothing to compress on the board. A first visit from a
phone on the LAN is 4.46 MB on the wire, about 4.62 MB before (the test Pi, 2026-10-12); over
loopback 3.75 MB, 3.93 before. The gap is Flutter's renderer: `skwasm_heavy` (2.2 MB gzipped,
its own codecs inside) instead of `skwasm` (1.5 MB), because plain HTTP at a LAN address is no
secure context (*What a browser downloads*); only a certificate the phones trust would change
that. The copy leaves out what no browser fetches from this build: the
`*.symbols` debug maps, and the `wimp` and `webparagraph` renderers, which Flutter's loader
fetches only when the `_flutter.loader.load` call in `flutter_bootstrap.js` asks for them; the
packager stops if it ever does. The .deb is 88 MB, 81 MB before.

## Where it runs

The owner's cameras on the ObservANT package, as their `/healthz` reported them on 2026-10-15
(himbeergsaelzweckle on 2026-10-16). Each serves its page on `http://<host>:8080/`
(`http://himbeergsaelz.local:8080/` and so on) and keeps its own rotation in its
`settings.json`: turn a camera with ⟲/⟳ on its own Stream page, and the table's "turned"
follows.

| Host | Board | Camera | Version | Updates | One detection |
| --- | --- | --- | --- | --- | --- |
| the test Pi ("Cat Cam Büro") | Raspberry Pi 5, Debian 13 | imx219 (CSI), turned 180° | 2.1.0 | nightly, from the releases | 0.26 s |
| tabblscatcam ("Cat Cam Futtertrog") | Raspberry Pi 5, Debian 13 | Camera Module 3, imx708 (CSI), turned 270° | 2.1.0 | nightly, from the releases | 0.30 s |
| himbeerGsaelz (since 2026-10-15) | Raspberry Pi 3 Model B, Debian 13 | Camera Module 3 Wide, imx708_wide (CSI), turned 180° | 2.1.0 | nightly, from the releases | 2.05 s |
| himbeergsaelzweckle (since 2026-10-16) | Raspberry Pi 4 Model B (8 GB), Debian 13 | Camera Module 3 Wide, imx708_wide (CSI), turned 180° | 2.1.0 | nightly, from the releases, as a user install (no sudo) | 0.91 s |
| mintberrycrunch ("Mintberry Cat Cam") | SpacemiT K3 (riscv64), Ubuntu 26.04 | Logitech C270 (USB) | 2.1.0 | by hand: built on the board, since no release carries riscv64 | 0.59 s |

- **The first release reached a camera by itself.** v2.1.0 was published at 22:32 on
  2026-10-15. The test Pi's `omni-observant-update.service`, started by hand a minute later,
  downloaded its `.deb`, checked it against `SHA256SUMS`, installed it over 2.0.0, and the
  service came back with its 155 visits; a second run said "2.1.0 is up to date".
  tabblscatcam did the same from its timer alone at 03:37 on 2026-10-16 and came back with all
  224 visits.
- **himbeerGsaelz's config says `inference = "on"`.** A 1 GB Pi 3 reports 905 MiB, and 2.1.0's
  `auto` skips the model below 1024 MiB; 2.2.0's `auto` takes 768 MiB (OxidANT
  f8a2dfc), so a new Pi 3 detects without the setting. Its model runs at 2 s, about seven times
  the Pi 5's, but only while something moves.
- **himbeergsaelzweckle is a user install**, because no sudo password was at hand (*Without
  sudo* under *Installing it*; its field test below). The first real release to reach it will be
  the one after 2.1.0.
- A Pi Zero 2 W ran the earlier container shape, not this package, and so did a Pi 4 before
  himbeergsaelzweckle ([the board table](camera-webrtc.md#cat-detection-stream-rust-native) under *Cat
  detection stream*).
- **Every camera lists the other four as `peers`** (2026-10-16), so each one's Stream page shows
  all five. The list sits in each camera's `observant.toml`; a new camera goes into all of them.
- **Two updates, two owners.** ObservANT updates itself nightly from the releases (*Updates from
  the releases*); the boards' operating systems update weekly through ANTfrastructure's Ansible
  run (`third_party/ANTfrastructure/linux/ansible/README.md` there), which reboots a board only when its kernel asks for it.
  The Pi 4's camera came back by itself after such a reboot on 2026-10-16.
- **A camera added or moved goes into this table**, with what its `/healthz` says.

## Installing it

**A new camera in five steps**, on a Raspberry Pi or any Debian or Ubuntu board (arm64 or amd64):

1. Flash the board, give it a name, and copy your SSH key to it
   (`ssh-copy-id <user>@<host>.local`). Attach the camera.
2. Fetch the newest release's package and check it, on the board:
   ```bash
   v=$(curl -fsSLI -o /dev/null -w '%{url_effective}' https://github.com/Kataglyphis/OmniAccelerANT/releases/latest | sed 's|.*/tag/v||')
   arch=$(dpkg --print-architecture)
   base=https://github.com/Kataglyphis/OmniAccelerANT/releases/download/v$v
   curl -fsSLO "$base/omni-observant_${v}_${arch}.deb" && curl -fsSLO "$base/SHA256SUMS"
   sha256sum --check --ignore-missing SHA256SUMS
   ```
3. `sudo apt install ./omni-observant_${v}_${arch}.deb`. The service starts, finds the
   camera by itself (`camera = "auto"`, below) and comes back after every reboot; the
   nightly update timer keeps it on the newest release from then on (*Updates from the
   releases*). With ufw on, `sudo ufw allow OmniObservANT`.
4. Open `http://<host>.local:8080/`. Turn the picture upright with ⟲/⟳ beside the camera's
   name on the Stream page, and name the camera on the Camera page; until then it shows its
   host name. Each camera keeps both in its `settings.json`.
5. Add the camera to *Where it runs* above.

**Without sudo**, the tarball beside the `.deb` installs for the calling user instead of step 3.
The user needs the `video` group, which Raspberry Pi OS and Debian give the first user:

```bash
curl -fsSLO "$base/omni-observant-${v}-linux-${arch}.tar.gz"
sha256sum --check --ignore-missing SHA256SUMS
tar -xzf "omni-observant-${v}-linux-${arch}.tar.gz"
./omni-observant/observant --install --user
```

It copies the bundle to `~/.local/opt/omni-observant` and sets up `omni-observant.service` and
the nightly `omni-observant-update.timer` under the user's systemd, with linger, so both start
at boot without a login. The settings are the user's own
`~/.config/omni-observant/observant.toml` (mode 600); the visits and `settings.json` live in
`~/.local/state/omni-observant/`. `--no-autostart` and
`~/.local/opt/omni-observant/observant --uninstall --user [--purge]` work as for the system
install. It refuses root, and refuses beside a system-wide install, since both would serve port
8080. Moving to the `.deb` later: `--uninstall --user`, step 3, and copy `settings.json` and
`visits.json` to `/var/lib/omni-observant/` (owner `omni-observant`).

**The AppImage either runs or installs.** Started plainly, it runs ObservANT in the foreground
as the calling user, which needs the `video` group. `--install` copies it to
`/opt/omni-observant` and sets up the same service as the .deb:
- the unit goes to `/etc/systemd/system`, and `omni-observant` to `/usr/local/bin`;
- `--no-autostart` leaves the service disabled;
- running it again with a newer AppImage upgrades, keeping the settings and the enabled or
  disabled state;
- `omni-observant --uninstall [--purge]` removes it;
- `--install --user` installs for the calling user instead, with no root (*Without sudo* above).

The installer is `libexec/observant-install` in the bundle (`package/observant-install` in the
tree), so the tarball's `sudo ./observant --install` does the same. It refuses while the .deb
is installed; the .deb's `postinst` calls its `setup` step too, and uses it to create the
user. Without FUSE, set `APPIMAGE_EXTRACT_AND_RUN=1`.

**The flatpak starts at sign-in, not at boot, and takes USB cameras only.** Install it with
`flatpak install ./omni-observant-<version>-<arch>.flatpak`; a desktop without the
freedesktop runtime it names fetches that from Flathub. Start it with `flatpak run
org.kataglyphis.omni-observant`.
- It runs the same bundle, from `/app/observant` on the image's freedesktop runtime, in a
  sandbox that has the network, every device (`--device=all`, as the app's flatpak has) and
  the host's `~/.config/autostart`.
- Its command, `package/flatpak-omni-observant`, seeds a per-user
  `~/.var/app/org.kataglyphis.omni-observant/config/omni-accelerant/observant.toml` from the
  template on the first run and writes the sign-in entry. `flatpak run
  --command=omni-observant org.kataglyphis.omni-observant --autostart off|on` switches it.
- A flatpak cannot carry a systemd unit, so it starts when the user who ran it once signs in,
  never at boot.
- It cannot use a Raspberry Pi camera: `rpicam-vid` is a host tool the sandbox cannot see,
  and the image's libcamera cannot drive a Pi 5. On a Pi, use the .deb or the AppImage.

**What the bundle carries.** Everything lives in `/opt/omni-observant`:
- the producer;
- the GStreamer plugins it uses (`rswebrtc` and its WebRTC/DTLS/SRTP stack included), and
  NSS's crypto modules beside `libnss3`;
- the image's chain ONNX Runtime, proved by the hub's G6 census before packaging;
- `deim_dfine_n_coco.onnx` (Apache-2.0; its license and notice in `share/doc/omni-observant/`);
- the web build;
- the image's own loader, glibc and GCC 16 `libstdc++`. The chain ORT needs `GLIBC_2.43` and
  `GLIBCXX_3.4.36`, which no current distro ships.

The `observant` launcher runs the producer through that loader with `--library-path`, never
`LD_LIBRARY_PATH`, so a child it starts, such as the host's `rpicam-vid`, keeps the host's
libraries. libcamera is the one library left to the host, because its IPA and tuning files
must match the host kernel.

**What the .deb does on install.**
- It creates the `omni-observant` system user and adds it to `video` and `render`.
- It enables and starts `omni-observant.service`, so ObservANT comes back after a reboot and
  after any exit of its own (`Restart=always`). The unit starts after `time-sync.target`, so
  on a board without a clock, where a time-wait-sync service is enabled, the first visit is
  not stamped with yesterday's time.
  - `systemctl disable --now omni-observant` turns that off, and upgrades keep the choice.
  - `OMNI_OBSERVANT_AUTOSTART=0` on the first install leaves the service disabled.
- `setup` writes `/etc/omni-accelerant/observant.toml` only when it is absent (the first
  install), with every setting commented out; nothing overwrites it.
  `omni-observant --print-config` shows the settings in effect.
  - Only root and the service's group read it (`640 root:omni-observant`), because a
    `notify_url` can carry a webhook's secret. An install before 2026-10-13 wrote it
    world-readable; the next upgrade takes other users' read away and keeps its content.
  - **It is deliberately not a conffile.** dpkg asks about an edited conffile on every upgrade
    that changes it (keep or replace), and over SSH or in an unattended upgrade nobody
    answers, so the install hangs. Found on the test Pi, 2026-10-05.
  - `apt purge` removes it.
- `sudo ufw allow OmniObservANT` opens `8080/tcp` and the WebRTC range `40000:40099/udp`.

## Cameras

**How it picks a camera** (`camera = "auto"`), in this order:
1. A Raspberry Pi camera through the host's `rpicam-vid`. The image's libcamera
   cannot drive a Pi 5, which is why the host tool goes first.
2. `libcamerasrc`.
3. A USB webcam (`uvcvideo`), MJPEG when it offers no raw format.
4. A test pattern as a stand-in, which re-probes every 30 s, so a camera plugged
   in later is picked up.

## Detection, visits and `/healthz`

`/healthz` (fields: the endpoint table under *The ObservANT package*) gives `last_seen` in Unix
seconds and the latest 20 visits, newest first (`recent`: `arrived`, and `stayed_s` once the
cat has left). A quick look without WebRTC:
`curl -o cat.jpg http://<host>:8080/snapshot.jpg`.

**`ok` is `false` when the camera does not deliver** (2026-10-13), and `problem` says why:
"waiting for the first frame", "no frame for 25 s" after 20 s without one, or "no camera
found, streaming a test pattern". Until then `ok` was always `true`, so a monitor saw an
ObservANT whose camera had gone as healthy. The Stream page and the Camera page show the
problem in orange above the cat.

**A box over nearly the whole picture is not a cat** (2026-10-17, owner): a detection that
covers more than `max_box_area` of the frame (default 0.9) is dropped before it can count, as
one over a "Not a cat" spot is. Eight of the test Pi's last 20 visits on 2026-10-16/17 were such
boxes, 0.95 to 0.99 of the frame at scores near 0.3; a cat close to the lens fills about 0.7.
`max_box_area = 1` keeps every box.

**Counting.** A cat counts after two detections in a row and is out of view after about 3 s
without one, so a lone hit near the score threshold draws no box and logs nothing. Its visit
ends a minute after its last sighting (2026-10-14): a cat back sooner, from behind the sofa or
the feeding bowl, continues the visit and is not announced again. At the feeding trough one cat
walking about had made 21 visits in an hour, 10 to 90 s apart. The departure event and
`stayed_s` come a minute later now, and `stayed_s` counts from the first sighting to the last.

**Model pacing.** While nothing moves and no cat is in sight the model runs only every 5 s
(`idle_inference_fps`), and not at all while the picture is black; motion brings back
`inference_fps`, and `/healthz` counts the runs (`model_runs`). On a Pi 5 that took a still,
empty scene from 74 % to 12 % of a core, and a dark room at night to 2 %. A cat in view that
does not move, asleep or a false one, is looked at half as often (2026-10-13): the test Pi's
drying rack, counted as a cat at 0.34 all afternoon, went from 69 % to 36 % of a core. Leaving
is motion, so the cat is out of view as fast as before. `inference = "auto"` turns the model
off below 768 MiB of RAM: a 512 MB Pi Zero 2 W reports about 430 MiB, a 1 GB Pi 3 905 MiB. It
was 1 GiB until 2026-10-15, which kept the Pi 3 from detecting at all.

**A cat must move to arrive** (2026-10-14). A detection starts a visit only where the picture
changed in the last 10 s, in at least two 8-pixel blocks inside its box or one block around
it, so a still object the model takes for a cat, like the test Pi's drying rack (92 "visits" by
13:40 on 2026-10-13), can no longer start one. Once a cat is in view, every detection keeps its
visit going, so a cat that sits down or falls asleep stays counted. What the camera sees as it
starts counts as just arrived, so a cat already there when the service starts is counted then.
The motion comes from the same 2 Hz looks that pace the model; with that pacing off
(`idle_inference_fps` at or above `inference_fps`, or `inference_fps = 0`), every detection
may start a visit, as before.

A live `/healthz` from the test Pi (2026-10-14), its lists cut to two entries each and the
peers' addresses left out:

```json
{
  "camera": "Raspberry Pi camera via rpicam-vid (imx219 [3280x2464 10-bit RGGB] (...))",
  "detection": {
    "boxes": [],
    "clip": 1791965878,
    "clips": [1791965878, 1791961744],
    "in_view": false,
    "last_score": 0.6694751977920532,
    "last_seen": 1791965880,
    "recent": [
      { "arrived": 1791965878, "boxes": [[0.001, 0.693, 0.608, 1.0]], "stayed_s": 0 },
      { "arrived": 1791961744, "stayed_s": 172 }
    ],
    "visits": 154
  },
  "frame": { "fps": 30, "height": 480, "width": 640 },
  "frame_age_s": 0,
  "inference": true,
  "model_age_s": 0,
  "model_runs": 2146,
  "name": "Cat Cam Büro",
  "ok": true,
  "peers": ["http://<other-cat-cam>:8080", "http://<third-cat-cam>:8080"],
  "problem": null,
  "rotate": 180,
  "score": 0.25,
  "version": "2.0.0 (e7a7957)",
  "viewers": 0
}
```

Before the first cat, `last_score`, `last_seen` and `clip` are `null`, and `clips` and
`recent` are empty.

`model_runs` counts since the service started. `visits`, `last_seen`, `last_score`, `recent`
and `/arrival.jpg` survive a restart: the service keeps them in `/var/lib/omni-observant`, its
systemd state directory, on every arrival and departure and once more when it stops. A visit
the stop cut short is closed at the cat's last sighting when the service starts again; after a
power cut, which writes nothing, at the last arrival or departure written. The flatpak keeps
them in its own `~/.var/app/…/.local/state`, the Windows ObservANT in
`%LOCALAPPDATA%\omni-observant`.

The Stream page reads the same `/healthz` every 5 s while it shows, and at once when it comes
back from another tab (`DetectionStatusLine` in `lib/Pages/StreamPage/detection_status.dart`). Under the
video it puts ObservANT's `name`; "Cat in view", "Cat last seen: 14:32" or "No cat seen yet",
in English or German; the three latest visits ("Recent visits: 14:32 (3 min) · 11:05 (10
min)"; one still going on has no stay yet); and from the first visit on the last arrival's
picture. Its URL carries the visit count (`/arrival.jpg?visit=3`), not `last_seen`, which
moves on every model run while a cat stays, so the page fetches the picture once per visit. On
the photo, with the cat in view for 35 s, headless Chrome sent seven `/healthz` requests and
one `/arrival.jpg` (2026-10-12). Served from anywhere else, where `/healthz` is no
ObservANT's answer, it shows only the title.

Since 2026-10-14 the page also:
- says "Camera unreachable since 14:32" in orange once an ObservANT camera that answered stops
  answering, and keeps what it said last, its name, visits and picture;
- folds out the whole visit log ("All 20 visits") under the three latest;
- shows each earlier video with its arrival's picture (`/arrival.jpg?t=`), so the right one is
  found at a glance;
- **closes the video in a tab hidden for a minute.** ObservANT encodes for each viewer, so a
  forgotten tab cost a core's share all night; a glance at another tab keeps the picture, and
  showing the tab again opens a new session at once.

**A tab you come back to plays again** (2026-10-14). The owner's old tab stayed on "Der
Videostream wird ausgehandelt" while a new one played: after a laptop sleeps or the Wi-Fi
changes, the browser can hold a signalling socket that looks open and carries nothing, and
gstwebrtc-api reconnects only on a close event, which never came, so the page asked a dead
socket for a stream. Reproduced in headless Chrome through a proxy that silences the page's
open connections and keeps new ones working. Three guards now:
- a tab that was hidden long enough to close its session rebuilds the signalling connection
  when it shows again, before it asks for a stream;
- a session without a first frame within 15 s rebuilds it too. The view counts a session as
  streaming at the video element's `loadeddata`, not when the stream object arrives: that comes
  with the camera's offer, before ICE has connected, so a network that lets no media through
  showed a bare black picture;
- a picture whose decoded-frame count stands still for 10 s while streaming in a visible tab
  (the camera restarted behind the dead socket) closes the session and rebuilds it.

The cat line's and the overview's requests give up after 8 s, so one on a dead connection no
longer waits for minutes. Measured: back after 75 s with the socket silenced, the video played
again within 3 s; with the service restarted after the return, 9 s after it.

**An overview of the other ObservANT cameras** (2026-10-14). List them in `observant.toml` as
`peers`, each one's origin, on every ObservANT:

```toml
peers = ["http://192.168.1.51:8080", "http://192.168.1.45:8080"]
```

The Stream page then shows a card per peer under its own cat: the peer's name, a picture
refreshed every 10 s, and its cat line, or "Not reachable"; a tap opens that ObservANT's page.
A peer answers this page's reads (`/healthz`, `/snapshot.jpg`, `/arrival.jpg`,
`/arrival.mp4`) with `Access-Control-Allow-Origin` and `Cross-Origin-Resource-Policy:
cross-origin` only when it lists this page's origin among its own `peers`; nothing else, and
no page outside the list, gets those headers. So list them both ways, and by the address the
browser uses.

## Arrival picture, video and webhook

**It can tell you the cat came.** Set `notify_url` in `observant.toml` and the service POSTs a
JSON event there whenever a cat arrives or leaves:

```json
{"event": "arrived", "name": "ObservANT", "time": 1791763273, "class": "cat",
 "detections": 2, "best_score": 0.76, "snapshot": "/arrival.jpg"}
{"event": "clip", "name": "ObservANT", "time": 1791763273,
 "best_score": 0.76, "clip": "/arrival.mp4", "snapshot": "/arrival.jpg"}
{"event": "left", "name": "ObservANT", "time": 1791763375, "stayed_s": 42,
 "arrived": 1791763273, "best_score": 0.76}
```

The departure is posted a minute after the cat was last seen, so its `time` lies that much
after `arrived` plus `stayed_s`.

`/arrival.jpg` is the frame the arrival was confirmed on, boxes included, so a notification can
show what triggered it. Each of the last five arrivals keeps its own, `/arrival.jpg?t=<time>`
(2026-10-13), as the clips do: until then a false visit a minute later replaced the picture a
cat's notification showed.

A Home Assistant webhook trigger takes the events as they are: its URL
`http://<home-assistant>:8123/api/webhook/<id>` is the `notify_url`, and `trigger.json.event`
tells arrival from departure. https works too. Deliveries run on a thread of their own with a
5 s timeout. A failed one is tried again after 5 s, 15 s, 45 s and 2 min, so a Home Assistant
restart loses no visit; the events stay in order, and one older than ten minutes is dropped,
since a notification that late helps nobody. The log names only the URL's scheme and host,
because a webhook's path is often its secret.

**Each arrival is a 10 s video too.** The capture thread hands every annotated frame to
`clip.rs`, which keeps one in three (10 fps of the 30) for the last 3 s as buffer references,
so nothing is copied. An arrival takes those and the next 7 s to a thread of its own, which
encodes them with `openh264enc` at 800 kbit/s (about 1 MB a clip at 640x480), `h264parse` and
`mp4mux faststart=true`, so the index comes first and a browser starts playing at once.
`/arrival.mp4` serves it with byte ranges, which Safari's `<video>` needs; `/healthz` names the
newest one's arrival as `detection.clip`; and `notify_url` gets a `clip` event once it is
written, with the arrival's `time` and `best_score`. A second arrival during a clip's 7 s gets
a clip of its own (2026-10-13): up to three record at once and share their frames, and two
finished ones wait for the encoder.

**The last five clips stay addressable by arrival**, as `clip-<time>.mp4` in the state
directory, across a restart too: `/arrival.mp4?t=<time>` serves that arrival's own, and `404`
once it is dropped, never a newer one. A false visit right after the cat (33 of them on
the test Pi's morning of 2026-10-12) would otherwise have put its clip behind the cat's
notification. The arrival event carries the visit log's own time, the one the clip is kept
under. The Stream page links the newest clip by its time once `detection.clip` is the newest
visit, so it never offers the previous cat's clip, and lists the other kept ones beside it
("Earlier videos: ▶ 18:07 ▶ 18:05", from `detection.clips`).

**Measured on the test Pi.** The packaged service, run on the cat photo at 30 fps (2026-10-12),
confirmed the arrival at 16:21:40 and served the clip at 16:21:47: seven seconds of
post-roll, and encoding and writing in under one. It was H.264 Constrained Baseline, which
every phone and browser plays, 640x480 at 10 fps, 78 frames (the pre-roll was short, as the
instance had just started) and 603 kB; `/arrival.mp4` answered `Range: bytes=0-99` with
`206`. With its own camera that evening (18:03 to 18:08) six arrivals of the drying rack at the
bottom of the frame made one clip each, the full 100 frames, of 108 to 182 kB: a still room
compresses far below the bitrate's ceiling. Memory plateaus rather than grows: forty 100-frame
640x480 encodes in a row (a release build, 0.6 s each) held the process at 70 MB from the
sixth on, glibc keeping the freed frames for the next clip, and the live service sat at 282 MB
for 20 minutes after fourteen arrivals, that plateau plus the model's.

`clip_seconds` sets the length (0 records none). Frames wait in memory until encoded, about
46 MB for 10 s, which is why the setting stops at 60. The package bundles `isomp4` for
`mp4mux` (`openh264` and `videoparsersbad` were in it already); a GStreamer without one of the
three records no clip and says which at start. `test-observant-package.sh` checks that the
photo's arrival yields one, that it is an MP4 that answers a byte range, that its event
reaches the webhook, and that a restart keeps it.

## Home Assistant

**A phone notification with the picture, through Home Assistant.** This automation sends an
arrival to the Home Assistant companion app, with `/arrival.jpg` as its image and the live page
behind a tap. Running on the test Pi since 2026-10-12 (Home Assistant 2026.10.1):

```yaml
# automations.yaml; both values live in secrets.yaml, so this file can be committed.
- id: catcam_arrival_notification
  alias: Katze ist da (Cat Cam)
  mode: parallel        # the clip's update must not wait behind the arrival's run
  triggers:
    - trigger: webhook
      webhook_id: !secret catcam_webhook_id   # notify_url ends in this
      allowed_methods: [POST]
      local_only: true
  variables:
    catcam: !secret catcam_base_url           # e.g. http://<cat-cam-host>:8080
    video: "{{ trigger.json.event == 'clip' }}"
  conditions:
    - condition: template
      value_template: >-
        {{ trigger.json.event in ['arrived', 'clip']
           and (trigger.json.best_score | float(0)) >= 0.45 }}
  actions:
    # The arrival sends the picture; its clip, some seconds later, updates the same notification.
    - action: notify.mobile_app_<phone>
      data:
        title: "🐱 Katze ist da"
        message: >-
          {{ trigger.json.name }}: um
          {{ trigger.json.time | timestamp_custom('%H:%M') }} gesehen,
          {{ ((trigger.json.best_score | float(0)) * 100) | round(0) | int }} % sicher.
        data:
          image: "{{ catcam }}/arrival.jpg?t={{ trigger.json.time }}"
          clickAction: >-
            {{ catcam ~ ('/arrival.mp4?t=' ~ trigger.json.time if video else '/') }}
          tag: catcam-arrival
          alert_once: true
```

- **A webhook id is a password.** Generate it (`python3 -c 'import secrets;
  print("catcam-" + secrets.token_urlsafe(24))'`) and keep it out of git.
- **Notify above 0.45, count from `score`.** On 2026-10-12 a white object at the bottom of
  the test Pi's frame made 33 "visits" between 0.26 and 0.44, and a real cat at the feeding
  trough scored 0.72 (2026-10-14). The condition keeps those off the phone while the visit log
  still counts them; raising `score` instead would drop them from both. It is not enough on its
  own: at 21:57 the same object scored 0.65 and reached the phone (BACKLOG, *False arrivals*).
  For a spot like that, raise that one camera's `score` above the false object's on the web
  app's Camera page (since 2026-10-13): it applies at the next model run, needs no SSH, and
  leaves the other cameras as they are.
- **The companion app's `minimal` build has no push service.** It receives notifications only
  over its own connection to Home Assistant, so set *Persistent connection* to *Always* in its
  server settings; the `full` build gets them through Firebase. A push while the app is not
  connected fails with `not connected to local push notifications` and is gone, so the test Pi's
  automations send each notification three times a minute apart under one `tag` with
  `alert_once: true`, and `continue_on_error` on the call: a repeat replaces a delivered one
  silently and reaches a phone that reconnected. Each run then lasts about two minutes, so give
  `mode: parallel` a `max` well above its default of 10: on the morning of 2026-10-14 three
  cameras' arrivals, clips and departures overran it and Home Assistant dropped 30 events
  (`Maximum number of runs exceeded`), their counts included. The test Pi runs `max: 40`.
- **The picture loads from the phone,** so `catcam_base_url` must be an address the phone can
  reach: an IP or a name its network resolves, not loopback.

A test arrival posted to that webhook reached the owner's phone on 2026-10-12.

**The same notification learns when the cat left.** The departure (a minute after the last
sighting, *Detection, visits and `/healthz`*) names the arrival it ends (`arrived`) and that
arrival's `best_score`, so an automation that lets `left` through its condition too
(the test Pi's does; the one above does not) takes it under the same 0.45 and updates the
notification by its `tag`: "Katze war da … War 4 Min. da." A clip event carries `stayed_s` too
when the visit was over before its clip was encoded; with a visit lasting a minute past the
last sighting and a clip of at most 60 s, that hardly happens. The test Pi's automation keeps the
last departure in an `input_text` (`"<arrival time> <seconds>"`), so its minute-apart tries of
an arrival keep the stay a departure in between added.

**At 21:00 a summary.** Each notified arrival appends its time to another `input_text`, which
the midnight reset clears with the day's counter, and a time trigger sends "Heute 2
Katzenbesuche: 07:12, 18:30." or "Heute keine Katze gesehen." under a tag of its own.

**More than one ObservANT.** Each posts to a webhook of its own, and one automation takes them
all: a webhook trigger per camera with an `id`, and variables that map that id to the camera's
base URL (both in `secrets.yaml`), its video sensor and the place a notification names ("Katze
ist am Futtertrog"). The `tag` carries the id (`catcam-arrival-<id>`), so one camera's
notification never replaces another's, and the stay is kept as `"<id> <arrival> <seconds>"`.
The counters count both, and the summary names the place with each time ("21:57 Büro, 22:30
Futtertrog"). A second `rest` entry polls the other camera's `/healthz`, and the outage alert
watches both online sensors, under one tag per camera. Since 2026-10-12 the test Pi's Home
Assistant takes its own cat cam ("Cat Cam Büro", on loopback) and tabblscatcam's ("Cat Cam
Futtertrog", a second Pi 5 with a Camera Module 3); a departure posted from tabblscatcam to its
webhook updated that camera's notification and stay.

**Statistics and an outage alert, from `/healthz`.** Home Assistant's `rest` integration polls
`http://127.0.0.1:8080/healthz` every 30 s when it runs on ObservANT's host:
`detection.in_view`, `detection.last_seen`, `detection.visits`,
`detection.recent[0].stayed_s` and `ok` become sensors, and with ObservANT unreachable they all
turn `unavailable`. On the test Pi (2026-10-12):
- the arrival automation increments two counters, *today* and *total*, so they count only what
  reached the phone; a template sensor with `state_class: total_increasing` mirrors *total*,
  which lets a `statistics-graph` card draw visits per day, and a time trigger resets *today*
  at midnight;
- `binary_sensor.cat_cam_online` unavailable or off for five minutes sends "ObservANT offline",
  and its return after such an outage sends "ObservANT wieder da"; a Home Assistant restart's
  few seconds stay quiet. Stopping `omni-observant` for 5 min 45 s sent the first at 5 min, on
  the dot.
- **Off and unavailable say different things** (2026-10-14). Since `/healthz` reports
  `ok: false` for a camera without a picture, the online sensor is off while ObservANT answers
  but sees nothing, and unavailable only when it does not answer. A sensor per camera keeps
  the reason, and the alert names it: "hat seit 5 Minuten kein Bild (no frame for 300 s)" for
  the first, "antwortet seit 5 Minuten nicht" for the second.

  ```yaml
      sensor:
        - name: ObservANT Problem
          unique_id: catcam_problem
          icon: mdi:camera-off
          value_template: "{{ value_json.problem or 'ok' }}"
  ```
- **A sensor that has no value yet needs `availability`, not `none`.** A `rest` template
  that returns `none` renders the text "None", which a timestamp sensor logs as an invalid
  timestamp on every poll and a duration sensor refuses at load (`ValueError: ... has the
  non-numeric value: 'None'`). A new camera has no sighting yet, and a visit in progress
  has a null `stayed_s`, so `last_seen` and the stay are guarded with `availability`
  templates (`{{ value_json.detection.last_seen is number }}`) and show unavailable instead.

## The Stream page

**An open page survives a restart of the service.** The page sees its producer go and come
back and consumes the new one, with no reload: on the test Pi (2026-10-12) headless Chrome's
video was playing at 30 fps again about 10 s after `systemctl restart omni-observant`, as an
upgrade does it.

**A language or theme change keeps the picture.** Either remounts the video box, and the
stream's state lives outside it: one `WebRTCStreamController` per page load
(`lib/Pages/StreamPage/stream_controller.dart`) registers the signalling listeners once. A
remounted view attaches to the session as it was. A view that comes back after the session's
30 s keep-alive opens a new one at once from the producers the client already knows, because
gstwebrtc-api never repeats a `connected` or `producerAdded` that has fired. A failed session
is retried after 3 s. In headless Chrome on a test pattern (2026-10-12) the video kept counting
about 33 frames a second through a switch to English and back, a theme toggle and two page
changes. Before, a language switch left the box at "Connecting to the signalling server".

**What a browser downloads** (measured on the test Pi, 2026-10-14, Chrome 154 on the LAN): the
first visit 4.5 MB in about 60 requests, the video playing after 3.6 s; every later visit
0.11 MB, the video after 2.9 s, because the server answers each file with an ETag and
`Cache-Control: no-cache`, and an unchanged one costs a `304` without a body. Half of the first
visit is Flutter's renderer, `skwasm_heavy.wasm` (2.2 MB gzipped). Flutter takes the heavy one
when the browser has no native image decoder, and Chrome offers WebCodecs' `ImageDecoder` only
in a secure context, which plain HTTP on a LAN address is not. So over `http://<board>:8080`
every browser gets it; served over HTTPS or from `localhost`, Chrome would take the lighter
`skwasm.wasm`. The app itself, `main.dart.wasm`, is 1.5 MB, the six Roboto files about 0.5 MB.

**Visit statistics** (2026-10-15). A "Visits" button shows the visits of the last two weeks,
today's count, the average stay, and bars per day and per hour of the day, counted from
`/visits` in the viewer's time zone (`lib/Pages/StreamPage/visit_stats.dart`).

**One port reaches it.** The page and the `/webrtc-ws` signalling share `:8080`: the service
forwards the WebSocket upgrade to its own signalling server on loopback `:8443`. Media goes
over host candidates only unless `stun_server` is set, so the stream stays on the LAN. No TLS,
no `serve.sh`, no container.

**A TURN relay needs its credentials** (2026-10-21). Each `turnServers` entry in
`assets/settings/webrtc_settings.json` is `{"urls": "turn:<host>:3478", "username": "<user>",
"credential": "<password>"}`, `urls` a string or a list. Chrome refuses every peer connection
over a TURN URL without both, so an entry missing one is skipped with a log line. The committed
list stays empty: real credentials go into the served copy, `webrtc_settings.json` in `assets/assets/settings/`
under the web root (`build/web` before a deploy, `/opt/omni-observant/web` on a board, where a
package upgrade replaces it), never into a repository. Every viewer's browser receives them, so
give the relay a user of its own.

## Questions on the Stream page

When `/healthz` says `"ask": true`, the Stream page under *Visits* offers **Ask about the visits**: a
question field from ANThology's chat widgets and a **Summarise today** button. They call ObservANT's
[`/ask` and `/summary`](https://github.com/Kataglyphis/OxidANT/blob/develop/docs/observant.md#questions-about-the-visits)
on the page's own origin, with the browser's offset from UTC and the app's language.

- **A camera without a model shows nothing.** So does an older camera, and every native build,
  whose Stream page plays the local webcam and has no ObservANT to ask.
- **An answer appears as the camera decodes it.** The page asks `/ask` for NDJSON lines
  (`Accept: application/x-ndjson`) and fills the bubble piece by piece; a camera that answers whole,
  an older ObservANT, is read as before. `/summary` still answers whole.
- **The answer comes from the visit figures**, not the picture, and a language model can be wrong.
  The panel says so, and *What the model was told* shows the figures behind the last answer.
- An act waits for Approve. When `/ask` answers `approval_needed` (a 202, or its NDJSON line), the panel
  shows the act and its arguments with Approve and Deny. Either goes to `/ask/approve`, and the run goes on there.
  Under an answer the panel names `answered_by`: the camera's own model or its endpoint, with `model`.
- **Failures read as the camera's words**: no model answering, a question already running, a model
  that failed. The stop button closes the request, which cancels the answer on the camera.
- **A camera needs a model named in its config.** An ObservANT package carries no GenAI library
  and no weights, so name an endpoint (`llm_base_url`, `llm_model`) or a chain install through
  `ONNX_GENAI_ROOT` and `llm_model_dir`.
- A camera's overview of its peers offers no questions: `/ask` takes only its own page.

Tests: `test/visit_questions_test.dart` (the conversation and the panel on a fake camera) and, in
Chrome, `test/observant_api_web_test.dart` (the POST, its status and the cancel).

## What it detects

**Cats by default, any of the 80 COCO classes on request** (2026-10-14). `classes` in
`observant.toml` names them (`["cat"]` unless set); the Camera page's "What it detects" adds
one from a menu that filters as you type, or removes one by its chip; the last cannot go. A
change applies at the next model run and stays across restarts. Everything that counts a cat
counts any of them: visits, the webhook events, the arrival photos and clips, the boxes. Each
visit in `/healthz`'s `recent` and each `arrived` event names its `class`, the class of its
best detection; `/healthz` lists `classes`. `all_classes = true` still counts every class. The
privacy filter keeps every watched class sharp, so watching `person` shows people. While it is
on, only `observant.toml` sets the classes: the Camera page shows them without the editor,
`POST /settings` refuses other ones, and classes a page saved earlier give way at the next
start (2026-10-14).

## Stats for developers

**A "Stats" button under the camera's name** (2026-10-14) opens a panel that refreshes every
2 s while open: what ObservANT delivers and costs (`/healthz`'s `stats`: frames per second
against the configured rate, the model's time per run and runs per second, its CPU share of
one core, the cores, memory, the 1-minute load, the board's temperature, how long it has run,
the viewers) and what this browser makes of the stream (frames per second received, the
picture's size, frames dropped so far). Closed, it polls nothing.

## The privacy filter

**For showing ObservANT in public without showing the home** (2026-10-14). With
`privacy = "pixelate"` in `observant.toml`, everything but the detected animals leaves the
camera as coarse blocks: 32 pixels at 640 wide, each its own mean colour. Only the boxes stay
sharp, each grown by 15 % on every side, since the model's boxes are up to half a second old.
With no box the whole picture is blocks, people included.
- It applies to everything that leaves the camera: the live stream, `/snapshot.jpg`, the
  arrival photos and the clips. The model still sees the whole picture, so detection works as
  before.
- Only the settings file sets it, then `sudo systemctl restart omni-observant`. No page can turn
  it off, so a visitor at a demo cannot either; nor can one unblur people by watching `person`,
  since the filter locks the classes to `observant.toml`'s (*What it detects*). `/healthz` says
  `"privacy": "pixelate"`; the Stream page shows "Privacy filter on" under the camera's name,
  and the Camera page names it in its table.
- Arrival photos and clips recorded before it was turned on stay as they were. The other
  ObservANT cameras in `peers` show their own pictures, filtered only where they set it too.
- It costs little: one pass over each frame, no second model.

## Tests

**`test-observant-package.sh` checks all three packages, and CI runs it**: `web.yml`'s
`observant` jobs, on x64 and arm64, right after packaging. It runs as root in a privileged
`:latest`, prints one PASS or FAIL per check with its seconds, counts them on the hub's
`third_party/ANTfrastructure/linux/scripts/lib/test-harness.sh` and exits 0 only when all pass. A package without `debugutilsbad` reds
five of its checks. Locally:

```bash
bash scripts/linux/observant/test-observant-package.sh   # root, inside :latest; finds out/'s packages
```

**What it checks**, for the .deb and the AppImage each installed in `:latest` and run as the
unit runs it, with a scrubbed environment as `omni-observant`:
- no shared object maps from outside the bundle, idle or with a viewer connected;
- the package's own files: the service user is in the `video` group, the settings file is
  `640 root:omni-observant` (an older world-readable one is made private), and the unit
  restarts whatever ended it and starts once the clock is set;
- `/healthz` says `ok` with no `problem` while frames come, and names the installed package's
  version;
- the Camera page's settings: `/settings` turns the picture and sets the score and the name, a
  restart keeps them, and it refuses a form post, a bad value and another site's page;
- "Not a cat" over the photo's boxes ends its visit, and the still photo watched again starts
  none;
- `apt remove` masks the unit and a reinstall unmasks and enables it; the AppImage's
  `--install` refuses a non-root caller, and its installed copy refuses `--install`;
- every setting the shipped `observant.toml` documents, uncommented, is one the service reads
  (`--print-config` takes them all);
- the installed unit loads without a warning (`systemd-analyze verify`) and keeps its sandbox:
  `systemd-analyze security` rates it 2.5 or less (1.8 on 2026-10-12, 8.7 before the unit was
  sandboxed);
- headless Chrome played the stream over the LAN address;
- a tab put in the background, its connections then silenced by a proxy that keeps them open
  and carries nothing (`scripts/linux/observant/lib/silencing-proxy.py`, as a sleeping laptop leaves them), plays again
  after it shows (`scripts/linux/observant/lib/cdp-tab-return.mjs`, 2026-10-14);
- the bundled model found the cats in ANThology's `Summy&Thundy` photo (best score 0.41 since
  2026-10-13, 0.76 before: the portrait photo is bordered into the 4:3 frame now instead of
  stretched, so the cats are smaller), `/healthz` counted the visit and `/snapshot.jpg` served
  the frame as a JPEG;
- the arrival reached a stand-in webhook as a JSON POST, and `/arrival.jpg` served the frame it
  was seen on;
- the arrival's clip was encoded and named first in `/healthz`'s `clips`, `/arrival.mp4` served
  it as an MP4 and answered a byte range, `?t=` served that arrival's own and `404` for
  another, and the clip's event reached the stand-in webhook;
- the visit log timed the stay while the cat was in view, and a restart kept the visit, the
  arrival frame and the clip, and closed that visit at its last sighting;
- the web build left out the `wimp` and `webparagraph` renderers and the `*.symbols` debug
  maps, every file the server gzips came with its zopfli `.gz`, and the served
  `main.dart.wasm` was that `.gz` byte for byte;
- SIGTERM exits 0, and no inference fails on the way out;
- a first start on a fresh registry still streams when the plugin directory lists
  `libgstrswebrtc.so` first (a tmpfs bind-mounted over the bundle's GStreamer plugin directory under `lib/`). An
  in-process registry scan registers webrtcsink before its encoders in that order, its codec list
  stays empty and the stream fails with `No codec available for encoding stream video_0`; which
  order a host gets depends on its filesystem, so the other checks pass or fail by chance. The
  launchers name the bundled scanner in `GST_PLUGIN_SCANNER`, which keeps OxidANT's
  `ensure_gst_initialized` from switching to the in-process scan (see *A fresh registry and webrtcsink* on
  OxidANT's ObservANT page);
- the AppImage's `--install`, a second `--install` over it, and `--uninstall --purge` left the
  expected files, and then none;
- the .deb installed over an edited `observant.toml` with no terminal, kept the edit, and
  `dpkg --purge` removed it;
- the flatpak, installed system-wide (a user install needs a D-Bus session the container
  lacks), answered `/healthz` from its sandbox, kept the cat's visits in its own state
  directory, and headless Chrome played its stream over the LAN address. Its first start wrote
  the sign-in entry, `--autostart off` removed it, and `flatpak uninstall` left nothing.

Results: on amd64 in `:latest` (2026-10-06) all 32 checks passed, and Chrome played 572 frames
from the sandboxed stream; the flatpak bundle is 63 MB. On arm64 on the test Pi (2026-10-12) all
43 checks passed, with about 510 frames to Chrome each time, and all 47 once the arrival clip added
four; all 51 on 2026-10-13, three of them on the precompressed web build; all 69 on 2026-10-14,
in 244 s (each line names its seconds; the tab that comes back takes 113 of them, as it must
stay hidden past the page's 60 s). CI passed the 41 from before the visit log on both
architectures (`web.yml` run 38197312619).

## Field tests on real boards

What each board showed when a package or install path first ran on it; today's cameras are in
*Where it runs*.

**On a Raspberry Pi 5 (the test Pi: imx219, Debian 13, kernel 6.18), 2026-10-05.** The arm64
packages were built natively on the board in `:latest` (CI's `web.yml` builds them on
`ubuntu-26.04-arm`). The .deb ran as the systemd unit:
- the camera came through `rpicam-vid`, with `rotate = 180` from the settings;
- exactly one `rpicam-vid` child ran, and no shared object mapped from outside the bundle;
- headless Chrome on another LAN host played 821 frames in 28 s;
- with `inference_fps = 2` the service used 132 % of one core, and the board ran at 63 °C;
- the same path, fed ANThology's photo, delivered the green YOLO boxes to that browser;
- after a reboot the unit was active about 11 s after the kernel started, on the Pi camera
  again, and the browser played about 30 fps;
- **a firewall needs rules**: with ufw active, `sudo ufw allow OmniObservANT` opens 8080 and
  the WebRTC UDP range; the board's existing rules already covered both;
- **a dark room is a black stream**: the imx219 has no IR, and the sensor itself read a mean Y
  of 0.5 out of 255 at night.

**On a SpacemiT riscv64 board (mintberrycrunch: Ubuntu 26.04, 8 cores, 16 GB, Logitech C270),
2026-10-13.** `package-observant.sh` built the riscv64 `.deb` natively on the board in the
riscv64 `:latest` in 7 min 53 s (the producer's cargo build 6 min 10 s); a Raspberry Pi 5
cannot emulate it, because its 16 KiB pages break QEMU on the image's libraries. The unit:
- found the webcam on its own (`v4l2src /dev/video9 (C270 HD WEBCAM)`) among the SoC's
  codec and ISP nodes;
- needed `sudo ufw allow OmniObservANT`, as the package says, before the LAN reached it;
- streamed to headless Chrome on the test Pi at about 24 fps (767 frames in 35 s);
- used 15 % of one core and 282 MB with the room empty, the model running every 5 s.

**The AppImage on the test Pi, 2026-10-06:**
- run plainly as the login user, it mounted through FUSE, and Chrome on another host played
  844 frames in 28 s;
- the switch a user might make, `.deb` → `apt remove` → AppImage `--install` → `--uninstall`
  → `.deb`, ended enabled and running at every step, on the Pi camera, with `rotate = 180`
  kept. It took two fixes: `observant-install` treats the removed .deb's mask as a first
  install, and it clears that package's `deb-systemd-helper` record, setting
  `DPKG_MAINTSCRIPT_PACKAGE`, since the tool refuses to run outside dpkg otherwise. Without
  that, the returning .deb read the AppImage's `--uninstall` as the admin's disable and stayed
  off;
- `--install` wrote a unit byte-identical to the .deb's.

**On a real desktop (Ubuntu, GNOME, amd64), 2026-10-08.** CI's flatpak from web run
37664412593 installed as a **user** install. `flatpak install --user` fetched its runtime from
Flathub: freedesktop 24.08, which Flathub marks end-of-life, because that run's `:latest`
predates the 26.08 refs (hub CON82). Its first run seeded the per-user `observant.toml`, wrote
`~/.config/autostart/org.kataglyphis.omni-observant.desktop`, loaded the chain ORT and the
model from `/app/observant`, and answered `/healthz` (test pattern, no camera on that host).
The host's Chrome played 582 frames from the LAN address.

**The user install on a Raspberry Pi 4 (himbeergsaelzweckle: 8 GB, Debian 13, Camera Module 3
Wide), 2026-10-16.** 2.1.0's tarball predates `--install --user`, so its `libexec/` scripts
and `share/omni-observant/` units were the repository's, plus a `version` file. Under the
user's real systemd:
- `--install --user` replaced a hand-written user unit, kept `rotate = 180` from
  `settings.json`, turned linger on and armed the update timer;
- the camera came through `rpicam-vid` at 30 fps, with 7 % CPU, 216 MB and 0.91 s per
  detection;
- the timer's own `omni-observant-update.service` took a local stand-in release "2.1.1":
  checked its tarball against `SHA256SUMS`, installed it, restarted the camera and left no
  download.

What no board has shown yet, such as the flatpak's start at a real sign-in or a USB webcam on
amd64 or arm64, is in `BACKLOG.md` under *Open — ObservANT*.

## Updates from the releases

Since 2026-10-15 the `.deb` updates itself. `omni-observant-update.timer`, enabled at install
like the service, runs `/opt/omni-observant/libexec/omni-observant-update` as root every night
at 03:30, spread over 45 minutes. It follows GitHub's `releases/latest` redirect to the newest
`v<version>` tag, and only when that version is newer than the installed one (never a
downgrade) downloads `omni-observant_<version>_<arch>.deb`, checks it against the release's
`SHA256SUMS` and installs it with `dpkg -i`; the package's `postinst` restarts the service. No
release yet, a latest release from before the `v` tags, or one without this architecture's
package (riscv64, which no CI lane builds) leaves the camera as it is.

**A release that does not come up healthy is put back** (owner decision, 2026-11-13). Before it
installs, the updater keeps the running package: for a `.deb` it downloads the installed version's
`.deb` from that release and checks it against its `SHA256SUMS`, for a user install it copies the
bundle. After the install it asks `http://127.0.0.1:8080/healthz` every 3 s for up to 90 s for
`"ok": true` (the camera delivering frames, no model failing or hanging, ONNX Runtime loaded).
When none comes, it installs the kept package again, which is the updater's only downgrade,
writes the version to `/var/lib/omni-observant-update/skipped-version` (a user install:
`~/.local/state/omni-observant/skipped-version`), exits 1 and skips that version on later
nights; the next release is tried as usual. A board that did not answer ok before the update
(a stopped service, a camera already broken) is not judged, or it would roll back every night.
`OMNI_OBSERVANT_HEALTHZ`, `OMNI_OBSERVANT_HEALTH_WAIT` and `OMNI_OBSERVANT_HEALTH_POLL` change the
address and the times. A version skipped by mistake: delete the file and run the update.
- Off: `sudo systemctl disable --now omni-observant-update.timer`, which an upgrade respects.
- Check at once: `sudo systemctl start omni-observant-update.service`; `journalctl -u
  omni-observant-update` shows what it did.
- `scripts/linux/observant/test-observant-update.sh` runs it in `web.yml`'s package jobs
  against a local stand-in for GitHub with fake packages: an update, no downgrade, a failing
  checksum, a missing architecture, a release that comes up broken and is put back and skipped,
  and a board that did not answer before and is not judged.

**A user install updates itself the same way, without root** (2026-10-16). Its user timer runs
`~/.local/opt/omni-observant/libexec/omni-observant-update --user`, which compares the newest
release with the bundle's `share/omni-observant/version`, downloads the release's tarball
(`omni-observant-<version>-linux-<arch>.tar.gz`; no FUSE needed, unlike the AppImage), checks
it against `SHA256SUMS` and runs its `observant --install --user`. The download goes to
`~/.cache/omni-observant/update` and is removed after: `/tmp` can be RAM, and a Pi Zero 2 W
has 512 MB. Without dpkg the versions compare with `sort -V`. `systemctl --user start
omni-observant-update.service` checks at once. `test-observant-update.sh` covers it too, as
uid 1001 and once with no dpkg on the `PATH`; `test-observant-package.sh` installs the
AppImage's `--install --user` as a plain user, runs it, upgrades it and purges it.
