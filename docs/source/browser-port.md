# Browser port

This page plans the browser version of OmniAccelerANT. It lists what the app does today, the browser
equivalent of each function, and how local inference runs in a visitor's browser. The owner's decisions and
the steps in order are in [BACKLOG.md](../../BACKLOG.md) § *Open — browser/WebAssembly feature parity*.

The app lives at `/app/` on this repo's docs site. It runs its AI on the visitor's device with the
family's own ONNX Runtime Web builds: DEIM detection on the Photo page and Qwen3-0.6B or SmolLM2 in the Assistant.

## Inventory

| Function | Native today | Web today | In the browser | Risk |
| --- | --- | --- | --- | --- |
| Still-image detection | Linux, Windows and Android: the native Photo page, a picture from the system's file dialog through the bridge's `detectRgbaOn`. The CLI checks `--detect-check`, `--detect-latency`, `--onnx-check` and `--onnx-profile-image` (`lib/main.dart`) | The Photo page: a picked or dropped image runs DEIM in the inference worker on WebGPU or the CPU, with boxes, classes, ms and provenance | Done: see [The backend and the worker](#the-backend-and-the-worker) | Medium |
| Live webcam detection | Linux and Windows: `RustWebcamView`, with camera choice, threshold and class filter. Android: the plugin's camera picture with the same boxes, figures, threshold and class filter ([camera-native.md](camera-native.md)) | The Live page's browser camera: `getUserMedia` frames to the worker, boxes over the video, fps and ms, and the same threshold and class filter (`lib/src/camera_view/`). `RustWebcamView` does not run on the web | Done on the Live page: see [The backend and the worker](#the-backend-and-the-worker) | High: needs a secure context, and threads need isolation |
| ObservANT stream (WebRTC, status, visits, peers) | A stub | Works when ObservANT serves the page. The own camera is the page's origin; peers are other origins | Stays. A remote mode with an explicit camera address joins it | Medium: see [Remote modes](#remote-modes) |
| Visit clips (`/arrival.mp4`) and "Not a cat" areas | A stub | Work against ObservANT | Stay remote functions | Low |
| Camera settings | Only a "camera not reachable" hint | Work against ObservANT | Stay for remote cameras; the local mode keeps its own settings in browser storage | Low |
| Text AI: the Assistant | Linux and Windows: an endpoint or the chain GenAI. Android: an endpoint | *Local* runs Qwen3-0.6B or SmolLM2 in the inference worker on the hub's ORT Web generation loop, loaded on click; the endpoint stays an explicit remote choice | Done: see [Text AI](#text-ai) | High: WebGPU for text is unproven |
| Text AI on ObservANT (`/ask`, `/summary`) | None | Works | Stays a remote mode | Low |
| ESP32 device | Linux and Windows over Rust `serialport` | Web Serial in Chromium over HTTPS or localhost, a refusal elsewhere: see [The ESP32 over Web Serial](#the-esp32-over-web-serial) | Open: the link from a browser detection to the board | Medium: USB serial only in desktop Chromium |
| Storage | Files | The Assistant uses `localStorage`; SQLite on IndexedDB holds only the About page's health-check row | Cache Storage or OPFS keyed by SHA-256, `navigator.storage.persist()`, size and cache state shown | Medium |
| Files | ANThology's `FileActions.pickFile`: `file_selector`'s dialog on Linux and Windows | The same call opens a file input; the Photo page also takes a dropped image | Download as a blob | Low |
| Licenses page | The inventory with `files` keys for Android, Linux and Windows | Its own inventory, derived from the files `/app/` ships and gated: [licences.md](licences.md#the-web-builds-inventory) | Done: the engine, Dart packages, wasm crates, ORT Web, the model texts, `gstwebrtc-api` with its `webrtc-adapter`, `sqlite3.wasm`, the fonts | Low: a file without an entry fails the build |
| Provenance | One line, "backend on provider" | Nothing about local inference | A panel: see [Provenance](#provenance) | Medium |
| Translations | English, German and French ARB files | The same | New texts for capabilities, fallback reasons, permissions and downloads | Low |
| About, legal pages | Work | Work; `check-web-browser.sh` visits every route | No change. The About page's Rust `greet()` needs the core | Low |
| Rust core (flutter_rust_bridge) | Must load | Optional, with a timeout; Firefox and Safari do not load it without isolation | Browser inference never needs the core | High |
| `text_embed` | No Dart caller | None | Out of scope until a page uses it | Low |
| Hosting | Not needed | `/app/` on the docs site, built in `release.yml`; `web.yml` still uploads an artifact, and the release skips it | Stays: see [Hosting](#hosting) | Medium |

## Architecture

```
Flutter UI (Dart)
  └─ InferenceBackend (interface; native: today's path, web: dart:js_interop)
       └─ dedicated Web Worker (JS module)
            ├─ vision_core wasm   → frame to NCHW float32
            ├─ ORT Web session    → WebGPU or CPU
            └─ vision_core wasm   → output rows to boxes
       ← results only: boxes, ms, the build chosen, the provider that ran
```

The worker keeps inference off the UI thread. The bridge's detector calls are synchronous, and ORT's own
proxy worker does not work with the WebGPU provider.

### The backend and the worker

- `lib/src/inference/inference_backend.dart` holds the interface, `plan()`, `load()` and `dispose()`, and the
  parsed provenance. `inference_backend_stub.dart` answers natively with the refusal `not-web`;
  `inference_backend_web.dart` sends the steps of the browser. The Photo page imports them behind
  `if (dart.library.js_interop)`.
- `inference_worker_web.dart` starts `web/inference/inference_worker.mjs` as a module worker and gives each answer
  to its step. The detector and the text engine both talk through it.
- Dart and the worker exchange JSON strings, so dart2js and dart2wasm pass the same plain values. A step is
  `{"id", "op": "plan" | "load"}`; the answer is `{"id", "ok", "provenance", "error": {"code", "message"}}`.
  The hub's loader check speaks the same protocol (`--worker`).
- The worker imports the hub's loader from `web/javascript/ort-web-loader.mjs`, a copy the `shared-config` gate
  holds to the hub's file (row `web-ort-loader-mjs`). Its base is its own parent directory, so the app's `ort/`
  sits beside `inference/`. `plan` reads only the `manifest.json` in `ort/`; `load` fetches and checks the build once per
  worker, and a failed load may be retried.
- A worker whose script or import fails answers `worker-failed`, a step without an answer in five minutes
  `timeout`. The next step after `worker-failed` starts a new worker.
- Each answer goes to the console as `omni-inference <JSON>`, for the hand protocol. The text model's plan and load go
  there as `omni-text <JSON>`.
- `detect` carries the image file beside the JSON, as `{request, image}` with the bytes as an `ArrayBuffer`
  (copied, not transferred: under dart2js the page's `Uint8List` shares that buffer and still shows the image).
  The worker decodes the file with `createImageBitmap` (no premultiplied alpha, no colour conversion) and an
  `OffscreenCanvas` to RGBA, then runs OxidANT's `vision_core_web` from `web/vision/`: `Preprocessor(640, 640,
  'stretch')`, ORT, `decode` with the 80 classes, `classNames()` for the labels. It answers with the boxes in the
  image's pixels, the ms of each step, and the provenance with `model` and the session's node placements.
- The model comes from the `manifest.json` in `models/`, beside `ort/`, the hub mirror's web manifest. The worker checks the
  size and SHA-256 with `crypto.subtle` before ORT sees the bytes, and keeps them in Cache Storage under their
  path, which holds the hash. A missing model answers `model-missing`, other bytes `model-hash-mismatch`.
- `detectFrame` carries a camera frame as `{request, frame}`, the frame an `ImageBitmap` that is transferred.
  The worker draws it to RGBA, closes it, and then runs the same steps as `detect`. A frame of the wrong type
  answers `no-frame` before any model is loaded.
- The camera lives in `lib/src/camera/`. `local_camera_web.dart` calls `getUserMedia`, lists the video inputs,
  shows its `<video>` as a platform view, and grabs a `WebCameraFrame` (an `ImageBitmap`) from the video.
  A refusal maps to a `CameraRefusal`, and the page has its own text for each one.
- The Live page's browser camera (`camera_detection_view.dart`) sends the next frame only after the last answer. Its
  class filter offers the worker's `classNames` and filters the answer; its threshold goes with each frame.
  So a slow build lowers the frame rate instead of queueing frames. It draws the boxes over the video and shows
  the fps, the ms per frame and the count. A refused frame stops the loop and names its code.
- Every camera and the Photo page start at OxidANT's `DEFAULT_SCORE_THRESHOLD` (`start_score.dart`). Natively the Rust
  core names it. A browser may run without the core, so `omni_web_app_build` writes the number into the app as
  `OMNI_START_SCORE`. The worker has no number of its own. A build without that number, open without the core, leaves no
  box out.
- `omni_web_app_build` builds `web/vision/` with `third_party/OxidANT/scripts/linux/vision-core-web.sh`, which also checks
  ModelANT's contract on the wasm module in node against the native results. It builds `web/text/` the same way with
  `third_party/OxidANT/scripts/linux/text-web.sh`, which checks the tokenizer's prompt ids against native and GenAI.
- The text steps: `planText` reads only the two manifests and answers the model's name, its download size, the
  build it would get and the device's memory (`navigator.deviceMemory`, iOS). `loadText` fetches every file of the
  `genai` entry its `model` names, else the manifest's first, checks each SHA-256, keeps them in Cache Storage, renders the chat template with
  OxidANT's `ChatTokenizer` and opens the session with `model.onnx.data` as external data. It sends
  `{id, done: false, progress: {bytes, total}}` on the way. `generate` `{id, op, messages, tools, options}` streams
  `{id, token, text, done: false}` per token and ends with `{id, ok, done: true, provenance, ms, stop_reason}` and the
  token counts. `cancel` `{target}` ends that generate after its current token, with `stop_reason: cancelled`.
- A `generate` with an `endpoint` `{url, model, apiKey}` asks that server and needs no loaded model. Its pieces carry
  no `token`. Its end says `answered_by: endpoint`
  ([ai-playground.md](ai-playground.md#an-endpoint-in-the-browser)).
- The text model picks its build itself: WebGPU only when a real adapter answers, the CPU build otherwise, and a
  software adapter such as SwiftShader counts as none. *Advanced* may ask for WebGPU or the CPU. The Assistant's
  text engine (`lib/src/inference/text_engine*.dart`) starts a worker of its own, so a new choice gets a new
  worker and the Photo page keeps its build. A server's answers come through a third one.

### Where each piece lives

| Piece | Repo |
| --- | --- |
| ORT Web per build, staged with a manifest of hashes and its license texts | `third_party/ANTfrastructure/linux/scripts/lib/stage-ort-web.py` |
| The ORT-Web loader: build choice, capability probe, provenance JSON | hub `shared/web/` |
| A browser harness for ORT Web in headless Chrome, with detector parity | hub |
| The isolated-app `.htaccess` template and its test | hub |
| Header asserts in the live check | hub |
| The model mirror from the locks, with a web manifest | `third_party/ANTfrastructure/linux/scripts/lib/mirror-app-models.py`, called by `build-docs-site.sh` |
| `vision_core` as wasm, the COCO names, later the tokenizer and generation loop | OxidANT |
| The Dart backend, the worker binding, the pages, the provenance panel, translations, the web license part, the `/app/` build | here |

### ONNX Runtime Web

The hub's media image builds four ORT Web variants: CPU with SIMD and threads, JSEP, WebGPU through
Asyncify, and WebGPU through JSPI. The two WebGPU builds are reduced: no ML or generation ops, and fewer
types.

The app picks a build at run time:

1. JSPI, when `WebAssembly.Suspending` exists and a WebGPU adapter answers.
2. Asyncify, when only the adapter answers.
3. CPU otherwise.

JSEP ships only if the parity harness shows that DEIM fails on the reduced builds. DEIM uses `GridSample`,
`GatherElements` and `TopK`. WebNN stays off.

The JS bundles (`ort.*.mjs`) are built on amd64 only, so the site is built in an amd64 job. Ship a bundle
with the wasm of the same build, never a mix: ORT requires it. Never ship the `*.mjs.bak` files.

### Pre- and postprocessing

OxidANT's `crates/vision_core_web` wraps `vision_core` with wasm-bindgen. `vision_core` has no dependencies,
no I/O, no threads and no unsafe code, so the module needs no isolation. It preprocesses an RGBA, RGB or BGR
frame with its row stride, decodes the model's rows with the class count, and names the 80 COCO classes, so
labels never need the Rust core. A refusal throws a typed JS error. Its exports:
[OxidANT docs/crates.md](https://github.com/Kataglyphis/OxidANT/blob/develop/docs/crates.md). The contract
cases of ModelANT's `inference-v1.json` run on wasm32 in node and match the native results bit for bit.
OxidANT's gating `vision-web` CI step checks that, and its `fmt-clippy` step lints both crates for wasm32:
[OxidANT docs/testing.md](https://github.com/Kataglyphis/OxidANT/blob/develop/docs/testing.md#vision_core-in-the-browser).

DEIM-D-FINE-N takes `images` [1, 3, 640, 640], RGB, values 0 to 1, stretched. It returns `output0`
[1, 300, 6] as `xyxy_score_class`, with no NMS.

### Models

The locks are the source of truth. GitHub release downloads send no CORS header, so the models come from the
site's own origin. `build-docs-site.sh` names each model the app loads. The hub's `mirror-app-models.py` fetches
it with its LICENSE and NOTICE through `fetch-data-lock.py` and puts each file at `/app/models/<sha256>/<file>`.
It runs right after the app is copied into the site, before the web license inventory, so the inventory lists the
model's texts. Its web manifest, `/app/models/manifest.json`, lists file, SHA-256, size, license
texts, lock row and ModelANT release:
[hub docs-sites.md § The web manifest](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/docs/docs-sites.md#the-web-manifest).
Today it holds DEIM-D-FINE-N from OxidANT's `models.lock` and, with `--genai`, ModelANT's int8 web export of
SmolLM2 from `scripts/web/text-models.lock` (the release's archive, LICENSE and NOTICE). The mirror unpacks the
archive under `models/<archive sha256>/smollm2_135m_instruct-web/`, file by file; the browser fetches 141 MB of
files, not the 89 MB archive. The site mirrors Qwen3-0.6B's int4 cpu export from the same lock.

In the browser, `fetch` the file, check its SHA-256 with `crypto.subtle`, then cache it by hash. The hash
check is required: a missing `.onnx` can come back as `index.html` with status 200.

First the worker checks the room. It compares the uncached files with what `navigator.storage.estimate()` leaves
free. Too little room ends the load with `storage-quota`. The Assistant names it, and no visit fetches 141 MB in vain.
Loading a model also asks `navigator.storage.persist()`. Only a page may ask that. The Chrome test loads the tiny
model under a 1 kB quota (TP-W8.4).

### Provenance

The panel shows:

- the build chosen and the ORT version
- the provider that ran, with the share of nodes per provider from a profile
- the GPU adapter's info
- `crossOriginIsolated` and the thread count
- the model's name, SHA-256 and ModelANT release
- on a CPU fallback, the reason: no secure context, not isolated, or no WebGPU

ORT puts nodes it cannot run on the CPU without a word, so the requested provider proves nothing. The hub's
`verify_ort_profile.py` checks the profile; it needs a WebGPU entry first.

The Photo page (`/imageDetection`, one of [the Camera pages](overview.md#the-apps-pages)) keeps the panel
under *Technical details*. It shows the plan before anything is downloaded: the build and its hash, the ORT version, GPU or CPU,
the reason in words, the adapter (marked software for SwiftShader), secure context, isolation, the threads (one,
with the reason, without isolation) and whether the files matched their SHA-256. The first picked or dropped
image fetches and checks the build and the model; then the panel adds the loaded bundle's version, the model's
name, release and SHA-256, and the nodes on the build's provider out of all, from the loader's `createSession`.
A refusal stands above the picture: "Local inference is unavailable: ..." in English or German, with the worker's own
message small under it. *Try an example* detects in a photo of two cats, so nobody needs a file.

In the native apps the same route is `NativeImageDetectionPage`: a picture chosen in the system's file dialog
(ANThology's `FileActions.pickFile`, GTK on Linux, `IFileOpenDialog` on Windows, the document picker on Android), decoded
by the engine and detected by the Rust core's `detectRgbaOn` with every class, from the start score up. Android detects
with the APK's own model and offers no device choice.

### Flutter web

- Use `dart:js_interop` only; a Flutter wasm build has no `dart:html`.
- Use an interface, a stub and a web part behind a conditional import, as `observant_api_stub.dart` and
  `observant_api_web.dart` do.
- Firefox and Safari get dart2js and CanvasKit unless `wasmAllowList` is set, so test the web part under
  dart2js and dart2wasm.
- Capture the camera with own `getUserMedia` code; `camera_web` gives no frame stream.
- Send frames to the worker as a transferred `VideoFrame` or `ImageBitmap`. Only results come back.
- Flutter's own service worker only unregisters itself. The app has its own, see *Offline*.

### Text AI

The Assistant's *Local* source runs Qwen3-0.6B or SmolLM2-135M-Instruct in the browser on the web build. It is the
web's default source: temperature 0.7, top-p 0.9, top-k 50 and 1024 new tokens. Temperature, top-k, top-p, the seed, the
length and the backend sit under a collapsed *Advanced*.

- A picker offers Qwen3-0.6B (the default, marked as recommended) and SmolLM2, and the agent only Qwen3-0.6B. The choice
  is saved; a load swaps the session.
- The page plans on sight and loads on click: it shows the model's download size, the build it would run on,
  SmolLM2's English-only notice, and example prompts in the page's language once it is loaded. Under 4 GB of
  `navigator.deviceMemory`, or on iOS, it warns and still offers the load. After a refused plan *Try again* asks a
  fresh worker.
- A conversation keeps its history; the template sees every turn. *New conversation* clears it, the stop button
  cancels the running answer, and the answer streams token by token.
- The worker runs the hub's `ort-web-generate.mjs` (shared asset `web-ort-generate-mjs`): KV cache, greedy decoding
  at temperature 0, seeded sampling above it, the end tokens and stop strings. Each turn goes through OxidANT's
  `WebChat` (`third_party/OxidANT/crates/text_web/js/text-web-agent.mjs`, served from the app's `text/`): tokenizer, chat template, think split, stops and tool calls.
- A JSON schema or a forced tool call runs under llguidance. The `done` reply carries the turn's `tool_calls`.
- The agent mode runs OxidANT's loop in the worker (`agent`, `agentDecide`). Every act waits for Approve.
- The CPU build runs the int8 `MatMulInteger` export; on a Pi 5 it decodes at about 12 tokens/s. On WebGPU that model
  has not run yet.
- Qwen3-0.6B answers in the page's language and calls tools. Its int4 `MatMulNBits` export runs on the CPU build: all 485
  nodes on the CPU. On a Ryzen 9 9950X it decodes at 4 to 5 tokens/s; native GenAI does 64. Its Paris ids equal
  ModelANT's. The tool case's call is the same, but its ids part from native's at token 85 of 116. So the browser
  test checks the call (`get_weather` for Paris), never token ids. A `tools` list goes through the model's own
  template.

### Remote modes

- An HTTPS page cannot query an `http://` ObservANT board (mixed content).
- Chrome asks for Local Network Access before a public page calls a private address or loopback, such as a
  board on the LAN or a local endpoint. The app needs a visible prompt and refusal path for it.
- Under COEP `require-corp`, snapshots from peers need CORS or a CORP header.
- ObservANT serves its page over plain HTTP in the LAN. There the browser has no WebGPU, no camera and no
  isolation, so the app offers no local inference there and says why.
- The public site and the packages set no STUN server, so no outside server learns a viewer's address.

The web build's Live page has an **ObservANT address** field (`lib/Pages/StreamPage/remote/`). Empty, the
page asks the ObservANT that served it, as before. Filled, `observant_api_web.dart` sends every request,
picture and clip link to that origin; native builds keep their stub. The address must be `http://` or
`https://` with a host and nothing after it. It is kept in the browser's local storage under
`omni_accelerant.observant_address`. Before any request the page decides what the browser would do:

| Page and address | What the visitor sees |
| --- | --- |
| Any page, address answers `/healthz` | Connected, with the camera's name and version |
| `https` page, `http` address other than loopback | The mixed-content notice, no request: serve ObservANT over https (`serve.sh`, or a reverse proxy named in `allowed_hosts`), or open the app over http in the network, from the camera's own page |
| Address more private than the page: a public page and a LAN address or loopback | While Chrome's prompt is open, a line asking the visitor to choose Allow; the request then waits up to 60 s |
| The same, permission refused | The refusal and where to allow it (site settings, Local network access); no request while it stands |
| No answer the page may read | The address, the causes the page cannot tell apart (down, wrong address, CORS), and the page's origin, which ObservANT's `read_origins` must list |
| Timeout, error status, not ObservANT | Each its own line; an error status shows ObservANT's own reason |

The page places addresses by their form: loopback, RFC 1918 and link-local IPs, `localhost`, dotless names
and ObservANT's home-network suffixes. A name only DNS can place may ask. The permission is read through
the Permissions API under `local-network`, `loopback-network` or the older `local-network-access`. Its
`denied` before a request refuses at once. `denied` after a failed request tells a "Block" from a dead
host.

ObservANT answers another origin's reads only for the origins in its `peers` or `read_origins`, with CORS and
CORP. `read_origins` (OxidANT 06f0f63, owner decision) is the list for a page such as the hosted app: it reads
without being listed as a camera. It
refuses that origin's acting requests: `POST /settings`, `/ask` and the signalling socket. From another page,
status, visits and pictures work; the live picture, settings and questions stay on the camera's own page,
and the panel says so.

The check is `bash scripts/linux/check-web-browser.sh --remote [build dir]` in the image; the web lane runs
it after the other browser checks. `scripts/linux/tests/web-remote-observant.js` serves the build behind
COOP and COEP, over http and, with a throwaway certificate, as `https://app.test`. Chrome places that
server in the public address space (`--ip-address-space-overrides`). A fixture ObservANT on loopback answers
`/healthz` under ObservANT's `read_origins` rule. The check covers an http page connecting to an http address, the
https page refusing an http address with no request sent, and a denied permission refusing unsent. Under that
denial Chrome itself must refuse a plain `fetch` from the page, so the fixture reproduces the real block. Once
the permission is granted, the same page connects. The decisions themselves have unit tests:
`test/observant_address_test.dart`, `test/remote_access_test.dart`,
`test/remote_observant_controller_test.dart` and `test/remote_observant_panel_test.dart`.

### The ESP32 over Web Serial

TP-W8.5. The web build's Devices page reaches the board through `web/esp32/esp32-serial.mjs`.

- The frames come from OxidANT's `kataglyphis_esp32_proto_web`, the desktop's protocol crate as wasm.
  `omni_esp32_proto_web` builds it into `web/esp32/` after OxidANT's replay against native.
- The link keeps the desktop's rules from `third_party/OxidANT/crates/esp32/src/link.rs`. It opens at 115200 baud and greets
  every 500 ms until the board's `Hello`. Six seconds without a frame end it. A link that ends frees its port.
  Events are the same `Esp32Event` JSON.
- Web Serial lists no ports. *Add a board* opens the browser's chooser; a granted port is `serial:<index>` of
  `navigator.serial.getPorts()`. A dismissed chooser changes nothing.
- Plugging a board in or out shifts those indexes. The page then lists the ports anew, on the browser's `connect` and
  `disconnect` events.
- A module that failed to load is loaded again on the next click. Chromium keeps a failed import for good. Each retry
  therefore has its own address (`?retry=1`).
- Firefox, Safari and plain-HTTP origins have no Web Serial, so the page shows a refusal there. The board's own
  page is plain HTTP, so its rail has no Devices page.

Tests:

- `scripts/linux/tests/test-web-serial-link.sh` runs the module in node with the real wasm and a stand-in port.
  It covers the handshake, split frames after boot noise, telemetry, commands, both disconnects with the freed port,
  a load that is tried again and the watch on the ports.
- `test/esp32_web_messages_test.dart` checks the JSON both sides read.
- `test/device_page_test.dart` checks the refusal and the chooser.
- The hand test with a board runs in Chromium.

## Hosting

The docs site is Apache, filled over FTP, and allows `.htaccess` with `Header` and `AddType`. The app is
built by this repo's release run, as BeschleunigerBallett publishes its `/webgpu-demo`
([hub docs-sites.md](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/docs/docs-sites.md#proving-a-webgpu-page)).
A release candidate builds the site beside its lanes, the web lane with the browser suites among them. Once `main` has
published the release, `release.yml` puts exactly that site online. When its job `publish-site` is red, the site and
`/app/` are still the old ones: rerun that job. The docs start page links it with a
picture or a short video.

A second demo lives at `/develop/app/`. The `develop-demo` job of `docs.yml` builds it on every push to `develop`
with `build-docs-site.sh --develop` and publishes it without waiting for the other runs, so it can be broken. It has
its own directory on the server, its own upload state and, through `OMNI_STORAGE_SCOPE`, its own saved data in the
browser. A release never touches it.

`scripts/linux/build-docs-site.sh` runs `generate-docs.sh`, then builds the app with `--base-href /app/`
into the site's `app/` and mirrors its models into `app/models/`. `release.yml` passes `isolated-apps: app`,
so the hub's stager copies the template into `app/` as its `.htaccess` before the link gate. It also passes `live-url`, so
the hub's `live-check` job runs `check-live-site.js <site>/app/ --isolated` after each publish: the isolation
headers, a boot without console errors, every published file answered with 200, and each mirrored model's bytes
by SHA-256. By hand in the CI image:
`node third_party/ANTfrastructure/linux/scripts/check-live-site.js <site>/app/ --isolated`, and
`curl -sI` on `/app/` and on `/app/main.dart.wasm`.

The hosted build passes `--dart-define=OMNI_START_ROUTE=/aiPlayground`, which makes it the `hosted` target. No
ObservANT serves the static host, so three things differ from the web build:

- The app opens on the Assistant.
- `/stream` is `HostedStreamPage`, the public Live page: detection on the visitor's own camera. It opens no signalling
  socket and asks for no `/healthz`. The ObservANT address waits in a closed line below; once it answers, the line shows
  that camera's status, visits and figures.
- ObservANT's settings have no page.

`?lang=en`, `?lang=de` or `?lang=fr` before the `#` picks the starting language, for example `/app/?lang=en#/aiPlayground`.
Without it, the app starts in the browser's first language it offers, otherwise in its first one; the language
menu changes it afterwards.
`scripts/linux/web-app-screenshot.js <URL> images/web-app.png` takes the README's picture in the CI image. It sets
the consent cookie first, so the cookie notice stays hidden as it does for a returning visitor. `--tap X,Y` taps there
first and waits again: the README's picture is the Photo page after its example was tried.

`/app/.htaccess` comes from the hub's template for isolated apps and sets:

| Header or type | Value |
| --- | --- |
| `Cross-Origin-Opener-Policy` | `same-origin` |
| `Cross-Origin-Embedder-Policy` | `require-corp`; Safari has no `credentialless` |
| `Permissions-Policy` | `camera=(self)` |
| `.wasm` | `application/wasm` |
| `.mjs` | `text/javascript` |
| Files without a hash in the name (`main.dart.wasm`, `flutter_bootstrap.js`) | `no-cache` with an ETag |
| `ort/<version>-<build hash>/` and `models/<sha256>/` | `immutable` |

The rest of the docs site keeps the hub's docs-site `.htaccess`. The template jotrockenmitlocken deploys
stays unchanged.

## Offline

After one visit the hosted app starts without a connection. A browser can install it from its address bar.

- `web/offline_worker.js` is the service worker. Online it changes nothing: every file comes from the network, so a
  release is never one visit late. Offline it answers with the files it kept.
- It keeps what the page has loaded: the app itself, then each page's files once they are used. Detection in a photo works
  offline after it has run once. The inference worker keeps the models itself.
- `scripts/linux/web-offline-files.py` writes the SHA-256 of every file into the worker, as the build's last step. The
  worker keeps a file only if its bytes match, so two builds never mix, not even while an upload is half done.
- A new build takes over what the last one had kept, then deletes it. ORT's path changes with its version, so
  detection needs one run online after an ORT update.
- `web/javascript/offline.js` registers the worker after the app's first frame and shows a notice without a connection.
- `web/javascript/browser-check.js` tells a browser without WebAssembly or module scripts that it is too old. An in-app
  browser without a camera is sent to Safari or Chrome.
- A page that ObservANT serves has none of this: without its board it has nothing to show.

`scripts/linux/tests/test-web-offline.sh` runs it all in Chrome and Firefox: a cut connection, two cats offline, a
half-uploaded build and a full one. Safari needs [a check by hand](safari.md#check-it-on-a-mac).

## Tests

- The endpoint's tool calls: `scripts/linux/tests/test-endpoint-tool-calls.sh` replays the hub's
  `third_party/ANTfrastructure/shared/contracts/openai-tool-calls.json` through `endpoint-generate.mjs` in node. It covers the request body, whole
  answers and streams. A reader that drops, merges or reorders a call fails it.
- The Chat's endpoint: `scripts/linux/tests/test-web-endpoint-stream.js <app dir>` runs the built app's worker in
  Chrome against a fake server on another origin. The loop's wasm may come only with the first answer. Thirty words
  must arrive as the body streams. A stop after five ends the answer and closes the request. One before the wasm came
  sends none, for Chat and Agent alike. Thinking stays apart, and a server may answer whole. A 503 keeps its name and
  the server's words. A tool call alone and a missing wasm have their own. The server must get the messages and the
  token limit as the page sent them.
- **Detector parity**: DEIM on `two_cats.jpg` in each ORT build, against the native ORT CPU run, with the
  tolerances of the hub's `compare_detector_parity.py`, run CPU, GPU, then GPU again. The old rule holds too:
  at least two cats at 0.4 or more.
- **Preprocessing**: the digest cases of `inference-v1.json`, bit for bit.
- **CI**: headless Chrome in the image, WebGPU on SwiftShader. That proves the WebGPU code path, not a GPU.
  The CPU path runs with `--disable-gpu`.
- **Fallback and refusal paths**, each with its own test: a page without COOP and COEP, no WebGPU, no JSPI,
  the camera refused, a wrong hash, storage full, no Web Serial.
- **The build choice**: `scripts/linux/tests/test-web-inference-fallbacks.sh` runs the worker with the synced
  loader in the image's Chrome under each condition of the hub's `ort-web-loader-check.js` (`--fake-ort`, so no
  ORT bundle is needed): `jspi`, `asyncify` (JSPI hidden), `no-adapter` (`--disable-gpu`), `no-webgpu`
  (`navigator.gpu` hidden), `insecure` (the plan says `no-secure-context`, the load refuses `unverifiable`) and
  `not-isolated` (one thread). The web lane runs it after the Dart checks, and runs the three inference test files
  again with `flutter test --platform chrome --wasm`, since Chrome gets dart2wasm and Firefox and Safari dart2js.
- **Still images**: `scripts/linux/tests/test-web-image-detection.sh [app dir]` stages the image's ORT Web builds
  beside the built app, mirrors the model with the lock's license texts, and asks the worker to detect in
  `two_cats.jpg` through the hub check's `--worker --image`, once on the CPU build and once on JSPI on
  SwiftShader's WebGPU. `web-firefox-detect.js` asks the same of the image's Firefox. Each must find two cats at 0.4 or
  more. The app's own example picture must show one box per cat. The hub's `compare_detector_parity.py` must match JSPI
  and Firefox against Chrome's CPU run. The web lane runs it on amd64 after the build; on arm64 the image has no bundles
  and it says SKIP.
- **Text AI**: `scripts/linux/tests/test-web-text-generation.sh [app dir]` stages ORT Web beside the built app,
  packs the hub's tiny GenAI model as ModelANT packs SmolLM2 and mirrors it with the hub's `--genai`. Then
  `web-text-worker.js` drives the app's worker in Chrome. First an agent run goes to a fake endpoint the test
  serves, before any model loads: it calls an act, which runs after Approve, then answers in words. No model file
  may be fetched before `loadText`. The load
  reports progress, a chat round streams the fixture's tokens, a second turn sees the first, a cancel ends early,
  the schema `{"enum":[7]}` answers `7`, and a new worker loads from Cache Storage. Three agent runs follow: an
  approved act, a denied one, and a read tool answered without an approval. It runs once on the CPU and once with SwiftShader's
  software adapter, where the text model must still pick the CPU build. `--firefox` runs the same steps in Firefox, for the
  tiny model and SmolLM2. A last run serves the mirror with one byte
  of `genai_config.json` changed, and the load must fail as `model-hash-mismatch`. `OMNI_WEB_TEXT_LLM=1` runs SmolLM2 from the
  real lock instead and wants `Paris`. `OMNI_WEB_TEXT_LLM=qwen3` runs Qwen3 by name, wants `Paris` and a
  `get_weather` call for Paris. Off amd64, `ORT_WEB_JS_DIR` may name the npm package's JS of the image's
  ORT version. The Dart side: `test/browser_text_test.dart` and, in Chrome, `test/text_engine_web_test.dart`.
- **GPU proof**: a hand protocol on the owner's Windows or Intel Linux machine. It reads the adapter
  info and runs repeatedly.
- **Browsers**: Chromium on desktop and Android with WebGPU. Firefox runs every page, the detector and the text model
  in the web lane, on the CPU build. [Safari](safari.md) and WebGPU outside Chromium need a check by hand. JSPI needs Chrome 137,
  Firefox 153 or Safari 27.
- **Native regression**: the existing lanes stay unchanged.

## Traps

- The WebGPU builds are best effort: an image can come out without one. The stager must refuse a missing
  build instead of shipping fewer.
- ORT Web is built in the image, so the same version can produce new bytes. Take the hashes from the image's
  receipts when staging, never from a pinned list.
- ORT's file names carry no hash. A returning visitor could get a new `.mjs` with an old `.wasm`, so ORT files
  live under a path per build.
- Upstream's LICENSE and ThirdPartyNotices are missing from the image's web output until its next media build.
  Until then the hub's stager takes them from the image's onnxruntime wheel, and only when that wheel is the
  receipt's ORT version.
- `model.onnx.data` is large, and the FTP upload is slow: the first upload of the text model takes long.
