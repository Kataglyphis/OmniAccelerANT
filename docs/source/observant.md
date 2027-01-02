# The ObservANT package

ObservANT turns a board with a camera into a cat camera. One service finds the camera, looks for cats, records each
visit and serves a web page on port 8080.

| You want to | Read |
| --- | --- |
| Install, update or remove it | [observant-install.md](observant-install.md) |
| Get a message when a cat comes | [observant-alerts.md](observant-alerts.md) |
| Build and test the packages | [observant-packaging.md](observant-packaging.md) |
| Run it on Windows | [observant-windows.md](observant-windows.md) |
| Know how the stream works inside | [camera-webrtc.md](camera-webrtc.md) |

## Where it runs

Boards it has run on as a package. A new kind of board gets a row, with the time its `/healthz` reports.

| Board | Camera | One detection |
| --- | --- | --- |
| Raspberry Pi 5 | Camera Module 2 and 3 | 0.3 s |
| Raspberry Pi 4 | Camera Module 3 Wide | 0.9 s |
| Raspberry Pi 3 Model B | Camera Module 3 Wide | 2 s |
| SpacemiT K3 (riscv64) | USB webcam | 0.6 s |
| Ubuntu desktop (amd64) | none, the test pattern | not measured |

## Cameras

With `camera = "auto"` it takes the first that works:

1. A Raspberry Pi camera through the host's `rpicam-vid`.
2. `libcamerasrc`.
3. A USB webcam.
4. A test pattern. It looks again every 30 s, so a camera plugged in later is found.

## What it serves

Everything is plain HTTP on port 8080.

| Path | Answers |
| --- | --- |
| `/` | The web app |
| `/healthz` | JSON: the camera's state, the detections and the load, [below](#detection-visits-and-healthz) |
| `/visits` | JSON: every visit of the last 30 days, newest first, as `[arrival, stay in seconds]` |
| `/snapshot.jpg` | The latest picture with its boxes |
| `/arrival.jpg`, `/arrival.mp4` | The last arrival's picture and 10 s video. `?t=<arrival time>` picks one of the last five, else `404` |
| `/settings` | `GET` reads; `POST` as JSON changes `rotate` (0, 90, 180, 270), `score` (0.05 to 0.95), `name`, `ignore`, `classes` and `device` |
| `/devices` | What the model can run on here: the CPU, a K3's AI cores (`spacemit`) and each graphics card, with its name, and why one does not load. The first answer can take seconds |
| `/webrtc-ws` | The stream's signalling, for at most `max_viewers` tabs (8) |

**Who may ask**

- The request must name the board by a local address: an IP, a name without a dot, or one ending in `.local`, `.lan`,
  `.home`, `.internal`, `.home.arpa` or `.fritz.box`. Otherwise it answers `403`, so no website can read the
  pictures through a name of its own. A reverse proxy's public name goes into `allowed_hosts`.
- Only ObservANT's own page may open the stream or change settings. Tools that send no `Origin`, such as curl, may too.
- At most 128 connections at once, and 10 s for a request's head.

## Detection, visits and `/healthz`

**`ok` is `false` when the camera does not deliver**, and `problem` says why: no first frame, no frame for 20 s, no
camera found, or a model that failed three times in a row.

| Field | Meaning |
| --- | --- |
| `frame_age_s`, `model_age_s` | Seconds since the last frame and the last model run |
| `dark` | Too dark to detect: the model idles and `ok` stays |
| `backend`, `execution_provider` | What runs the model; `null` without a detector |
| `detection.in_view`, `last_seen`, `visits`, `last_score` | The watched animal now and so far |
| `detection.recent` | The latest 20 visits: `arrived`, `class`, the boxes, and `stayed_s` once it left |
| `detection.clip`, `clips` | The arrivals that still have a video |
| `stats` | Frames and model runs per second, CPU, memory, load, temperature and uptime; `null` where the system has no such figure |
| `version`, `viewers`, `peers`, `privacy` | The build, open streams, the other cameras and the privacy filter |

**When a cat counts**

- It arrives after two detections in a row, and only where the picture moved in the last 10 s. A drying rack that the
  model takes for a cat therefore starts no visit. A cat that is already there when the service starts does count.
- It is out of view after about 3 s. The visit ends a minute after the last sighting, so a cat back sooner continues it.
- A box over more than `max_box_area` of the picture (0.9) is dropped. `1` keeps every box.

**How often the model runs.** `inference_fps` while something moves, every 5 s (`idle_inference_fps`) while nothing
does, and not at all in the dark. On a Raspberry Pi 5 an empty room costs about an eighth of one core.
`inference = "auto"` switches the model off below 768 MiB of memory.

Visits, pictures and videos survive a restart. They live in `/var/lib/omni-observant`, for a user install in
`~/.local/state/omni-observant`, on Windows in `%LOCALAPPDATA%\omni-observant`.

## What it detects

Cats, or any of the 80 COCO classes: `classes = ["cat", "dog"]` in `observant.toml`, or *What it detects* on the Settings
page. Everything that counts a cat then counts these. `all_classes = true` counts every class.

## The Settings page

Changes apply at once, without a restart, and are kept in `settings.json`. They win over `observant.toml`; a key the page
never set still follows the file.

- ⟲ and ⟳ turn the picture before the model sees it, so detection, pictures and videos turn too.
- The score slider sets how sure the model must be. Higher gives fewer false alarms, lower finds a cat in poor
  light. Below it stands the last detection's score.
- Not a cat marks a spot: a detection that covers it by more than half no longer counts. It also stands beside the
  latest arrivals under *Recent detections*. *Watch again* forgets all spots, and so does turning the picture.
- The name appears in messages, in `/healthz` and on the page. The WebRTC stream keeps its first name until a restart.

## The Live page

It plays the camera and shows the visits, the last pictures and videos, and the visits per day and hour. *Stats* shows
what the camera delivers and costs. When the camera stops answering, the page says since when and keeps what it knew.

- It heals itself. After a restart of the service, a sleeping laptop or a lost network the video comes back without
  a reload: a tab shown again, 15 s without a first frame and 10 s without a new one each open a new connection.
- A hidden tab stops after a minute, because every viewer costs the board a share of a core.
- A language or theme change keeps the picture. One `WebRTCStreamController` per page load owns the stream.
- The stream stays on the local network. Only a STUN server that you name changes that: `stun_server` for the camera,
  `stunServers` in the page's `webrtc_settings.json` for its viewers. Signalling runs over the same port.
- The first visit loads about 4.5 MB, a later one 0.1 MB. Half of it is Flutter's larger renderer, which browsers
  take over plain HTTP.

**Other cameras.** List each camera's address in every camera's `observant.toml`, as the browser uses it:

```toml
peers = ["http://192.168.1.51:8080", "http://192.168.1.45:8080"]
```

The page then shows a card per camera. A camera answers another one's page only when both list each other.

**A TURN relay** needs `urls`, `username` and `credential` in `webrtc_settings.json` of the served copy, for example under
`/opt/omni-observant/web`. A package upgrade replaces that file. Never commit credentials, and give the relay a user of
its own: every viewer's browser receives them.

## Questions on the Live page

When `/healthz` says `"ask": true`, the page offers *Ask about the visits* and *Summarise today*
([the endpoints](https://github.com/Kataglyphis/OxidANT/blob/develop/docs/observant.md#questions-about-the-visits)).

- The package carries no language model. Name an endpoint (`llm_base_url`, `llm_model`) or an installed one
  (`ONNX_GENAI_ROOT`, `llm_model_dir`).
- The answer comes from the visit figures, not the picture, and can be wrong. *What the model was told* shows the figures.
- An action waits for *Approve*. *Stop* cancels the answer on the camera.

## The privacy filter

`privacy = "pixelate"` in `observant.toml` shows ObservANT in public without showing the home. Only the watched animals
stay sharp; everything else leaves the camera as coarse blocks.

- It covers the stream, the pictures and the videos. The model still sees the whole picture.
- Only the file switches it, followed by `sudo systemctl restart omni-observant`. It also locks `classes` to the file, so
  no visitor can unblur people by watching `person`.
- Pictures and videos from before stay as they were.
