# Backlog

Follows the protocol ANTfrastructure's agentic loop (`shared/agentic-loop/`)
consumes, so the loop this repo adopted on 2026-09-13 (`scripts/agentic-loop/`,
§ *Agentic loop* below) reads it unchanged.

## Protocol

- `- [ ]` actionable — the planner may pick it up
- `- [b]` blocked — skipped, and excluded from the pending count, so a
  backlog containing only blocked items still lets the planner run again
- `- [x]` completed — pruned on sight; the history lives in git

## Open — ObservANT

The installable ObservANT: `docs/source/camera-streaming.md` § *The ObservANT package*.
Linux amd64/arm64 ship as a .deb and an AppImage, proven on a Raspberry Pi 5 on
2026-10-05, and as a flatpak, proven in `:latest` on 2026-10-06. Windows x64 ships as an MSI
and an MSIX, proven on a Windows 11 host (2026-10-06); arm64 ships the same pair, its MSI
installed and tested on `windows-11-arm` and its MSIX checked (2026-10-16). These rows are
what the owner's goal still lacks.

- [b] **A USB webcam through `camera = "auto"` on amd64 or arm64.** Proven on riscv64:
  on 2026-10-13 mintberrycrunch's unit found its C270 by itself (`v4l2src /dev/video9 (C270
  HD WEBCAM)`), `/healthz` named it and headless Chrome played 767 frames. The test Pi and
  tabblscatcam have Pi cameras only. Blocked on a UVC camera at an amd64 or arm64 board.
  Done when `/healthz` names it there and a browser plays it.
- [b] **A real cat's arrival on the owner's phone, picture first and video after.** Since
  2026-10-12 the test Pi's ObservANT posts to the owner's Home Assistant, whose automation
  (`docs/source/camera-streaming.md`, *A phone notification with the picture*) sends
  arrivals at 0.45 or more to the phone with `/arrival.jpg`, and updates that notification
  with a tap to `/arrival.mp4?t=` once the clip's event comes. Test arrivals posted to that
  webhook reached the phone; the service's own arrival and clip POSTs are proven against
  a loopback stand-in (`test-observant-package.sh`; OxidANT's `notify.rs`), and a
  clip from the packaged service on the cat photo played (16:21, 603 kB). The visit
  statistics, the outage alert, the departure that updates the notification with the stay
  and the 21:00 summary run in the same Home Assistant; the summary's first run (21:00)
  finished without an error, and a test departure set the stay. Blocked on a cat. Done
  when one's arrival lands on the phone with its picture, a tap plays its video, and its
  departure adds the stay.
  - 2026-10-14: real cats at the feeding trough and in the living room, 58 arrivals at 0.45
    or more counted by 12:26. Home Assistant's side ran, but many pushes failed with `not
    connected to local push notifications` (the minimal app was not connected; its
    *Persistent connection* wants *Always*), and 30 events were dropped at the
    automation's `max: 10`, now 40. Whether one reached the phone needs the owner's look.
- [b] **The Windows ObservANT with a camera, at a real logon.** The MSI works
  in the image and on a real Windows 11 host (`scripts/windows/observant/`, 2026-10-06),
  and `web.yml`'s `observant-windows` job packages and tests it around every web build.
  - **In the image:** `Test-ObservANTWindows.ps1` passed all 14 checks: the MSI's LAN-only
    firewall rule, the silent install, a scrubbed-environment run loading only its own
    modules, a `webrtcsrc` viewer decoding 60 frames, the bundled model finding the cat,
    and a clean uninstall.
  - **On the dev box** (Windows 11 Pro, no camera), installed and removed through UAC:
    - the firewall rule was an inbound allow for the exe, `LocalSubnet` only, and went with
      the uninstall;
    - started from its Startup shortcut, the exe served the page and a test pattern
      (`no camera found`), loading all 128 modules from its folder or Windows;
    - the test Pi reached the page through the rule, and a browser on another device on
      the LAN played the stream.
  - **The MSIX** (`-Msix`, 2026-10-06) passed `Test-ObservANTMsix.ps1 -Install` 12 of 12
    on the dev box, with a per-build test certificate trusted. The test Pi reached the page
    through its port rules.
  - **Still unproven:**
    - a camera: Media Foundation or kernel-streaming capture on a Windows host that has
      one;
    - the start at a real sign-in, for the MSI's Startup entry and the MSIX's startup
      task; the shell ran the shortcut, no logon did, and the task stays unregistered
      until one;
    - an MSIX signed by a certificate users already trust; `-MsixPfx` takes the owner's;
    - the arrival clip: the MSIX packs `gstisomp4.dll` from `:winamd64` (run 41720025415), but no
      recorded clip has been shown on Windows.
  - **The web build as Linux ships it** (2026-10-17): `Package-ObservANT.ps1` cuts the same
    renderers and maps, and on x64 runs `--precompress`, which `Test-ObservANTWindows.ps1` checks
    (camera-streaming.md, *The Windows ObservANT*). `web.yml` has run it since (2.2.1's release
    round, 2026-10-18); open: `.gz` files for arm64, whose producer cannot run on the amd64
    packaging host.
  - **arm64 ships too** (2026-10-16): cross-built in `:winarm64`, its MSI installed and tested on
    `windows-11-arm`, its MSIX packaged and checked, in every release; the hub's CON63 it waited
    on is done since 2026-10-11.
  - Autostart is a logon task by owner decision. A boot-time service would run in
    Session 0, and on a PC with a webcam it first needs proof that LocalSystem or
    LocalService can open the camera there at all.
- [b] **ObservANT flatpak on a real Linux desktop.** `package-observant.sh` builds it
  since 2026-10-06, and `web.yml` tests it on x64 and arm64 with the .deb and the
  AppImage.
  - In `:latest` it installed, answered `/healthz` from its sandbox, and headless Chrome
    played it over the LAN address. Its first start wrote the sign-in entry.
  - **On a real desktop** (Ubuntu GNOME, amd64, 2026-10-08): CI's bundle installed as a user
    install, fetched its runtime from Flathub (24.08, end-of-life), wrote the sign-in entry,
    and the host's Chrome played 582 frames over the LAN address.
  - **On runtime 26.08 since 2026-10-11:** `web.yml` run 38158462452 (7af04e4) built the bundle on
    `org.freedesktop.Platform/26.08` for x64 and arm64, and `test-observant-package.sh` installed and
    removed it on both (`PASS flatpak installs it`); the app flatpak of Linux x64 run 38158462860 built
    on 26.08 too.
  - **Still unproven:**
    - the start at a real sign-in (the entry is in place on that desktop);
    - a USB camera through `--device=all`.
  - It has no boot service and no Pi camera by design; those stay with the .deb and the
    AppImage.

- [b] **The riscv64 `.deb` is built by hand, on the board.** mintberrycrunch built and runs it
  (2026-10-13; camera-streaming.md § *Field tests on real boards*), but no lane builds or install-tests it:
  GitHub has no riscv64 runner, `test-observant-package.sh` needs the AppImage, the flatpak and a
  Chrome for Testing that riscv64 lacks, and a Raspberry Pi 5 cannot emulate the image (16 KiB
  pages, `third_party/OxidANT/docs/ci.md` § *The riscv64 lane*). A 4 KiB-page host could run
  `package-observant.sh` in the riscv64 `:latest` under QEMU, 20 to 30 times slower than the
  board's 8 min. Blocked on a runner, or on the hub making that QEMU path a lane.
- [b] **A cheaper model, or a cheaper picture.** Measured 2026-10-14 at 01:00, one minute
  each, CPU of the service process:
  - the test Pi (Pi 5, imx219, rotate 180, dark): 3 % of a core, no model run;
  - tabblscatcam (imx708, rotate 270): 21 %, no model run: resampling the turned picture,
    not the model. Since the camera captures 480x360 when turned a quarter (OxidANT
    `capture_size`, 2026-10-14) it is 4 % at night and 10 % by day with 11 model runs a
    minute; by daylight its turned picture is upright, undistorted and bordered as before;
  - mintberrycrunch (riscv64, C270, lit): 16 % of one of 8 cores, 12 model runs a minute.

  The model stays at 640x640. Measured 2026-10-15 with ModelANT c9b81a4 (whose `--size` export
  works since) on the 11 real arrival pictures of 2026-10-14, Pi 5, 2 threads, at the
  cameras' 0.25: 640 found the cat in 6 at 273 ms a run, 480 in 4 at 171 ms, 320 in 1 at
  97 ms. 480 lost both small cats at the living-room picture's edge and two feeding-trough
  scores fell from 0.86 and 0.63 to 0.40 and 0.35; with the motion gate the boards spend 2-4 %
  of a core, so the time is not worth the cats. `fps = 15` in a board's `observant.toml`
  still halves the capture cost at once, at a less smooth stream. Blocked on the owner: 15 fps
  or not.
- [b] **A board's speed is watched only by hand** (S, ★★). `scripts/linux/observant/bench/model.sh` and
  `viewer.sh` measure a board when someone runs them, against the baseline of 2026-10-14
  (camera-streaming.md, *Measuring performance*); the one `--perf-host` baseline is a desktop's
  (`perf/baseline-amd-ryzen-9-5950x-16-core-processor.json`). The boards report `stats.model_ms`,
  `capture_fps` and `cpu_percent` in `/healthz`, and nothing keeps them over time. First step: the 21:00
  summary (camera-streaming.md, *At 21:00 a summary*) carries the day's median `model_ms` beside the
  visits. That shows a slow release after the boards took it; it is no gate. No budget is set, as none
  was measured. Blocked on the owner: the summary runs in the owner's Home Assistant. The size is this
  step's; the audit's wider finding is L and lives in the other repos. Audit 2026-11-12.

## Language AI

- [ ] **LAI-F4: microphone input in the app** (M, ★★). Hub language-AI milestone 3 (`docs/language-ai.md`).

- [ ] **The web playground's stream has not run against a real endpoint** (S, ★★). Since 2026-11-16 the request asks
  for a stream with the usage last (owner decision, replacing LAI-F2's whole answer); the reader is tested on a fake
  transport and a fake fetch, but nobody read a cross-origin body as it arrived. Next: one run in a real browser
  against a real endpoint with CORS (owner). Done when a real server's answer appears word by word and Stop ends it.
- [ ] **A thinking model's reasoning can be read** (M, ★). It is counted and hidden on web and on native builds;
  the audit puts a collapsed view last, and it needs a widget in ANThology. Native builds get the count as
  `done`'s `thinkingChars`, and a reply without words ends as the `noAnswer` failure. Done when the page shows
  the count, and the text on request.
- **llguidance accepts the hub tiny model's tokenizer** (probe 2026-11-01, GenAI 0.17.0 in
  `:latest` 7d4d4129). `set_guidance("json_schema", ...)` loaded on both the tiny model and
  SmolLM2-135M; a schema with `maxLength`, no extra properties and fixed whitespace makes the tiny
  model decode `{"a":"#$%"}` and stop at its end token, so schema tests need no SmolLM2 fallback.
  An unbounded schema lets the tiny model emit whitespace until the budget ends. At that probe
  Windows' GenAI was built without guidance (hub LAI-H2), so a schema there answered the
  unsupported error. The hub pin d66d390 builds it with llguidance (the hub's
  `windows/scripts/build/Build-OnnxGenaiFromSource.ps1:66`), and OxidANT 254b7ea and AccelerANTgine
  2fb3ab7, both newer than the pins here, expect a schema answer there. No test here runs a
  schema on Windows (`integration_test/text_generate_test.dart` is Linux-only).

## Open — browser/WebAssembly feature parity

- [ ] **Port the existing OmniAccelerANT feature set to browser/WebAssembly with local AI inference** (L, ★★★).
  Owner request 2026-11-17: a hosted browser version with the app's functions and workflows, its AI run on the
  visitor's device with the family's own ONNX Runtime Web builds. The inventory, the architecture and the tests:
  [docs/source/browser-port.md](docs/source/browser-port.md).
  Owner decisions 2026-11-24:
  - Hosting: the app lives at `/app/` on this repo's docs site, built and uploaded in the docs job as
    BeschleunigerBallett's `/webgpu-demo` is (hub `docs/docs-sites.md` § *Proving a WebGPU page*). Its own
    `/app/.htaccess` sets COOP `same-origin`, COEP `require-corp`, `Permissions-Policy: camera=(self)` and the
    `.wasm` and `.mjs` types; the rest of the site stays as it is. The docs start page links the app
    prominently, with a picture or a short video. The app is the project's public showcase.
  - Updates: published like the docs, on every push to develop or main after a green pipeline.
  - Image detection: a new small page for still images: pick or drop a file; boxes and classes; WebGPU or CPU;
    ms per image; model provenance.
  - Text AI comes later, as a generation loop of its own on the hub's ORT Web in OxidANT, after image
    detection, hosting and the webcam. It needs a change to hub `docs/language-ai.md` (the local-engine row and
    the web row), made when that step starts. A JSON schema is refused visibly in the browser.
  - Defaults: models mirrored from the locks to the same origin and checked by SHA-256 in the browser; pre- and
    postprocessing from OxidANT's `vision_core` as wasm; Chromium with WebGPU, Safari and Firefox with WebGPU
    where present and the CPU build otherwise, checked by a hand protocol; ORT builds in the order JSPI,
    Asyncify, CPU; no STUN server by default on the public site; no tract in the browser; a separate hub
    htaccess template for isolated apps, so jotrockenmitlocken's stays untouched.
  Steps in order, each with its repo and check:
  1. Hub, coordinated with CON233: stage ORT Web per build (JSPI, Asyncify, CPU) from the amd64 image under
     `ort/<version>-<build hash>/`, with a manifest of hashes from the image's receipts and ORT's LICENSE and
     ThirdPartyNotices. Check: the manifest's hashes and file list.
     Done 2026-11-27: hub `linux/scripts/lib/stage-ort-web.py` with its suite and mutations
     ([hub docs-sites.md](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/docs/docs-sites.md#staging-ort-web-for-an-app)).
     It refuses a missing build and bytes that differ from the image's receipt. Checked on the arm64 image's
     files without bundles. Open: the run with the `ort.*.mjs` bundles in the amd64 docs job, with step 6's
     site build; CPU and JSEP have no image receipt yet (hub CON306).
  2. Hub: a headless-Chrome harness runs DEIM on `two_cats.jpg` in each build against the native ORT CPU run
     (`compare_detector_parity.py`), with each provider's share of nodes (`verify_ort_profile.py` gains WebGPU).
     Check: a parity report per build; it decides which builds ship.
     Harness 2026-11-28: hub `shared/python/ort_web_parity.py` with `ort-web-detector-parity.js` and its suite
     ([hub docs-sites.md](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/docs/docs-sites.md#detector-parity-of-the-ort-web-builds)).
     On the Pi 5 with the npm package's JS layer, so deciding nothing: Asyncify and CPU match the native run
     (worst IoU 0.999999, score difference 0.00003, two cats); JSPI failed once in four runs in a `Conv2dMM`
     (`No cached or pending pipeline for deferred dispatch`). JSEP cannot run DEIM: its WebGPU MaxPool lacks
     `ceil_mode`, so it is no fallback. GridSample, GatherElements and TopK run on WebGPU in the reduced builds.
     Open: the deciding reports with the image's own bundles from hub `ort-web-parity.yml` (amd64).
  3. OxidANT: `crates/vision_core_web`, `vision_core` as wasm with the COCO names, a wasm32 clippy gate, the
     contract cases in node. Check: every case bit for bit equal to native.
     Done 2026-11-24: OxidANT ebee710, and 33ba88e for its rustdoc anchors. `scripts/linux/vision-core-web.sh`
     builds the module for wasm32 in release and replays `inference-v1.json` in node against the native report,
     bit for bit: the tensor cases, RGB, RGBA and BGR frames, the decode cases, ten refusals (every kind but the
     size overflows, whose bound differs between wasm32 and a 64-bit host) and the class names. It runs as the
     gating CI step *vision_core on wasm32 against native* (action `vision-web`) after `fmt-clippy`, which
     lints `vision_core` and the wrapper for wasm32 too. Both are green on OxidANT develop (186a26a, run
     46072858253). The pin here carries the crate since 22c1342.
  4. Hub and here: the OxidANT pin (*Move the OxidANT pin to develop*, then at least the wasm module); the
     ORT-Web loader in hub `shared/web/`; here the `InferenceBackend` stub and web part, the worker binding,
     capability detection and the provenance panel, under dart2js and dart2wasm. Check: unit tests and a Chrome
     test showing each fallback reason.
     Done 2026-11-28: the OxidANT pin 02f7c97 already holds `vision_core_web`, so the pin did not move for it. Hub
     `shared/web/javascript/ort-web-loader.mjs` with `ort-web-loader-check.js` and its suites
     ([hub docs-sites.md](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/docs/docs-sites.md#loading-ort-web-in-an-app)).
     Here `lib/src/inference/`, `web/inference/inference_worker.mjs`, the Images page with the provenance panel
     (`/imageDetection`, linked from the AI page), and ORT Web staged into `/app/ort/` by `build-docs-site.sh`.
     `test-web-inference-fallbacks.sh` shows each fallback reason in Chrome; with ORT 1.31.1 the worker chose and
     loaded as planned in all six conditions. The Dart tests pass under DDC and dart2wasm in Chrome.
  5. Here: the still-image page. Check: two cats at 0.4 or more, and parity with the CPU reference in Chrome.
     Written 2026-11-28, not yet run: the Images page detects in a picked or dropped image in the inference
     worker, with OxidANT's `vision_core_web` built into `web/vision/` and the model from the hub mirror's
     `models/manifest.json`, checked by SHA-256. `test-web-image-detection.sh` checks two cats at 0.4 or more on
     CPU and JSPI and compares them with the hub's `compare_detector_parity.py`; the web lane runs it on amd64.
     Open: its first run, which no host here has done yet, and the model mirror in `docs.yml` (hub `app-models`,
     step 6).
  6. Hub and here: hosting. The hub's isolated-app htaccess template with its test, the model mirror with a web
     manifest, the app in the docs job at `/app/`, the start page's link and picture, header asserts in the live
     check. Check: `curl -sI` on `/app/` and the live check.
     Done 2026-11-24: the hub template with its suite, `isolated-apps` in `build-docs.yml`, the live check's
     `--isolated`, `build-docs-site.sh` with the app at `/app/` and no STUN server, the README's link and picture.
     Done 2026-11-25: the hub's `live-check` job runs `check-live-site.js` on `/app/` after each publish.
     Done 2026-11-28: `build-docs-site.sh` runs the hub's `mirror-app-models.py` after copying the app, before the
     web license inventory. It mirrors DEIM-D-FINE-N with its LICENSE and NOTICE from OxidANT's `models.lock` to
     `/app/models/<sha256>/`, with `models/manifest.json`
     ([hub docs-sites.md](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/docs/docs-sites.md#mirroring-an-apps-models)).
     The live check downloads each mirrored file and compares its SHA-256, so a page served in a model's place
     fails it. Open: the browser's fetch and hash check of the manifest's files (steps 4 and 5), and ORT Web
     under `/app/ort/` in the site build (step 1's open run).
  7. Here: the webcam: `getUserMedia`, the camera list, frames to the worker, the overlay, fps and ms. Check: a
     Chrome test with a fake camera, a hand protocol on a real GPU.
     Written 2026-11-28: `lib/src/camera/`, the worker's `detectFrame` with a transferred `ImageBitmap`, and the
     camera view on the Images page ([architecture](docs/source/browser-port.md#the-backend-and-the-worker)).
     `check-web-camera.sh` runs the camera suite in Chrome with its fake camera and again with none; the web
     lane runs it. Open: frames through the real worker and ORT, which only the amd64 lane's ORT bundles can
     run, and the hand protocol on a real GPU.
  8. Here: the web part of the license inventory, texts in English and German. Check: the licenses page lists
     exactly what `/app/` ships.
     Done 2026-11-28: `scripts/licenses/web-license-inventory.py` writes `assets/web-licenses/` into the built app
     from the files it ships: Dart packages from the build's depfiles and `NOTICES`, the engine's notices, wasm
     crates from the native inventory's new `wasm_roots`, ORT Web from `ort/manifest.json`, models from
     `models/manifest.json`, the rest from `web-components.json`. It fails on a shipped file without an entry and
     an entry without a file, runs at the end of `omni_web_app_build` and `build-docs-site.sh`, and the licenses
     route shows it on the web in English and German
     ([project operations](docs/source/project-operations.md#the-web-builds-license-inventory)).
     Open: the models reach the page once step 6's mirror call runs in `build-docs-site.sh` above the inventory
     line; the vision_core_web rule knows only the wasm-bindgen `.js` and `_bg.wasm` names, so step 4 adds any
     other file it stages; the first run on a fresh build is the docs job's.
  9. Here: remote modes: an explicit ObservANT address, the mixed-content notice, Chrome's local-network prompt.
     Check: a Chrome test with a fixture.
     Done 2026-11-28: the Stream page's address field (`lib/Pages/StreamPage/remote/`) behind the web
     `ObservantApi`, with typed errors, and `check-web-browser.sh --remote` in the web lane
     ([browser-port.md](docs/source/browser-port.md#remote-modes)). Open: settings, questions and the live
     picture from another origin, which ObservANT refuses by design (`own_page`); reads from another origin
     need it in ObservANT's `peers`, which also lists it as a camera.
  10. OxidANT and here, optional: the ESP32 over Web Serial, with a refusal where it is missing. Check: the
      refusal in Firefox, a hand test in Chromium.
  11. Hub, OxidANT and here: local text AI on the hub's tiny model, then SmolLM2 (tokenizer, chat template, KV
      cache, greedy). Check: `text-generation-v1` on the CPU build; `must_contain` where exact ids differ.
      Slices 1 and 2 done 2026-11-28: hub `shared/web/javascript/ort-web-generate.mjs` (KV cache, greedy, seeded
      sampling, stops) with ModelANT's int8 web export `smollm2_135m_instruct_web-v1`; OxidANT 3fbb6a38
      `kataglyphis_text_web` (`ChatTokenizer` over HF tokenizers and minijinja). Slice 3 written 2026-11-28: the
      hub mirror's `--genai` unpacks the model directory under `models/<archive sha256>/` (`kind: genai`, `files`),
      and `check-live-site.js --models` learns `files`. Here the AI Playground's *Local* source runs SmolLM2 in the
      inference worker on the web (`planText`, `loadText`, `generate`, `cancel`): planned on sight, loaded on click,
      each file checked by SHA-256 and kept in Cache Storage; chat history, streaming, stop, New conversation; the
      defaults temperature 0.7, top-p 0.9, 256 tokens with the knobs and the backend under *Advanced*; the English
      notice and examples; a low-memory warning; a JSON schema refused visibly. The pin here moves to OxidANT
      3fbb6a38 for it. `test-web-text-generation.sh` passes in Chrome on the Pi with the npm package's JS of ORT
      1.31.1: the tiny model streams `defg`, a cancel ends after 3 of 32 tokens, the schema is refused and a new
      worker loads from the cache, on the CPU, on SwiftShader (still the CPU build) and with WebGPU asked for (JSPI);
      `OMNI_WEB_TEXT_LLM=1` decodes SmolLM2's "The capital of France is Paris." at about 9 tokens/s on the CPU build.
      Open: the run with the amd64 image's own bundles in the web lane, SmolLM2 on a real GPU's WebGPU (the reduced
      WebGPU builds may lack `MatMulInteger`), the first upload of the 141 MB model files by the docs job, and the
      hand protocol in Firefox and Safari.
  12. Here and hub: the browser matrix, open gaps and the build, test and deploy commands in the docs. Check:
      the docs gates.
  13. Here: the hosted app as a PWA that installs and runs offline everywhere a browser runs (owner,
      2026-11-28). Static hosting stays: the host only has to set COOP/COEP, as the hub's isolated-app
      `.htaccess` does. Flutter's manifest and service worker exist; the service worker must cache `ort/`
      and `models/` (hash paths, so cached for good) and the app must say when it is offline. Add a page for
      browsers that cannot start it (no WebAssembly or no module workers) and for in-app browsers without a
      camera, which says to open it in Safari or Chrome. Check: in Chrome, WebKit and Firefox (Playwright,
      step 12) the app installs, a reload with the network off still detects in an image, and an old-browser
      stand-in gets the hint page instead of a white page.
  14. Hub and here, optional: the inference core as an npm package for other web apps: the worker, the hub's
      loader, `vision_core_web` and the model manifest with its license texts, without Flutter. Check: a
      plain Vite page installs it and detects two cats in Chrome.
  Done when the hosted app has tested browser equivalents for the inventoried functions and runs its local AI
  on the visitor's device with the family's own web builds; browser support, remaining gaps and reproducible
  build, test and deployment commands are documented; recurring functionality lives in versioned scripts in
  its owning repository.

## Open — packaging


- [ ] **`--onnx-check` from a real NVIDIA package with the pinned CUDA probe** (S, ★★). The OxidANT (02d1d88) and
  AccelerANTgine (82597da) pins run one kernel first and name the card
  (third_party/ANTfrastructure/docs/linux-accelerator-images.md, A card without a CUDA kernel). An older NVIDIA package with
  those pins' `liboxidant.so`, `libAccelerANTgine.so`, plugin, `libapp.so` and Flutter assets swapped in names the RTX 2080
  and exits 1 where the unmodified one stops on `cudaErrorNoKernelImageForDevice` (2026-11-04, in the CI image with the
  host's CUDA libraries). `--onnx-check` does not reach AccelerANTgine's own probe. Done when a real NVIDIA package with
  those pins, from an owner-dispatched `linux-gpu-candidates.yml` run, names the card the same way.

- [ ] **The NVIDIA packages have not run on a GPU they support** (S, ★★★). The Linux and Windows packages are built and
  passed on the CPU, and hosted runners have no GPU. Done on an RTX 30xx or newer when
  `compare_detector_parity.py` passes against the CPU and the profile shows the provider; the hub's
  `docs/gpu-artifact-receipts.md` has the commands. DirectML on an NVIDIA card is unproven too.
  The owner runs this on a machine with an NVIDIA GPU. No release until this and the Linux AMD check are done.

- [ ] **The Linux AMD packages have not run with the plugin module, on a card or off it** (S, ★★★). Hub CON231 step 2
  for this app. `:latest-rocm` has no in-tree MIGraphX provider any more, so the packages carry AMD's plugin module
  `libmigraphx-ep.so` beside the CPU core, and OxidANT a8fa8d5 registers it as `MIGraphX`
  (`docs/source/camera-streaming.md`, Linux GPU build selection). **Off the card, done 2026-11-20:** the
  `linux-gpu-candidates.yml` run 44719507853 with `gpu-tuple: amd-x64` passed all four steps below; on the hosted
  runner without a card the tar, the DEB and the AppImage each refused `migraphx` by name with `ProviderUnavailable:
  MIGraphX failed to register: <the package's module>` and ran `auto` on the CPU, with no crash and no HIP wait. The
  steps, for the record:
  1. `check-gpu-image-runtime.sh migraphx`: the image's CPU core against one wheel as its stripped twin, the module and
     its texts.
  2. The native build in the rocm image, then `check-bundle-closure.sh`: the hub's census with
     `--library-path lib/glibc:lib` on the real module (OxidANT run 43314831939 stopped there without the option).
  3. `verify-gpu-candidate.sh amd x64`: module and texts against the image's in tar, DEB and AppImage.
  4. The clean-host job: `migraphx` by name must fail with `ProviderUnavailable: MIGraphX failed to register: <the
     package's module>` and `auto` must run. On a host with ROCm and no card nobody has seen what registration does
     (an error, a crash or the 30 s HIP wait).
  One thing to watch on the card: the bundle holds the chain ONNX Runtime as two real files, `libonnxruntime.so.1`
  (the native plugin needs it) and `libonnxruntime.so` (OxidANT opens it by path). With stand-in libraries of that
  shape under glibc 2.41, the process held both copies, and a module without a run path bound its
  `libonnxruntime.so.1` import to the first while the second had opened it. Read from the build files and that test,
  not seen in the app. AMD's source takes the API from the registration call, so it may not matter.
  Under WSL on the RX 9070 XT even a plain HIP copy does not return (hub CON202), so the card run takes native Linux:
  the owner runs it under Ubuntu on that machine. Done when `profile-gpu-packages.sh <dir> amd x64 migraphx` passes
  there: `compare_detector_parity.py` against the CPU, and `verify_ort_profile.py --device migraphx` with the
  plugin's operators in the profile; the hub's `docs/gpu-artifact-receipts.md` has the commands. Three stand-ins go
  when the hub owns them (hub CON256 i, j): OxidANT's `stage_amdgpu_ep_notices` and `verify_amdgpu_ep_notices`,
  called through `gpu_source_plugin_texts`; `verify_tree` on the extracted AMD AppImage instead of the hub's
  `verify-ort-appimage-payload.sh`, which asks for exact wheel bytes; and `GPU_AMD_PLUGIN_MODULE`, the module name
  repeated for the clean-host job.

- [b] **CUDA still loads through the in-tree provider** (S, ★★). Owner, 2026-11-12: only AMD moves now. The hub's
  contract says the classic CUDA append is gone on the new NVIDIA image (hub CON256 f), and the published
  `:latest-nvidia` is still the old one. Blocked on that image and on an OxidANT pin that registers the CUDA plugin.
  Then, here: the `cuda` row of `omni_linux_ort_modules` (`rust_builder/linux/ort-device.cmake`),
  `select_gpu_runtime` and `require_gpu_module_set` (`scripts/linux/lib/bundle-runtime.sh`), the module lists of
  `check-gpu-image-runtime.sh` and `verify-gpu-candidate.sh`, the ONNX Runtime row of
  `scripts/licenses/native-components.json`, and their fixtures. Done when an NVIDIA candidate builds on the new
  image and its package checks pass.

## Open — code audit of 2026-11-12

What the code audit of 2026-11-12 found in the Stream page, the native plugin and this repo's gates; its ObservANT and
Language AI rows are in their sections above. A second engineer checked each row against the tree, except where it
says *(not double-checked)*. All of it is read from the code: nothing was built or run, and a number marked *not
measured* is computed. Rows are in order of impact, then size, the blocked ones last. A path that starts with
`android/`, `linux/` or `windows/` is the plugin's, under `packages/kataglyphis_native_inference/`; a bare Dart file
name is under `lib/Pages/StreamPage/`.

- [ ] **Android: PLAYING as a requirement, and a faster Kotlin loop** (S, ★). The emulator check proves since
  2026-11-21 that the plugin loads, initialises GStreamer and recovers from a source's `bus error` (run 44909804182:
  `ahcsrc` missing, `autovideosrc`'s fake source fails, `videotestsrc` plays), and the Dart suite names
  `command_failed`. Since 2026-11-28 the check requires a `play set_state(PLAYING): SUCCESS` in a 45 s window, which
  covers two failing sources at 15 s each (`gstreamer_native.cpp:500-502`), and prints when it first came (run
  46132772625: 10:24:26.298). Left: a dispatch-only workflow that compiles the Kotlin and runs its JVM test without
  the APK; its Gradle command is untested and its time not measured.

- [ ] **On Android a camera that dies still shows "Playing"** (M, ★★). Read from the code, on no device. After the
  start nothing reads the GStreamer bus: `android/src/main/cpp/gstreamer_native.cpp` reads it only inside a failing
  call (686, 706, 748), `logBusMessages` (117-150) has no caller, and "Playing" is Dart's own bool. `play()` returns
  true after a wait that timed out (752), and the wait is cut to 15 s (500-502) while the text says 20 s (702).
  Nothing under `lib/` watches the app's lifecycle, so nothing stops the pipeline in the background, and a camera
  permission granted later in the system settings needs an app restart. Closing the activity during a slow start can
  freeze it for up to 15 s: `onDetachedFromEngine` disposes on the platform thread and waits for `g_mutex`, which a
  waiting `setPipeline` holds. The first step is done (2026-11-16): `play()` answers false when its wait runs out,
  which reaches Dart as the existing play error instead of "Playing", and the texts say 15 s. Next: a
  `state` method that returns the pipeline state and drains the bus errors, asked every 2 s while the page says
  Playing; a stop on `AppLifecycleState.paused` and the last pipeline again on `resumed`; no `g_mutex` across a
  wait. Stays fixed by Dart tests on a faked `state` and by the emulator check of the first row.

- [ ] **The plugin pipeline's state machine is widget code** (L, ★★). `stream_page.dart` keeps the pipeline state and
  the fallback chain in the page's `State` with `setState` (73-125, 191-298). There is no busy guard: two source
  presses overlap, the first one's `play()` then fails with `command_failed`, and its fallback can override the second
  choice (198-244). Each test of it boots the whole app and waits 1 s of real time
  (`test/support/stream_page_app.dart:25-29`). The macOS row below comes first: it decides how much of the page is
  left to move. First step: only this pipeline moves into a pure-Dart `PluginPipelineController`, a `ChangeNotifier`
  over an `invoke` function with the phases idle, starting, playing, paused and failed, a busy guard and a typed
  problem. The web controller (`stream_controller.dart`) and `RustWebcamView` stay as they are; one status widget
  and its l10n keys for all three can follow. Stays fixed by controller tests with `fake_async` (overlapping
  requests, a stop during a start) and a source test that fails on `invokeMethod(` under `lib/Pages`; that test
  also needs the typed `create` of the MethodChannel row (`rust_webcam_view.dart:95`).

## Open — oxidation roadmap

The owner's decisions of 2026-11-21 on the oxidation review (D1 to D17, all as recommended): this app keeps
flutter_rust_bridge, drops its AccelerANTgine submodule, and takes new Rust API in one bundled regeneration.

- [ ] **Move the OxidANT pin to develop** (S–M, ★★★). The pin is 33ba88e, OxidANT's roadmap step 4 with
  `vision_core_web`. It carries the native `error:` fix 2afd994 and fee17c2, which sends a failed text turn and a
  refused ESP32 connect into the stream. `integration_test/text_generate_test.dart` expects a missing model directory
  to end the stream with a `failed` event of the kind `modelLoadFailed`. Left: the `[ci windows] [ci arm64] [ci web]
  [ci android]` run and that test's first green Linux run.

## Open — native C++ gates from the BeschleunigerBallett comparison

The owner's decisions of 2026-11-21 (D3, D8, D12 and the rest, as recommended); the shared pieces are hub CON290 to
CON294.

- [ ] **The sanitizer jobs check what their names say** (S, ★★). The x64 Debug job built an ASan+UBSan plugin gtest
  that no step ran (job 132992805094, log 9886-9907). Since 2026-11-28 `Build-Windows.ps1` stages it and its pdb
  out of the `x64_x64-ClangCL-Windows-Debug` tree the hub's sync skips (`Invoke-PluginGTest.ps1 -StageTo`), and
  the Debug job runs it against the `…-Debug-app` runtime with `UBSAN_OPTIONS=halt_on_error=1` (13 of 13 in
  on-request run 46132511591). Left: an ASan+UBSan plugin gtest in the Linux Debug tree. Since a6ee053 the x64 Debug plugin and gtest take ASan and UBSan from the
  hub's `Sanitizers.cmake` through `kci_plugin_quality`; AccelerANTgine's PUBLIC options carried them until then.
  Done since 2026-11-28: the arm64 Debug job's name, the Windows texture's `size_t` size math, the seeded ABI case,
  and OxidANT's length check before `knt_push_frame` (OxidANT 7a97c60, here with the next OxidANT pin).
- [ ] **Smaller native steps** (S each, ★). `/guard:cf` on the Windows runner after CON290, CET only after a launch
  smoke on CET-capable hardware (D8); `--privileged` dropped from `web.yml:56` and
  `linux-gpu-candidates.yml:119` if the lanes stay green; the Windows compiler cache fixed (0.94 % hits, save skipped,
  job 133499378065) before the hub hands its key to the other repos; D3's size change, read from the release
  artifacts before and after 9236da02, and a panic provoked in a profile build. D3 itself is in since 2026-11-21
  (`liboxidant.so` unwinds on Linux x64 and arm64, runs 44911736528 and 44911736662), and D12 too (CodeQL default
  setup for c-cpp and actions, the 96 alerts of three deleted workflows dismissed), and googletest's `URL_HASH` since
  2026-11-28.

## Open — waiting on the owner

- [b] **False arrivals on the test Pi: nearly gone, one mark left.** On 2026-10-12 and 13 a drying rack at
  the bottom edge of the test Pi's frame made dozens of "visits" a day at 0.26 to 0.65, each
  with a clip encode, and one reached the phone. Since 2026-10-14 two fixes are in place:
  a detection starts a visit only where something moved in the last 10 s, and the Camera
  page's "Not a cat" makes ObservANT ignore a boxed spot for good
  (`docs/source/camera-streaming.md`, *Detection, visits and /healthz* and the Camera page).
  - 2026-10-14 by 09:30: one rack visit (09:09, score 0.36, 172 s, as morning light or a
    hand on the laundry moved near it), against 33 by noon on 2026-10-12. Motion alone
    narrows it; the spot needs "Not a cat" once, which the owner presses on the Camera page
    while its box shows.

  Blocked on the owner marking the rack. Done when a day counts no visit the rack made,
  while a real cat still arrives.

## Agentic loop

Adopted 2026-09-13: `scripts/agentic-loop/` (config, runner wrappers, prompt overlays).
Engine, models and build driver: AGENTS.md § 2. Rules and run commands: AGENTS.md § 5.

## Quality queue

The top 5 of `logs/code-quality/queue.md` (`bash scripts/linux/quality-report.sh`), leaving out `doc-dupes-hub.allow`, which the owner keeps in every AGENTS.md; re-sync when it moves.

Owner decision 2026-11-20: only real code duplicates are merged; a pair that shares a parameter block, a test's setup
or fixture stubs stays, and a deliberate one gets a `code-dupes.allow` row with its reason. The rows below are of that kind.

- [ ] `code-dupes.allow:2` budget 103 (allow_budget_total): libjpeg-turbo's and pcre2's verbatim BSD licence texts
- [ ] `scripts/linux/tests/test-check-packaged-onnx-runtime.sh:1` 48 shared shingles with scripts/linux/tests/test-check-packaged-onnx-runtime.sh:58 (duplicated_blocks)
- [ ] `scripts/windows/tests/OrtRunner.Tests.ps1:153` 41 shared shingles with scripts/windows/tests/OrtRunner.Tests.ps1:233 (duplicated_blocks)
- [ ] `scripts/windows/tests/DetectorModel.Tests.ps1:31` 32 shared shingles with scripts/windows/tests/OnnxSelfCheck.Tests.ps1:3 (duplicated_blocks)
- [ ] `scripts/windows/Build-Windows.ps1:5` 29 shared shingles with scripts/windows/Invoke-LinuxLane.ps1:8 (duplicated_blocks)
