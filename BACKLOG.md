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

The installable ObservANT: `docs/source/observant.md`.
Linux amd64/arm64 ship as a .deb and an AppImage, proven on a Raspberry Pi 5 on
2026-10-05, and as a flatpak, proven in `:latest` on 2026-10-06. Windows x64 ships as an MSI
and an MSIX, proven on a Windows 11 host (2026-10-06); arm64 ships the same pair, its MSI
installed and tested on `windows-11-arm` and its MSIX checked (2026-10-16). These rows are
what the owner's goal still lacks.

- [b] **A USB webcam through `camera = "auto"` on amd64 or arm64.** Proven on riscv64:
  on 2026-10-13 the riscv64 board's unit found its C270 by itself (`v4l2src /dev/video9 (C270
  HD WEBCAM)`), `/healthz` named it and headless Chrome played 767 frames. The test Pi and
  the second Pi 5 have Pi cameras only. Blocked on a UVC camera at an amd64 or arm64 board.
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

- [b] **The riscv64 `.deb` is built by hand, on the board.** the riscv64 board built and runs it
  (2026-10-13; observant.md § *Where it runs*), but no lane builds or install-tests it:
  GitHub has no riscv64 runner, `test-observant-package.sh` needs the AppImage, the flatpak and a
  Chrome for Testing that riscv64 lacks, and a Raspberry Pi 5 cannot emulate the image (16 KiB
  pages, `third_party/OxidANT/docs/ci.md` § *The riscv64 lane*). A 4 KiB-page host could run
  `package-observant.sh` in the riscv64 `:latest` under QEMU, 20 to 30 times slower than the
  board's 8 min. Blocked on a runner, or on the hub making that QEMU path a lane. Owner 2026-11-30 (TP-W1.8): CI
  builds the riscv64 ObservANT; no riscv64 desktop app is a target.
- [b] **A cheaper model, or a cheaper picture.** Measured 2026-10-14 at 01:00, one minute
  each, CPU of the service process:
  - the test Pi (Pi 5, imx219, rotate 180, dark): 3 % of a core, no model run;
  - the second Pi 5 (imx708, rotate 270): 21 %, no model run: resampling the turned picture,
    not the model. Since the camera captures 480x360 when turned a quarter (OxidANT
    `capture_size`, 2026-10-14) it is 4 % at night and 10 % by day with 11 model runs a
    minute; by daylight its turned picture is upright, undistorted and bordered as before;
  - the riscv64 board (SpacemiT K3, C270, lit): 16 % of one of 8 cores, 12 model runs a minute.

  The model stays at 640x640. Measured 2026-10-15 with ModelANT c9b81a4 (whose `--size` export
  works since) on the 11 real arrival pictures of 2026-10-14, Pi 5, 2 threads, at the
  cameras' 0.25: 640 found the cat in 6 at 273 ms a run, 480 in 4 at 171 ms, 320 in 1 at
  97 ms. 480 lost both small cats at the living-room picture's edge and two feeding-trough
  scores fell from 0.86 and 0.63 to 0.40 and 0.35; with the motion gate the boards spend 2-4 %
  of a core, so the time is not worth the cats. `fps = 15` in a board's `observant.toml`
  still halves the capture cost at once, at a less smooth stream. Blocked on the owner: 15 fps
  or not.
- [b] **ObservANT on the K3's AI cores** (L, ★★). At best the model needs 100 ms there against 232 ms on the X100 cores
  (`docs/source/camera-performance.md` § *The K3's AI cores*). Our ONNX Runtime runs there too, but needs 719 ms. It has
  no code for SpacemiT's AI instructions. SpacemiT's provider has it. The published 2.0.9 loads only into SpacemiT's own
  1.24.2 build. The next one is to load into an unchanged 1.31.1 as a plugin, and the hub pins that version. Then the
  hub's riscv64 image can take it like its other plugin providers. Meanwhile, run the A100 cores for a day on the board,
  since another owner reports stalls under long load. Done when the service on the K3 reports a `model_ms` near 100 with
  the same visits. Blocked on SpacemiT: it has not published the plugin.
- [b] **Fair numbers for every board** (S, ★★). `BENCH_THREADS` in `scripts/linux/observant/bench/model.sh` times a board
  at every thread count. Only the K3 was measured that way. Done when `docs/source/camera-performance.md` § *Comparing
  boards fairly* has a Pi 5 and a Pi 4 row from the same release. Two switches of ONNX Runtime are off in the hub's build
  and worth a run of their own: `onnxruntime_USE_ARM_NEON_NCHWC` on a Pi 5, and `onnxruntime_USE_RVV_ZVFH` with the
  half-precision model on the K3's X100 cores. Blocked on the owner: access to the boards.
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

- [b] **LAI-F4: microphone input in the app** (M, ★★). Hub language-AI milestone 3 (`docs/language-ai.md`). Owner 2026-12-08: Linux and Windows first. The hub's speech row names Whisper base or small, and the image's GenAI 0.19 has the Whisper builder (ANTfrastructure #612). Not started: the export, the package and the microphone capture are separate steps across three repos.

- [b] **The web playground's stream has not run against a real endpoint** (S, ★★). Since 2026-11-16 the request asks
  for a stream with the usage last (owner decision, replacing LAI-F2's whole answer); the reader is tested on a fake
  transport and a fake fetch, but nobody read a cross-origin body as it arrived. Next: one run in a real browser
  against a real endpoint with CORS (owner). Done when a real server's answer appears word by word and Stop ends it. 2026-12-08, the owner's decision: the fake server now. `test-web-endpoint-stream.js` runs the reader in Chrome, cross-origin, against a fake OpenAI server with CORS: thirty words arrive over 3.5 s, the first at 124 ms, and a stop after five words ends the answer as cancelled and closes the request. Waiting for the owner: the real server.
- [x] **A thinking model's reasoning can be read** (M, ★). It is counted and hidden on web and on native builds;
  the audit puts a collapsed view last, and it needs a widget in ANThology. Native builds get the count as
  `done`'s `thinkingChars`, and a reply without words ends as the `noAnswer` failure. Done when the page shows
  the count, and the text on request. 2026-12-08: the count is shown (`N characters of thinking` in the figures
  line, ANThology #16), and ANThology's `ChatThinking` shows a text collapsed. Left: the text itself. OxidANT's
  splitter counts thinking and drops it, and `TextEvent` has no field for it. The text needs an OxidANT field,
  regenerated bindings, the worker's events and the endpoint path. Done 2026-12-08: the text reaches the app (OxidANT #86, OmniAccelerANT #89) and the collapsed view shows it. Left: the web path is proven by the next web lane, which rebuilds the wasm.
- **llguidance accepts the hub tiny model's tokenizer** (probe 2026-11-01, GenAI 0.17.0 in
  `:latest` 7d4d4129). `set_guidance("json_schema", ...)` loaded on both the tiny model and
  SmolLM2-135M; a schema with `maxLength`, no extra properties and fixed whitespace makes the tiny
  model decode `{"a":"#$%"}` and stop at its end token, so schema tests need no SmolLM2 fallback.
  An unbounded schema lets the tiny model emit whitespace until the budget ends. Windows x64's GenAI
  has llguidance, and `text_generate_test.dart`'s schema case is wired into both Windows lanes
  (arm64 skips it until hub LAI-H2), but no Windows run has answered it yet (TP-W2.2).

## Open — target parity (owner plan 2026-11-30)

Goal: the same feature IDs (camera C1-C10, agentic LLM A1-A8, frontend F1-F8) on every target, each proven by a
test or an approved n/a. Milestones: M0 green and honest, M1 CPU parity and a release, M2 EP choice and GPU receipts
(the gate for v2.3), M3 agentic v1, M4 agentic on the web, M5 the rest of CV and frontend, M6 Hailo and the extra
accelerators. The owner's decisions of 2026-11-30, which override older wording in the rows below:

- Scope: the desktop and web targets, android-arm64, the ObservANT boards and the ESP32 firmware in CI; no riscv64
  desktop app.
- web-client-server is the board's own page first; the hosted `/app/` controls paired boards after M4.
- Parity: the same feature IDs on every target, the model may differ per target; events (visits, clips, zones,
  questions) stay ObservANT-only.
- Releases: none until every GPU package has a hardware receipt; v2.3 waits for M2 (`release.yml`'s `gpu-receipts`).
- Agent consent: read tools run freely; every action asks first (an approve/deny card).
- The agent loop is Rust in OxidANT, shared by the app, ObservANT `/ask` and the browser (wasm).
- Baseline LLM: Qwen3-0.6B (Apache-2.0) for cpu, cuda, dml and web.
- MCP: neither server nor client for now.
- GPU proof: a scripted hand run per machine that records a receipt; no self-hosted runners.
- linux-arm64-nvidia: dropped, no lane and no release; the hub image stays.
- Hailo: the Pi 5 AI HAT+ 2 (Hailo-10H) is the proof device; x64 Hailo ships opt-in as "Hailo (experimental,
  unverified)", only when a device is found, never picked by `auto`, and a failing device errors, never falls back.
- TensorRT beside CUDA. Extra accelerators: Snapdragon X (DirectML and QNN) and MIGraphX on Windows; no OpenVINO,
  no WebNN.
- Model delivery: an in-app download from `llm.lock` with progress and SHA-256 on every target; model packages are
  not required.
- Windows default EP: `auto`, DirectML when it works, else the CPU; the running EP is shown.
- Frontend: hide pages a target cannot run; an EP picker users see; the native app as an ObservANT client;
  developer demos behind a switch.
- Android: the chain ORT with XNNPACK.
- Windows GPU installers get a product identity per variant (CPU, NVIDIA, AMD side by side).
- Endpoint fallback is allowed: local first, a configured OpenAI-compatible endpoint second; the UI names which
  one answered.
- The browser's JSON schema refusal is lifted once llguidance runs in the browser.

Owned elsewhere:

- TP-W1.7's image half (espup and ESP-IDF in the image): hub CON309.
- TP-W2.1's GPU half (CUDA GenAI for NVIDIA, D3D12Core for DirectML): hub CON332; GenAI's relative run path: hub
  CON307.
- TP-W0.3's live check that runs inference on the published `/app/`: hub CON311.
- TP-W2.3 and TP-W6.6, the Qwen3-0.6B exports for cpu, cuda, dml and web with a tool-call contract case: ModelANT,
  hub `docs/language-ai.md` LAI-M4. `qwen3_0_6b-v1` (cpu) and `qwen3_0_6b_dml-v1` are released; the web runs the cpu
  export. A6 is proven on Linux x64 (`text_generate_test.dart`, Qwen3 from the catalog calls `get_weather` for
  Paris) and on the web lane (`OMNI_WEB_TEXT_LLM=qwen3`), 2026-12-07. Left: CUDA, which no CPU runner can check
  (ModelANT CHANGELOG), and the other targets' lanes.
- TP-W2.4, local text on Android: OxidANT TP-W2.4 (#78); GenAI for Android in the image: hub LAI-H6 (#588). The APK
  copies the image's `libonnxruntime{,-genai}.so` beside the Rust core. `agentTabOffered` opens the Agent tab once
  `textLocalAvailable()` is true. Left: an emulator run on the first image that carries it.
- TP-W3.6, CUDA as the plugin EP: OxidANT's *CUDA still loads the old way* row and the packaging row below.
- TP-W3.7, a `tensorrt` device: OxidANT TP-W3.7.
- TP-W4.2's Images half, `detect_rgba_on` on a named device that reports its engine and model: OxidANT 3f7300b9 and
  19097cd8 (done, 2026-12-03; the pin before them had only `detect_rgba`, with no device, engine or model).
- TP-W5.4's core half, libcamerasrc capture moved into `crates/media`: OxidANT TP-W5.4.
- TP-W6.1, tool calls in the family text contract: hub CON308. This repo's half is done (2026-12-08):
  `test-endpoint-tool-calls.sh` replays the contract's 20 endpoint cases through `endpoint-generate.mjs`. The
  `template` cases are the local backend's, OxidANT's replay (its TP-W6.2).
- TP-W6.8, an agentic `/ask`: OxidANT; its tool calls and agent loop (TP-W6.2, TP-W6.3) are in the pin. The
  packaged service answers it through an endpoint (`test-observant-package.sh`, 2026-12-07).
- TP-W7.1, the detector as a HEF for Hailo-10H: hub CON315 (ModelANT). TP-W7.2, the Hailo backend: OxidANT
  TP-W7.2. TP-W7.3's hub half (the libhailort packaging contract, `hailo_pci`): hub CON313. TP-W7.5, Hailo-10H
  GenAI: hub LAI-H6's spikes.
- TP-W8.2's image half, Firefox and WebKit for Playwright: hub CON312 (after CON137).
- TP-W8.5, the ESP32 protocol crate as wasm for Web Serial: OxidANT TP-W8.5; the page is the browser port's step 10.
- TP-W8.9, receipts for the CPU and JSEP web builds: hub CON306.
- TP-W11.1's QNN device: OxidANT TP-W11.1. TP-W11.3, MIGraphX on Windows: OxidANT TP-W11.3 and hub CON314.

- [b] **TP-W0.3: `/app/` publishes only a SHA the browser suites passed** (S, ★★★). Since 2026-11-30 `docs.yml`
  publishes only after every other push run of its commit is green (hub `build-docs.yml` `await-green`, 089bbd89),
  and skips a commit the branch moved past. Since 2026-12-01 it also needs a green `web / Flutter web build` at the
  commit (hub `await-green-jobs`, fadf44e9f) and otherwise withholds the publish: docs run 46693238507, on a push
  without `[ci web]`, ended `withheld` and skipped the publish. Left: `main` publishes only
  once `release.yml`, `gpu-promote`'s `gpu-receipts` environment included, completes green within the 300 min
  wait (TP-W3.1). Inference in the live check: hub CON311. Blocked: main's publish waits for release.yml's gpu-receipts environment, which needs the GPU hand receipts (TP-W3.1).
- [b] **TP-W1.5: GPU webcam and text steps in both candidate workflows** (M, ★★★). A session must report `ort on
  <cuda|migraphx|directml>` and a GenAI decode must run on the GPU. Depends on TP-W3.1. Since 2026-12-02 both hand
  runs carry both: every format runs `--webcam-check` (a test-pattern frame through the plugin's texture and
  `knt_push_frame`, `ort on` the tuple's provider required) and `--text-check` on the tiny model with the GenAI
  provider, then the CPU when that one is refused; `gpu_hand_results.py` grades them into `results.json`, which
  `gpu-receipt.yml` requires and uploads beside the unchanged receipt (gpu-packages.md § *GPU receipts*).
  No package can decode on its GPU yet: Linux and Windows NVIDIA lack GenAI's CUDA library, Windows AMD
  `D3D12Core.dll` (both hub CON332), and Linux AMD has no GenAI route (OxidANT, *GenAI on MIGraphX*), so every
  receipt is expected to record a CPU decode and why. Left: the owner's four hand runs; done when a receipt
  carries both results with the decode on the GPU, or the owner accepts the CPU decode until CON332. Blocked: the owner's four GPU hand runs (hardware); it depends on TP-W3.1.
- [x] **TP-W1.9: parity cells without a row of their own** (S, ★★). `docs/parity.toml` cells no other row closes:
  the blank-frame half of C2 on the web build (`test-web-image-detection.sh`) and on the ObservANT package, and C9
  (the ESP32 reaction) on Android. Done when each is a test or an owner-approved n/a.
- [x] **TP-W1.7: a firmware lane** (M, ★★). Build `firmware/esp32-s3`, `firmware/esp32-s3-probe` and the
  `firmware/esp32-s3-eye` app in CI from the image (`scripts/linux/esp32/`). Depends on hub CON309. Done when a push
  that breaks any of the three firmware builds fails the lane.
  2026-12-08, in source: `firmware.yml` builds `firmware/esp32-s3` and `firmware/esp32-s3-probe` in the image (`--locked`;
  `esp32-s3`'s Cargo.lock was stale and is updated). Proved in a container from `:latest` after the installer: both trees
  finished. Open: the EYE app. Its ESP-WHO lock pins esp-dl 3.2.4, its patches target 3.3.13, and the C++ build fails on
  `RGB565BE`. Decision for the owner: esp-dl 3.3.13 with a repo-owned lock, or the patches for 3.2.4. Then `FIRMWARE_EYE=1`
  joins the lane.
  Done 2026-12-08, the owner's decision: esp-dl 3.2.4 with ESP-WHO's lock (BSP 5.0.2, esp32-camera 2.1.4). The
  EYE app builds in the image with that lock, and the 3.3.13 patches are gone. The lane builds all three trees. The
  image proof is a manual run of firmware.yml after the image rebuild; the push trigger returns with it.
- [b] **TP-W2.1: the chain GenAI and llguidance in every desktop package** (M, ★★★). Since 2026-11-30 GenAI (llguidance
  linked in) is staged beside the x64 and arm64 runners by the hub's `Copy-ChainGenAiBeside` and stamped, bundled
  in Linux `bundle/lib` by `rust_builder/linux/CMakeLists.txt`, and licensed (`native-components.json`); OxidANT
  a1a95cda preloads the chain ORT for it. Left: CUDA GenAI for NVIDIA and D3D12Core for DirectML (hub CON332). Linux is proven:
  run 46477723196 decoded `defg` with the bundle and with the `.deb`, AppImage and tarball on a bare Ubuntu 26.04
  (TP-W1.4, done), and 46487520327 decoded it with the installed MSI and MSIX on x64 and arm64. The llguidance crates' original texts are generated from its pinned Cargo.lock
  (`scripts/licenses/vendor/llguidance/`) by the inventory's Cargo path and drift-checked by the lanes (0ef416a4). Blocked: CUDA GenAI and D3D12Core need the image (hub CON332) and the GPU receipts.
- [b] **TP-W2.2: in-app model download** (M, ★★★). Fetch from OxidANT's `llm.lock` with progress and SHA-256 on every
  target; no typed model paths (F5). Done when the AI page loads a fetched SmolLM2 on Linux, Windows and the web, and
  a byte changed in the file fails the check. Since 2026-12-01 the native page downloads the lock's models (OxidANT
  a16bbcc5, `native_model_panel.dart`), the typed field is gone, and `text_generate_test.dart` refuses a served archive
  with a changed byte, decodes the whole one, and downloads SmolLM2 through the page's store; the web refuses a
  mirror with a changed byte (`test-web-text-generation.sh`, local run green). In the image the Linux test passed 7 of 7,
  SmolLM2 downloaded from its GitHub release and answering `Paris`; the Linux x64 lane passed it (run 46746568251).
  The web lane loads the lock's SmolLM2 in Chrome too (`OMNI_WEB_TEXT_LLM=1`, `Paris` in the image on 2026-12-07), so
  the web and Linux x64 cells are done. Left: both Windows lanes' runs of that test; since 3cb4265 (TP-W1.3) its
  tests share one `initRustLibOnce`, and a failing one fails the step. Blocked: both Windows lanes' runs of its test (CI runners).
- [b] **TP-W3.1: GPU receipts, and the release promotes only receipted bytes** (M, ★★★). Since 2026-12-01 the code is
  in: `gpu-hand-receipt.sh` (Linux) and `Invoke-GpuHandReceipt.ps1` (Windows) profile a run's candidate on the GPU and
  file its receipt through `gpu-receipt.yml`; `release.yml`'s `gpu-promote`, held in the `gpu-receipts` environment,
  stages a package only through the hub's `resolve-gpu-producer` and `stage_gpu_artifact.py`; `test-gpu-receipt-promotion.py`
  dry-runs it with fake receipts (gpu-packages.md § *GPU receipts*). Since 2026-12-01 only a receipt run the
  owner both dispatched and triggered counts (`pick-gpu-hand-receipt.py`), the owner is the environment's required
  reviewer, and the self-hosted `gpu-profile` jobs are gone. Left: the owner's hand runs. For a
  release run `RUN`, in a checkout at its commit: RTX 2080 Linux `bash scripts/linux/gpu-hand-receipt.sh RUN nvidia`,
  RTX 2080 Windows `pwsh -File scripts/windows/Invoke-GpuHandReceipt.ps1 -RunId RUN -Vendor nvidia`, RX 9070 XT Linux
  `bash scripts/linux/gpu-hand-receipt.sh RUN amd`, RX 9070 XT Windows `pwsh -File
  scripts/windows/Invoke-GpuHandReceipt.ps1 -RunId RUN -Vendor amd -DirectMLIndex N`; then approve `gpu-promote`. Done
  when a release dry run promotes a receipted package and refuses one without a receipt. Blocked: the owner's GPU hand receipts (hardware).
- [b] **TP-W3.3: GPU host versions, and a start that names a missing library** (S, ★★★). The packages use the host's
  GPU runtime by contract (`scripts/linux/lib/bundle-runtime.sh`); never bundle CUDA. Since 2026-12-02
  camera-native.md § *Linux GPU build selection* links the hub's table of driver, CUDA, cuDNN, ROCm and MIGraphX
  versions (hub 14f40215), and the clean-host job asks every Linux GPU package (NVIDIA too) for its own device on a
  runner without the runtime: the refusal must name a missing library the package does not ship
  (`omni_verify_missing_host_library`; `test-check-packaged-onnx-runtime.sh` and three mutation recipes). Left: the
  first `[ci gpu-lin]` run green on the real packages, and the same for the Windows GPU installers. Blocked: the first [ci gpu-lin] run on the real packages and the Windows GPU installers (GPU runners).
- [x] **TP-W3.8: a Windows product identity per GPU variant** (S, ★★). Done 2026-12-02: `Get-WindowsInstallerIdentity`
  (`WindowsGpuBuild.Common.psm1`) gives each variant its MSI UpgradeCode, product name, folders, registry key and MSIX
  identity (`Kataglyphis.OmniAccelerANT`, `.NVIDIA`, `.AMD`); the CPU UpgradeCode is unchanged. Proof: in `:winamd64`,
  the real `.wxs` and manifest over a fixture app built all three MSI and MSIX with distinct UpgradeCode, ProductCode
  and identity, the three MSIs installed side by side and each removed alone; `GpuBuild.Tests.ps1`'s three identity
  cases (mutation-checked) and `test/pinned_artefacts_test.dart`. Not run: MSIX side by side (no AppX deployment in a
  container, and no lane installs two variants) and a real GPU package (`windows-gpu-candidates.yml`).
- [x] **TP-W4.2: an EP picker and chip on the Stream, AI and Images pages** (M, ★★★). Stream and AI are in
  (OxidANT pin 540fa528): the Stream page's *Device* picker probes `inferenceDevices()` on a click, never on start,
  and sends `WebcamStreamConfig.device`; the AI page offers only `textProviders()`; both chip the running engine,
  and an ObservANT line chips `/healthz`'s `backend` and `execution_provider` (`lib/src/inference/execution_providers.dart`;
  `test/execution_providers_test.dart`, `test/rust_webcam_view_test.dart`, `test/ai_playground_test.dart`,
  `test/detection_status_test.dart`). The Images, Stream and AI chips name the model (OxidANT 19097cd8's `detect_rgba_on`
  and f1cd0677's `DetectionEvent.model`; `test/native_image_detection_page_test.dart`, `test/rust_webcam_view_test.dart`,
  `integration_test/webcam_frame_test.dart`). The AI chip names the chat's model directory or the agent's local model.
  Done 2026-12-03: the ObservANT line names the model too (OxidANT 30886b8f's `/healthz` `model`;
  `test/detection_status_test.dart`), so every chip names it. The Dart gate passes with the pin on 30886b8f (584 tests).
- [b] **TP-W4.3: `auto` is the Windows default** (S, ★★★). The code is in: `Build-Windows.ps1 -OrtProvider` and the
  runner default to `auto` (the CPU package, nothing stamped; the core runs DirectML when it loads, else the CPU),
  `cpu` stamps `KATAGLYPHIS_ORT_DEVICE=cpu` without a GPU marker (`scripts/windows/tests/test-ort-device.py`), and
  `webcam_frame_test.dart` accepts `ort on directml` on Windows. Left: the owner's DirectML receipts on NVIDIA, AMD
  and Snapdragon. Done when the CPU package runs DirectML on those three and the CPU elsewhere. Blocked: the owner's DirectML receipts on NVIDIA, AMD and Snapdragon (hardware).
- [x] **TP-W4.4: an EP choice for the browser's detector** (S, ★★). The AI page offers Auto, WebGPU and CPU; the
  Images page and the browser camera take whatever the worker plans. The worker already takes a `build` for
  detection. Done when both offer Auto, WebGPU and CPU, a refusal names why, and the chip shows what ran.
  Done 2026-12-06: both pages share one picker and keep the choice between them (`detector_backend_picker.dart`);
  a new choice starts a fresh worker, which resolves it as the text model's (`test/image_detection_page_test.dart`,
  `test/browser_camera_section_test.dart`, `test/inference_backend_web_test.dart`). In the image's Chrome the real
  worker ran Auto and CPU on the CPU build, WebGPU on JSPI, and refused WebGPU without an adapter by name.
- [x] **TP-W5.2: browser camera controls** (S, ★★★). A threshold slider and a class filter from `classNames()` (the
  browser has neither; native is single-select, `rust_webcam_view.dart`); detection moves onto the camera page.
  Depends on TP-W9.2. Done when the Chrome camera suite filters by class and threshold. Done 2026-12-06: the worker's
  `classNames` op names the classes, the browser camera has TP-W9.2's `DetectionControls` and sits on the Stream page
  (`BrowserCameraSection`), no longer on Images; `check-web-camera.sh` runs `test/browser_camera_web_test.dart` on
  Chrome's fake camera, which filters by class and threshold.
- [b] **TP-W5.3: detection on Android** (L, ★★). The image's Android ORT with XNNPACK (OxidANT TP-W5.3), an appsink
  tee in the plugin, `DetectionEvent`s into the shared view (`lib/src/camera_view/`, TP-W9.2; Android's F2 cell); the
  camera is a preview today. Done when the emulator check reports `ort on xnnpack` (or `cpu`) for a test-pattern
  frame.
  2026-12-07: the tee, `latestFrame`, the APK's ORT and detector, and the emulator check's `frame detection:` line
  are built. Still to do: the emulator run on the Android lane (this host has no KVM). Blocked: the emulator check's `frame detection:` line from CI; run 47900007163 is still queued on GitHub.
- [b] **TP-W5.4: the Pi CSI camera in the app** (M, ★★). After OxidANT TP-W5.4: `libcamerasrc` and its IPA modules in
  the arm64 bundle and in `check-bundle-gst-elements.sh`. Done when the element gate requires `libcamerasrc` and a
  Pi 5 shows its camera in the app. Since 2026-12-07 the arm64 bundle copies `libcamerasrc` from the image's
  libcamera, and the element gate requires it there (`with_libcamera`). libcamera itself, with its IPA modules,
  stays the host's, as in ObservANT's package. Left: OxidANT #77 in the pin, the arm64 lane's run, and the Pi 5. Blocked: the arm64 lane's run and a Pi 5 with its camera (hardware).
- [b] **TP-W5.5: dated real-camera hand runs** (S, ★★). USB on x64 Linux, a Pi 5, the Windows MSI
  (`mfvideosrc`/`ksvideosrc`) and a Snapdragon; each recorded with date, package and EP. Done when all four are in
  `docs/source/camera-streaming.md`. Blocked: four dated real-camera hand runs (USB, Pi 5, Windows MSI, Snapdragon; hardware).
- [b] **TP-W5.6: the native app as an ObservANT client** (L, ★★). A `dart:io` `ObservantApi` and a WebRTC receiver
  (`webrtcsrc` into the knt texture, with OxidANT). Done when the Linux app shows a board's stream and status. Blocked: a board that streams ObservANT, and the Linux app on the same network (the owner's hand check).
- [b] **TP-W5.7: ESP32 on Windows COMx and arm64 hosts; ObservANT forwards to a USB board** (S-M, ★★). Done when a
  board's LED reacts on a Windows host, an arm64 host and to an ObservANT detection. Blocked: an ESP32 on a Windows host, an arm64 host and a USB board (hardware).
- [b] **TP-W5.9: GPU ObservANT** (M-L, ★★). The Windows ObservANT already stages DirectML.dll
  (`Package-ObservANT.ps1` through `Copy-ChainOrtBeside`) and `/healthz` names the EP; on Windows it may need only the
  selection and a receipt; Linux needs a GPU variant. Depends on TP-W3.1. Done when a receipt shows ObservANT on a GPU. Blocked: an ObservANT GPU receipt (TP-W3.1, hardware).
- [b] **TP-W6.4: the agent's tool registry over app state** (L, ★★★). Linux and Windows have it (2026-12-01):
  OxidANT's Rust read tools and the app's acts behind Approve (`agent_acts.dart`, `agent_test.dart`); the web has
  the browser loop with `set_observant_settings` behind Approve (2026-12-02, `test/agent_mode_test.dart`, the web
  lane's `test-web-text-generation.sh`). The packaged ObservANT reads `day_summary` and waits for Approve on
  `set_observant_settings` (2026-12-07, `test-observant-package.sh`). Left: Android's acts, whose Agent tab is
  hidden until TP-W2.4. `start_camera` is refused
  unless the Stream page is open (`test/agent_mode_test.dart`, `test/agent_live_test.dart`). Done when those run in
  a test and none acts without an approval. Blocked: Android's acts, whose Agent tab stays hidden until TP-W2.4 is proven on a device.
- [b] **TP-W6.9: the agent test on every lane** (M, ★★★). `integration_test/agent_test.dart` runs on the Linux
  lanes; a reordered call script fails it (2026-12-01, in the image). It is wired into `desktop_test.dart` on both
  Windows lanes, which runs none of its tests yet (TP-W2.2). The web lane runs the browser loop on the hub's tiny model in Chrome: an approved act, a denied one and a
  read tool (2026-12-02, `test-web-text-generation.sh`). Left: the Windows lanes, and one Qwen3-0.6B run per
  accelerator. Blocked: the Windows lanes and one Qwen3-0.6B run per accelerator (CI runners and GPUs).
- [x] **TP-W6.11: the web agent on a configured endpoint** (S-M, ★★). Done 2026-12-02: with no browser model loaded
  the worker runs OxidANT's `agentRun` on the hub's `endpoint-generate.mjs` (hub CON339, OxidANT's `advanceMessages`);
  the loaded model wins, and the panel names who answered. Proof: `test-web-text-generation.sh` in the image, the
  endpoint run before any model loads (`step>tool_call>approval_needed>tool_result>step>piece>piece>done`);
  `test/agent_mode_test.dart`, `test/browser_text_test.dart`, `test/text_engine_web_test.dart`. Not run against a
  real server or across origins (CORS is the server's).
- [x] **TP-W6.12: the Stream page shows `/ask`'s act and who answered** (S, ★★). Done 2026-12-02: `approval_needed`
  (a 202 or its NDJSON line) shows the act with Approve and Deny, which go to `/ask/approve`; under an answer the
  panel names `answered_by` and `model`. Proof: `test/visit_questions_test.dart`'s three `/ask's act` cases. Not
  run against a real ObservANT.
- [b] **TP-W6.10: the playground offers Qwen3 in the browser** (S, ★★). The worker loads `qwen3_0_6b` by `model`
  with `tools` (2026-12-01; `OMNI_WEB_TEXT_LLM=qwen3` green in the image); the browser test checks the call, never
  token ids, since ORT Web's wasm parts from native at token 85. The OxidANT pin carries `kataglyphis_text_web`'s
  pycompat and tools since dd419cb6. The browser panel's picker passes `model`, and `build-docs-site.sh` mirrors
  Qwen3 after SmolLM2 (2026-12-02, `test/browser_text_test.dart`, `test-build-docs-site.sh`). Left: the hosted
  playground answering with Qwen3 after the next site deploy. Done when it does. Blocked: the hosted playground answers with Qwen3 only after a site deploy, which waits for the image rebuild (hub #592).
- [b] **TP-W7.3: Hailo packaging and host contract** (M, ★). libhailort with its licence rows, the `hailo_pci` DKMS
  and the video group, the flatpak device argument, the Windows driver; the shared contract is hub CON313. Blocked
  on OxidANT TP-W7.2. Done when a package with a Hailo device found offers "Hailo (experimental, unverified)".
- [b] **TP-W7.4: ObservANT on Hailo on the Pi 5 AI HAT+ 2** (M, ★). The proof device for Hailo. Blocked on OxidANT
  TP-W7.2 and the HEF (hub CON315). Done when a board's `/healthz` names Hailo and a receipt matches the CPU's cats.
- [b] **TP-W8.1: WebGPU on a real GPU, by hand** (M, ★★). Detector parity and SmolLM2 on WebGPU in Chrome on the
  owner's GPU (the reduced WebGPU builds may lack `MatMulInteger`). Done when the browser port's hand protocol has a
  dated result per GPU vendor. Blocked: a dated WebGPU result per GPU vendor, on the owner's GPU (hardware).
- [ ] **TP-W8.2: Playwright on Chromium, Firefox and WebKit** (M, ★★). The browser suites in all three, plus a mobile
  hand check (browser port step 12). Depends on hub CON312. Done when the web lane runs each suite in all three.
- TP-W8.3, the hosted app as a PWA with a hint page: the browser port's step 13.
  2026-12-08, the app's part: the image installs WebKit and Firefox beside Chromium (hub CON312). Left: the web lane
  runs no browser suite in Firefox or WebKit yet. `linux/webserver/scripts/flutter_capture_console_errors.py` launches
  Chromium only (`--chromium-bin`), and the web lanes do not run it yet (CON137). Next: an engine option in that script,
  then the capture step in both web lanes for each engine.
  2026-12-08, the app's part, in source: the web lane runs the Playwright console capture of the built app in
  Chromium, Firefox and WebKit (`test-web-capture-engines.sh`, the hub's `--engine`, ANTfrastructure #611). It skips
  with a notice on an image without Playwright, so the first image rebuild with it proves the three engines. Left: the
  node suites (`check-web-browser.sh`, the CDP checks) still run in Chrome only, and the mobile hand check is the owner's.
- [x] **TP-W8.4: storage for the 141 MB model** (S, ★★). `navigator.storage.persist()`, `estimate()` before the
  download, and a quota error named on the page. Done when a Chrome test with a small quota shows the error.
  Done 2026-12-08: the worker refuses with `storage-quota` before the first byte, and the page asks `persist()`.
  `test-web-text-generation.sh` loads under a 1 kB quota in Chrome: refused, no model fetched. The quota comes from a
  module that stubs `estimate()`, since this Chrome ignores CDP's `Storage.overrideQuotaForOrigin`. The panel test
  checks the page's wording.
- [b] **TP-W8.6: acting on a remote ObservANT from `/app/`** (L, ★). Pairing or auth, HTTPS on the board, TURN
  (browser port step 9's open part); OxidANT owns it. Blocked: after M4 (owner).
- [x] **TP-W8.7: the board's own page runs the browser features or hides them** (M, ★★). ORT Web, the model mirror
  and HTTPS on the ObservANT page, or the pages that need them hidden there. Done when the board page shows no dead
  page. Done 2026-12-06 by hiding: both ObservANT packages stamp `<meta name="omni-host" content="observant">` into
  the page, which makes it the `board` target (`lib/app_target.dart`), whose rail and router leave out the AI and
  Images pages (`test/app_layout_test.dart`, `test/host_marker_web_test.dart`, `test-observant-package.sh`).
- [x] **TP-W8.10: the browser features on the board's own page** (M, ★). ORT Web and the model mirror in the
  ObservANT package, served over HTTPS so the loader can verify them. Done when the board page shows its AI and
  Images pages, and they detect and chat there as on the docs site. Done 2026-12-08 (owner's decision): the board page keeps the AI and Images pages hidden, as TP-W8.7 does.
- [b] **TP-W8.8: a versioned release carries the web build in ObservANT** (S, ★★). Done when a release's ObservANT
  packages serve the same web build as `/app/` at that tag. Owner 2026-12-08: the release comes after the image rebuild, so the packages carry the proven web build.
- [x] **TP-W9.1: navigation by capability** (M, ★★). Availability per page in `lib/app_pages.dart`, linked routes
  (Images) included; `app_layout_test` per `TargetPlatformVariant` and `check-web-browser.sh` assert each target's
  page set. Done when no target shows a dead page.
- [x] **TP-W9.2: one camera view** (L, ★★). A shared controller, one painter (`DetectionOverlayPainter` and the
  Images page's `_BoxesPainter` merged), one stats and provenance widget for the local, browser and remote backends;
  shared widgets go to ANThology. Done when the three backends render through the same widgets. Done 2026-12-06:
  `lib/src/camera_view/` holds `DetectionSettings` (threshold and classes; `WebcamControl` extends it),
  `DetectionFrame`, one `DetectionOverlayPainter`, `DetectionStats` and `DetectionControls` (a multi-class filter,
  empty keeps every class, as the core's `classes` does). The native webcam, the browser's camera, both Images pages
  and ObservANT's WebRTC picture and engine chip render through them; `test/camera_view_test.dart` and an assertion
  per backend's test pin it. The move into ANThology waits for a second app that needs the widgets.
- [x] **TP-W9.3: translate the native pages** (M, ★★). A source test fails on a `Text('…')` literal under
  `lib/Pages`. Done when the test passes and German shows on every page. Done 2026-12-03:
  `test/no_hard_coded_page_text_test.dart` passes; the 14 literals and the two counted texts (`no frames for … s`,
  `… classes`) go through ARB keys with German values in `app_de.arb`. The device and webcam test harnesses get the
  localization delegates, and the Stream test finds its buttons by their localized text.
- [x] **TP-W9.4: shared status and error widgets on theme tokens** (M, ★★). Owner repo: ANThology. Done when the
  Stream, AI and Images pages use them. Done 2026-12-07: ANThology's `StatusLine` and `StatusNotice` take a
  tone and its colours from the theme (ANThology #14). The three pages draw their errors, warnings and
  states with them; `test/status_widgets_use_test.dart` fails a fixed hue or the raw error role there.
- [x] **TP-W9.5: accessibility guideline tests** (M, ★★). In `registerAppLayoutTests`, both themes (ANThology's
  test support and this repo), plus a screen-reader summary of the detections. Done when the guideline tests run on
  every page.
- [x] **TP-W9.6: one settings model** (M, ★★). Drop the dead `video` block of `assets/settings/webrtc_settings.json`,
  one detection-settings model, saved appearance, the OS language by default (with ANThology). Done when theme and
  language survive a restart. Done 2026-12-06: `lib/settings/saved_settings.dart` keeps brightness, colour, language
  and both cameras' `DetectionSettings` (TP-W9.2) in one `app_settings` store (`lib/src/storage/text_store.dart`: a
  file natively, local storage on the web; the playground's store moved onto it with the same file and key). The
  shell's handlers are wrapped, so ANThology needed no change; `?lang=`, then the saved language, then the OS's
  languages on every target. The `video` block is gone. `test/saved_settings_test.dart` restarts the app and finds
  the theme and language it left.
- [x] **TP-W9.7: developer demos behind a switch** (S, ★★). greet, the SQLite check and "GStreamer Controls". Done
  when a default start shows none of them. Done 2026-12-03: `developerDemos` (`lib/src/developer_demos.dart`, set by
  `--dart-define=OMNI_DEVELOPER_DEMOS=true`) hides the three; `test/developer_demos_test.dart` pins the default, and the
  five GStreamer-control tests in `test/stream_page_native_test.dart` skip unless the switch is on (all 19 pass with it).
- TP-W10.2, GPU host versions in the docs: TP-W3.3.
- [x] **TP-W10.4: "Hailo: experimental" in the matrix, then the adoption design** (S, ★). Done when the matrix and a
  Hailo section state the owner's decisions. Done 2026-12-08: the owner chose "experimental, x64 opt-in". The
  support matrix's *Outside the matrix* names it, and `platforms.md` § *Hailo* states the rules and what adoption
  waits for (TP-W7.2 to TP-W7.4).
- [x] **TP-W10.5: an agentic workload page** (S, ★★). Tools, consent, the loop and the model are in
  `ai-playground.md` § *Agent mode* (2026-12-01). Left: the contract rows in hub `docs/language-ai.md`. Depends on hub
  CON308.
  Done 2026-12-08: the hub's `docs/language-ai.md` names the agent loop's contract rows, each with its test in
  `crates/text/tests/agent.rs` (ANTfrastructure #610).

- [x] **TP-W10.7: badges for the on-request runs; split camera-streaming.md** (S, ★). Done when the README shows a
  badge for each on-request lane's last run and camera-streaming.md's parts are separate pages in
  `generate-docs.sh`'s page list.
  2026-12-08: camera-streaming.md is split into six pages (`observant.md`, `observant-windows.md`,
  `camera-webrtc.md`, `camera-native.md`, `camera-performance.md` and the overview), each in the page list, with
  every link moved. 2026-12-08: the per-lane badges are in. `on-request.yml`'s `badges` job writes each lane's last
  result to `badges/<lane>.json` on the new `gh-pages` branch (empty state committed), and the README's *On request*
  badges read it through shields.io. The job runs on develop only. Proof: the next `[ci <lane>]` run on develop
  writes its file; until then each badge says "no run yet" (owner's decision).
- [b] **TP-W11.1: Snapdragon X: DirectML and QNN** (M, ★). DirectML proven on Adreno, then the QNN device (OxidANT
  TP-W11.1), its staging and a QDQ model; the same QNN row serves Linux arm64. Done with a receipt per EP. Blocked: a Snapdragon X with DirectML and QNN (hardware).
- [ ] **TP-W11.5: DNNL shipped or dropped from the docs; XNNPACK in the Windows chain ORT** (S, ★). DNNL cannot load
  (hub CON191; OxidANT's DNNL row). Done when camera-streaming.md names only what loads.
      2026-12-08, the docs half: `camera-native.md` names only what loads (XNNPACK); DNNL is not offered until CON191
      ships `libdnnl.so.3`, in source and proved by the next image build. Open: XNNPACK in the Windows chain ORT (hub CON319).
- [b] **TP-W11.6: detector variants per accelerator** (M, ★). fp16 and QDQ int8, each with a contract (ModelANT).
  Optional by decision. Blocked: the fp16 and QDQ detector exports from ModelANT; optional by decision.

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
  1. Hub: ORT Web staged per build under `ort/<version>-<build hash>/` with a hashed manifest. Done: the docs job
     stages JSPI, Asyncify and CPU into `/app/ort/` (docs run 46205011951). CPU and JSEP image receipts: hub CON306.
  2. Hub: detector parity per ORT Web build decides which ship. Done: hub `ort-web-parity.yml` (run 46370982188,
     the image's own bundles) gives JSPI, Asyncify and CPU the verdict `ship`. JSEP cannot run DEIM (its WebGPU
     MaxPool lacks `ceil_mode`).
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
  5. Here: the still-image page. Done: web run 46205011898 finds two cats at 0.4 or more on CPU and JSPI with the
     image's bundles, and detector parity passes.
  6. Hub and here: hosting at `/app/` with the model mirror and the live check. Done: docs run 46205011951
     published ORT Web and both models, and its live check matched 183 files and 11 model files. The publish gate
     and inference in the live check: TP-W0.3.
  7. Here: the webcam: `getUserMedia`, the camera list, frames to the worker, the overlay, fps and ms. Frames from
     Chrome's fake camera through the real worker and ORT pass in web run 46205011898 (3 cats at 0.4 or more).
     Open: the hand protocol on a real GPU (TP-W8.1).
  8. Here: the web license inventory in English and German. Done: docs run 46205011951's `/app/` inventory passes
     with its ORT and model entries (`WEB-LICENSES PASS`, 187 files).
  9. Here: remote modes: an explicit ObservANT address, the mixed-content notice, Chrome's local-network prompt.
     Check: a Chrome test with a fixture.
     Done 2026-11-28: the Stream page's address field (`lib/Pages/StreamPage/remote/`) behind the web
     `ObservantApi`, with typed errors, and `check-web-browser.sh --remote` in the web lane
     ([browser-port.md](docs/source/browser-port.md#remote-modes)). Open: settings, questions and the live
     picture from another origin, which ObservANT refuses by design (`own_page`); reads from another origin
     need it in ObservANT's `peers`, which also lists it as a camera.
  10. OxidANT and here: the ESP32 over Web Serial, with a refusal where it is missing (TP-W8.5; the protocol crate
      as wasm is OxidANT TP-W8.5). Check: the refusal in Firefox, a hand test in Chromium.
      Written 2026-12-07: `web/esp32/esp32-serial.mjs` over OxidANT's wasm crate, the Device page on the web rail
      with **Add a board** and the refusal ([browser-port.md](docs/source/browser-port.md#the-esp32-over-web-serial)).
      Open: the hand test with the board on himbeere2.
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
      Web run 46205011898 streams `defg` with the amd64 image's own bundles on the CPU, SwiftShader and forced
      WebGPU (JSPI); docs run 46205011951 uploaded the SmolLM2 web files and its live check matched their bytes.
      Open: SmolLM2 on a real GPU's WebGPU (the reduced WebGPU builds may lack `MatMulInteger`, TP-W8.1), and the
      hand protocol in Firefox and Safari.
  12. Here and hub: the browser matrix, open gaps and the build, test and deploy commands in the docs. Check:
      the docs gates.
  13. Here: the hosted app as a PWA that installs and runs offline everywhere a browser runs (owner,
      2026-11-28; TP-W8.3). Static hosting stays: the host only has to set COOP/COEP, as the hub's isolated-app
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


- [b] **A rerun of only the failed GPU candidate jobs cannot find its producer** (S, ★★). Artifact names carry
  `github.run_attempt`, but `gh run rerun --failed` keeps a green producer's attempt-1 artifacts while the rerun
  clean-host job asks for attempt 2 (`windows-gpu-candidates.yml` run 46659120018: "Artifact not found for name:
  unverified-omni-producer-amd-windows-x64-all-default-attempt-2"). Pass each producer's own attempt to its clean-host
  job, in both GPU workflows. Done when a failed-only rerun of one clean-host job finds its producer. Blocked: needs a failing GPU candidate run to rerun (CI).
- [b] **`--onnx-check` from a real NVIDIA package with the pinned CUDA probe** (S, ★★). OxidANT since 02d1d88 runs one
  kernel first and names the card (third_party/ANTfrastructure/docs/linux-accelerator-images.md, A card without a CUDA
  kernel); the plugin links no inference library since owner D1. On 2026-11-04 an older NVIDIA package with the then
  pinned libraries and Flutter assets swapped in named the RTX 2080 and exited 1 where the unmodified one
  stopped on `cudaErrorNoKernelImageForDevice`; sm_75 has been in `CUDA_ARCHITECTURES` since 2026-11-07, so a package
  built after that should run there instead. Done when a real NVIDIA package from a `linux-gpu-candidates.yml` run
  runs on the RTX 2080 or names it. Blocked: a real NVIDIA package on the RTX 2080 (hardware).

- [b] **The NVIDIA packages have not run on a GPU they support** (S, ★★★). The Linux and Windows packages are built and
  passed on the CPU, and hosted runners have no GPU. TP-W3.2. The owner's RTX 2080 qualifies: sm_75 has been in the
  hub's `CUDA_ARCHITECTURES` since 2026-11-07 (`linux/scripts/01-core/versions.env`); whether the published
  `:latest-nvidia` the candidates pull carries it is unchecked. Done on that card when `compare_detector_parity.py`
  passes against the CPU and the profile shows the provider, recorded as a TP-W3.1 receipt for the tar, DEB, AppImage,
  MSI and MSIX; the hub's `docs/gpu-artifact-receipts.md` has the commands. DirectML on an NVIDIA card is unproven too.
  `release.yml`'s `gpu-promote` holds every release until this and the Linux AMD check are done. Blocked: the owner's RTX 2080 (hardware).

- [b] **The Linux AMD packages have not run with the plugin module, on a card or off it** (S, ★★★). Hub CON231 step 2
  for this app; TP-W3.4, with the Windows DirectML MSI/MSIX on the same card, each as a TP-W3.1 receipt. `:latest-rocm` has no in-tree MIGraphX provider any more, so the packages carry AMD's plugin module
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
  repeated for the clean-host job. Blocked: an AMD card with the plugin module (hardware).

- [b] **CUDA still loads through the in-tree provider** (S, ★★). TP-W3.6. Owner, 2026-11-12: only AMD moves now. The hub's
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

- [x] **Android: PLAYING as a requirement, and a faster Kotlin loop** (S, ★). The emulator check proves since
  2026-11-21 that the plugin loads, initialises GStreamer and recovers from a source's `bus error` (run 44909804182:
  `ahcsrc` missing, `autovideosrc`'s fake source fails, `videotestsrc` plays), and the Dart suite names
  `command_failed`. Since 2026-11-28 the check requires a `play set_state(PLAYING): SUCCESS` in a 45 s window, which
  covers two failing sources at 15 s each (`gstreamer_native.cpp:500-502`), and prints when it first came (run
  46132772625: 10:24:26.298). Left: a dispatch-only workflow that compiles the Kotlin and runs its JVM test without
  the APK; its Gradle command is untested and its time not measured. Done 2026-12-08: `android-kotlin.yml` (dispatch
  only) runs `scripts/linux/ci/kotlin-loop.sh`; the plugin's JVM test passed in the image in 144 s without the APK (PR #91).

- [ ] **On Android a camera that dies still shows "Playing"** (M, ★★). Read from the code, on no device. After the
  start nothing reads the GStreamer bus: `android/src/main/cpp/gstreamer_native.cpp` reads it only inside a failing
  call (686, 706, 750), `logBusMessages` (117-150) has no caller, and "Playing" is Dart's own bool. The lifecycle is
  watched only to retry a start the camera permission stopped (`didChangeAppLifecycleState`, 091d3bf), so nothing
  stops the pipeline in the background. Closing the activity during a slow start can
  freeze it for up to 15 s: `onDetachedFromEngine` disposes on the platform thread and waits for `g_mutex`, which a
  waiting `setPipeline` holds. The first step is done (2026-11-16): `play()` answers false when its wait runs out,
  which reaches Dart as the existing play error instead of "Playing", and the texts say 15 s. Next: a
  `state` method that returns the pipeline state and drains the bus errors, asked every 2 s while the page says
  Playing; a stop on `AppLifecycleState.paused` and the last pipeline again on `resumed`; no `g_mutex` across a
  wait. Stays fixed by Dart tests on a faked `state` and by the emulator check of the first row.

- [ ] **The plugin pipeline's state machine is widget code** (L, ★★). `stream_page.dart` keeps the pipeline state and
  the fallback chain in the page's `State` with `setState` (91-99, 217-324). There is no busy guard: two source
  presses overlap, the first one's `play()` then fails with `command_failed`, and its fallback can override the second
  choice (217-284). Each test of it boots the whole app and waits 1 s of real time
  (`test/support/stream_page_app.dart:25-29`). First step: only this pipeline moves into a pure-Dart `PluginPipelineController`, a `ChangeNotifier`
  over an `invoke` function with the phases idle, starting, playing, paused and failed, a busy guard and a typed
  problem. The web controller (`stream_controller.dart`) and `RustWebcamView` stay as they are; one status widget
  and its l10n keys for all three can follow. Stays fixed by controller tests with `fake_async` (overlapping
  requests, a stop during a start) and a source test that fails on `invokeMethod(` under `lib/Pages`, beside
  `test/plugin_channel_test.dart`'s `MethodChannel(` check (the typed `NativeInferenceChannel`, ca862f3).

## Open — oxidation roadmap

The owner's decisions of 2026-11-21 on the oxidation review (D1 to D17, all as recommended): this app keeps
flutter_rust_bridge, drops its AccelerANTgine submodule, and takes new Rust API in one bundled regeneration.

- [b] **Move the OxidANT pin to develop** (S–M, ★★★). The pin is d86529c6 (2026-12-02, llguidance and the agent loop
  in `kataglyphis_text_web`); OxidANT develop is two commits further (df2815e1). On d86529c6 Linux x64 passed (run
  46804850885), and run 46804851025 passed web, Android, Linux arm64 and the Windows arm64 app; Windows x64 Debug and
  the Windows x64 ObservANT package failed on a runner without a Docker daemon, and the Windows arm64 device job
  (*Cross build (arm64 natives) / run on windows-11-arm*) was skipped again. Left: the next move to OxidANT develop,
  a `[ci all]` run on it, and a Windows arm64 device run that is not skipped. The pin is on OxidANT develop since 2026-12-08 (211a6584c). Blocked: a [ci all] run on it and a Windows arm64 device run.

## Open — native C++ gates from the BeschleunigerBallett comparison

The owner's decisions of 2026-11-21 (D3, D8, D12 and the rest, as recommended); the shared pieces are hub CON290 to
CON294.

- [b] **The sanitizer jobs check what their names say** (S, ★★). The x64 Debug job built an ASan+UBSan plugin gtest
  that no step ran (job 132992805094, log 9886-9907). Since 2026-11-28 `Build-Windows.ps1` stages it and its pdb
  out of the `x64_x64-ClangCL-Windows-Debug` tree the hub's sync skips (`Invoke-PluginGTest.ps1 -StageTo`), and
  the Debug job runs it against the `…-Debug-app` runtime with `UBSAN_OPTIONS=halt_on_error=1` (13 of 13 in
  on-request run 46132511591). Left: an ASan+UBSan plugin gtest in the Linux Debug tree. Since a6ee053 the x64 Debug plugin and gtest take ASan and UBSan from the
  hub's `Sanitizers.cmake` through `kci_plugin_quality`; AccelerANTgine's PUBLIC options carried them until then.
  Done since 2026-11-28: the arm64 Debug job's name, the Windows texture's `size_t` size math, the seeded ABI case,
  and OxidANT's length check before `knt_push_frame` (OxidANT 7a97c60, here with the next OxidANT pin). Owner 2026-12-08: later, because the sanitizer adds CI time.
- [b] **Smaller native steps** (S each, ★). `/guard:cf` on the Windows runner (the plugin has it from the hub's `Hardening.cmake` since a6ee053;
  hub CON290 is done), CET only after a launch
  smoke on CET-capable hardware (D8); `--privileged` dropped from `web.yml:56` and
  `linux-gpu-candidates.yml:119` if the lanes stay green; the Windows compiler cache fixed (0.94 % hits, save skipped,
  job 133499378065) before the hub hands its key to the other repos; D3's size change, read from the release
  artifacts before and after 9236da02, and a panic provoked in a profile build. D3 itself is in since 2026-11-21
  (`liboxidant.so` unwinds on Linux x64 and arm64, runs 44911736528 and 44911736662), and D12 too (CodeQL default
  setup for c-cpp and actions, the 96 alerts of three deleted workflows dismissed), and googletest's `URL_HASH` since
  2026-11-28. `--privileged` comes off the web lane and the GPU candidates (PR #97, its runs pending); the flatpak steps keep it. CET needs CET hardware; the compiler cache needs a Windows CI run.

## Open — waiting on the owner

- [b] **The docs build stays red until `:latest` is published again** (S, ★★★). Since 2026-12-07 the
  hub's `stage-ort-web.py` takes only a schema 3 ONNX Runtime Web receipt. `:latest`
  (`sha256:abb3030d…`, built 2026-11-26) still carries schema 2, so the docs build stops at
  `ORT-WEB-STAGE FAIL: … not a schema 3 receipt` (nightly run 50947467090). No change here can fix it.
  Blocked on whoever publishes the hub's `:latest` manifest. Done when `:latest` carries a schema 3
  receipt and the docs run on `develop` is green.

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
- [ ] `scripts/linux/tests/test-detect-check.sh:23` 92 shared shingles with scripts/linux/tests/test-text-check.sh:22 (duplicated_blocks)
- [ ] `scripts/linux/tests/test-check-packaged-onnx-runtime.sh:1` 48 shared shingles with scripts/linux/tests/test-check-packaged-onnx-runtime.sh:58 (duplicated_blocks)
- [ ] `scripts/windows/tests/OrtRunner.Tests.ps1:146` 43 shared shingles with scripts/windows/tests/OrtRunner.Tests.ps1:226 (duplicated_blocks)
- [ ] `scripts/windows/tests/Installer.PEReuse.Tests.ps1:44` 31 shared shingles with scripts/windows/tests/OrtRunner.Tests.ps1:291 (duplicated_blocks)
