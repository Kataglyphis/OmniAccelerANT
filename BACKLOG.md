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
  (`docs/source/observant-alerts.md`, *Home Assistant*) sends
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
    (observant-windows.md). `web.yml` has run it since (2.2.1's release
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
- [ ] **ObservANT on the K3's AI cores** (L, ★★). SpacemiT's plugin needs 43 ms there against 236 ms on the X100 cores,
  with the same accuracy (`docs/source/camera-performance.md` § *SpacemiT's plugin*). The hub's own
  ONNX Runtime 1.31.1 gives the same time and the same boxes. The hub's riscv64 image builds it (CON370), the
  package takes it from there, and `device = "spacemit"` in `observant.toml` or the Settings page chooses it. Left: the published
  image, a package built from it, and a run on the K3. `libspine_tcm.so` comes from the board, by `sudo apt install spacemit-tcm`: its
  package names no licence, so nobody may ship it. The day of full
  load that it needs before it becomes the default passed on 2026-12-26 (`docs/source/k3-benchmarks.md`). Done when the service on the K3 reports a
  `model_ms` near 43 with the same visits.
- [ ] **Harder questions for the agent** (S, ★★). Qwen3 4B answers all 26 now. Since 2026-12-27 the right one of
  two days stands first once and second once in `agent_bench.py`. Left: the three models once more on the K3, with a
  riscv64 package of the next release.
- [ ] **ObservANT's llama.cpp comes from upstream and the image** (S, ★). When llama.cpp takes #32194 and #35658, drop
  `k3_llama_fixes.py` and move the pin in `k3-llama.sh`. Once the hub's riscv64 image is published with llama.cpp (hub
  CON372), take the programs from there.
- [b] **A viewer costs half a K3 core** (S, ★★). ObservANT encodes the video in software, once per viewer. The hub's
  GStreamer patches of 2026-12-25 let `webrtcsink` use the K3's video unit: with one viewer 39 % of a core instead of
  97 % (720p, 30 pictures per second). Left: a riscv64 package from the next image, and the group `video` for the
  service's user. Done when `viewer.sh` shows the lower cost. Blocked on the next riscv64 image (hub CON375).
- [b] **The K3's watts come from an uncalibrated plug** (S, ★). It shows 295 V, so only comparisons hold. Blocked on the
  owner: a second meter to calibrate it. Then the CSV files, the page and the slides need the factor.
- [b] **Fair numbers for every board** (S, ★★). `BENCH_THREADS` in `scripts/linux/observant/bench/model.sh` times a board
  at every thread count. The K3 and the Pi 5 are done. Done when `docs/source/camera-performance.md` § *Comparing boards
  fairly* has a Pi 4 row too. Two switches of ONNX Runtime are off in the hub's build and worth a run of their own:
  `onnxruntime_USE_ARM_NEON_NCHWC` on a Pi 5, and `onnxruntime_USE_RVV_ZVFH` with the half-precision model on the K3's
  X100 cores (hub CON374). Blocked on the owner: access to a Pi 4.
- [b] **A board's speed is watched only by hand** (S, ★★). `scripts/linux/observant/bench/model.sh` and
  `viewer.sh` measure a board when someone runs them, against the baseline of 2026-10-14
  (camera-performance.md); the one `--perf-host` baseline is a desktop's
  (`perf/baseline-amd-ryzen-9-5950x-16-core-processor.json`). The boards report `stats.model_ms`,
  `capture_fps` and `cpu_percent` in `/healthz`, and nothing keeps them over time. First step: the 21:00
  summary (observant-alerts.md, *More that works*) carries the day's median `model_ms` beside the
  visits. That shows a slow release after the boards took it; it is no gate. No budget is set, as none
  was measured. Blocked on the owner: the summary runs in the owner's Home Assistant. The size is this
  step's; the audit's wider finding is L and lives in the other repos. Audit 2026-11-12.

## Language AI

- [b] **LAI-F4: microphone input in the app** (M, ★★). Linux has it, since 2026-12-30 as a microphone in the text field of
  Chat, Agent and Files ([ai-playground.md](docs/source/ai-playground.md#the-microphone)). Left, in the owner's order: Windows,
  the browser, Android, each once it is verified. Blocked on a verified Windows build of OxidANT's `kataglyphis_speech`.
- [ ] **LAI-F4a: what the first trial of the microphone left** (S, ★). On Linux x64 a made-up sound server gave the app spoken
  sentences (2026-12-30). Done when each of these is settled:
  - Nobody has spoken into a real microphone yet.
  - No lane runs the speech model. OxidANT's two tests with it skip where it is not there.
  - The model comes from Hugging Face at a fixed revision. The language models come from ModelANT's releases. The owner decides
    whether this one moves there.

- [b] **The Assistant's web stream has not run against a real endpoint** (S, ★★). Since 2026-11-16 the request asks
  for a stream with the usage last (owner decision, replacing LAI-F2's whole answer). `test-web-endpoint-stream.js` runs
  the built app's worker in Chrome, cross-origin, against a fake OpenAI server with CORS (owner, 2026-12-08: the fake
  server now): thirty words arrive over 3.5 s, and a stop after five ends the answer as cancelled and closes the
  request. Waiting for the owner: one run in a real browser against a real endpoint with CORS. Done when its answer
  appears word by word and Stop ends it.

## Open — navigation (owner, 2026-12-28)

- [ ] **FILES-2: what the first trial of *Files* left** (M, ★★). On Linux x64 with eleven made-up files, Qwen3-0.6B got nine of ten questions
  right (2026-12-30). Done when each of these is settled:
  - Windows ran none of it yet: neither the integration test nor the app by hand. After that the matrix says `yes` there.
  - The search by meaning with a model of Ollama ran only against a scripted server.
  - An index that cannot be opened has no way to start anew. OxidANT's bridge needs a call for it.
  - Folders can be left out only before the first reading. Later it takes removing the folder and adding it again.
  - An eleventh question asked for the end of a lease that names none. The model took the file's own date for it and named the file
    as its source. OxidANT's prompt hands that date over as *Stand*.
  - A question right after an unrelated one also searches for the words of the last one. That cost one of ten answers.
  - The question's field says *Message*; ANThology's `ChatInput` takes no text of its own.
  - A file whose name is not UTF-8 is in no count, and nobody is told. OxidANT counts it as `bad_names`; `KnowledgeJob` has no
    field for it.
  - A folder that is back is read on after up to a minute, OxidANT's pause for a share. The page does not say so.
  - Under an answer a file that could not be read is named without the cause, such as too slow, not allowed or damaged.
    `KnowledgeFile` says only `error`; *Your folders* knows the cause.
- [ ] **FILES-3: what the marked line and the doubt left** (S, ★★). Done when each of these is settled:
  - The bridge files come from OxidANT's `answer-line` (3deca30e), the gitlink does not name it yet. Both have to move together.
  - The page ran only over a fake client. The core's program gave the values that `integration_test/knowledge_test.dart` now asks
    for; the test itself has not run since.
  - `answer-line` of OxidANT has newer rules than 3deca30e and says *vos fichiers* now. Its bridge is the same.
  - The words of a model stand there until its last word and are then taken back. Nobody has watched a person read that.
- [ ] **FILES-4: what the model for the same meaning left** (M, ★★). Done when each of these is settled:
  - The gitlink of OxidANT has no `meaning.lock`, no `model_dir` and no `knowledge_meaning_catalog` yet. The bridge files were
    written by hand. Generate them in the image in the commit that moves the gitlink.
  - `meaningArchiveBytes` holds the archive that was built on 2026-12-31. If the published one has another hash, change the hash
    and the size; the test in `test/native_model_store_test.dart` is skipped until the lock is there.
  - The page ran only over a fake core. Download, preparing, a cut download and **Delete the model** need a run on Linux x64,
    Windows x64 and Windows arm64.
  - The time that the page names comes from one fast computer. Measure a slow one and the Windows arm64 one, and correct
    `preparingSeconds`.
  - The core does not look at a cancel while it unpacks (10 seconds on a fast computer), and forgets one that comes before its
    download began. The app works around both. OxidANT should heed a cancel in both places and clear away its own half unpacked
    folders; then `clearLeftovers` and the second `textModelCancel` in `native_model_store.dart` can go.
  - Who has Ollama do it and turns the switch off cannot go back to it in a build with a model of its own. Decide whether that is
    wanted.
  - Google's page asks everybody to follow its Gemma Prohibited Use Policy, beside the Apache licence. The page and the list of
    licences say so. A person has to decide whether that is enough.
  - The language models and the speech model that the app downloads have no row in the list of licences.
  - A model that a new version of the app replaces stays on the disk; this is true for the language models too.
- [ ] **The model settings overflow on a narrow screen with large text** (S, ★). At 360 pixels and text twice as large the row of
  `ExecutionProviderPicker` in `lib/src/inference/execution_providers.dart` is 107 pixels too wide in German, once *Model and
  settings* is open. Done when `test/files_layout_test.dart` or the page's own test opens the form at that size without an overflow.
- [ ] **The room named for a folder of PDFs is a guess** (S, ★). `roomNeeded` in `lib/src/knowledge/knowledge_figures.dart` counts
  15 % of a PDF's size. Made-up PDFs that are nearly all text took seven to eleven times that (Windows arm64, 2026-12-31:
  425 MB instead of 60, 62 instead of 5.6). Nobody has measured real papers, which hold fonts and pictures too. Done when the
  estimate and the size of `index.sqlite` are compared for a folder of real papers, the shares follow from that, and a case
  with the measured sizes in `test/knowledge_client_test.dart` sets how far the estimate may be off.
- [ ] **On Windows a screen reader keeps the old page after a way back to *Camera*** (S, ★★). The program prints `Failed to
  update ui::AXTree` for every later change, until a restart. Very likely Flutter's fault: a `Slider` always has an open
  `OverlayPortal`, and when its page comes back in an `IndexedStack`, Flutter 3.50.2 sends that node without a parent
  (flutter issues 190357 and 193410, cured by PR 193372, which 3.50.3 and 3.50.4 have). The Camera page has such a slider in
  `detection_controls.dart`. No code of the app changes; the Windows image needs the Flutter of the hub's `versions.env`. Done
  when these two hold:
  - A widget test over the mounted app goes Camera, Assistant, Camera with semantics on. Its binding overrides
    `createSemanticsUpdateBuilder` and checks that a parent lists every node that is sent.
  - The same way on Windows with a UI Automation client connected leaves no such line in the program's output.
- [ ] **Two cards above the conversation still push the text field down** (S, ★). In French the field of a window of 1264 x 681
  pixels is cut while the app reads and a folder is away. In larger text that also happens in German and English. Done when
  the list in `test/assistant_in_view_test.dart` is empty.
- [ ] **Nothing shows that the Assistant's page goes on below the card** (S, ★★). *New conversation* and *Model and settings*
  stand there, and the card reaches down to the footer. Done when both are in view in the window that the app opens with.
- [b] **FILES-1: your own files in the browser** (L, ★★). The same page asks a server at home, through a second `KnowledgeClient`. A
  phone gets it that way too. Left as well: whether ObservANT's own page ever shows it. Blocked on that server.
- [ ] **The blog posts' files still travel in the app** (S, ★). No page of the app reads them, but every package carries
  about 2.5 MB: ANThology's `pubspec.yaml` declares `assets/documents/blog/`, `assets/images/aiBlog/` and the posts' three
  title pictures in `assets/images/` for each app that depends on it, and the website reads them there. Done when the
  app's asset list holds no post file and the website still shows its posts.
- [ ] **The next release proves that `/app/` follows it** (S, ★★). `/app/` stayed at 2.3.0 through 2.4.0 and 2.5.0, and nobody noticed.
  Since 2026-12-29 the candidate builds the site and `release.yml`'s `publish-site` puts it online. Done when a release shows
  its own version at `/app/` that way.

## Open — target parity (owner plan 2026-11-30)

Goal: the same feature IDs (camera C1-C10, agentic LLM A1-A10, frontend F1-F8) on every target, each proven by a
test or an approved n/a. Milestones: M0 green and honest, M1 CPU parity and a release, M2 EP choice and GPU receipts
(the gate for v2.3), M3 agentic v1, M4 agentic on the web, M5 the rest of CV and frontend, M6 Hailo and the extra
accelerators. The owner's decisions of 2026-11-30, which override older wording in the rows below:

- Scope: the desktop and web targets, android-arm64, the ObservANT boards and the ESP32 firmware in CI; no riscv64
  desktop app.
- web-client-server is the board's own page first; the hosted `/app/` controls paired boards after M4.
- Parity: the same feature IDs on every target, the model may differ per target; events (visits, clips, zones,
  questions) stay ObservANT-only.
- Releases: none until every GPU package has a hardware receipt (`release.yml`'s `gpu-receipts`).
- Agent consent: read tools run freely; every action asks first (an approve/deny card).
- The agent loop is Rust in OxidANT, shared by the app, ObservANT `/ask` and the browser (wasm).
- Baseline LLM: Qwen3-0.6B (Apache-2.0) for cpu, cuda, dml and web.
- MCP: neither server nor client for now.
- GPU proof: a scripted hand run per machine that records a receipt; no self-hosted runners.
- linux-arm64-nvidia: dropped, no lane and no release; the hub image stays.
- Hailo, parked by the owner on 2026-12-24: the Pi 5 AI HAT+ 2 (Hailo-10H) is the proof device; x64 Hailo ships opt-in as "Hailo (experimental,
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

- TP-W1.7's image half (espup and ESP-IDF in the image): hub CON309. Once `:latest` carries `/opt/esp32`, `firmware.yml`
  gets its push trigger back after one green hand run.
- TP-W2.1: GenAI's relative run path is hub CON307.
- TP-W0.3's live check that runs inference on the published `/app/`: hub CON311.
- TP-W2.3 and TP-W6.6, the Qwen3-0.6B exports for cpu, cuda, dml and web with a tool-call contract case: ModelANT,
  hub `docs/language-ai.md` LAI-M4. `qwen3_0_6b-v1` (cpu) and `qwen3_0_6b_dml-v2` are released; the web runs the cpu
  export. A6 is proven on Linux x64 (`text_generate_test.dart`, Qwen3 from the catalog calls `get_weather` for
  Paris) and on the web lane (`OMNI_WEB_TEXT_LLM=qwen3`), 2026-12-07. Left: CUDA, which no CPU runner can check
  (ModelANT CHANGELOG), and the other targets' lanes.
- TP-W2.4, local text on Android: OxidANT TP-W2.4 (#78); GenAI for Android in the image: hub LAI-H6 (#588). The APK
  copies the image's `libonnxruntime{,-genai}.so` beside the Rust core. `agentTabOffered` opens the Agent tab once
  `textLocalAvailable()` is true. Left: an emulator run on the first image that carries it.
- TP-W3.7, a `tensorrt` device: OxidANT TP-W3.7.
- TP-W5.4's core half, libcamerasrc capture moved into `crates/media`: OxidANT TP-W5.4.
- TP-W6.1, tool calls in the family text contract: hub CON308. This repo's half is done (2026-12-08):
  `test-endpoint-tool-calls.sh` replays the contract's 20 endpoint cases through `endpoint-generate.mjs`. The
  `template` cases are the local backend's, OxidANT's replay (its TP-W6.2).
- TP-W6.8, an agentic `/ask`: OxidANT; its tool calls and agent loop (TP-W6.2, TP-W6.3) are in the pin. The
  packaged service answers it through an endpoint (`test-observant-package.sh`, 2026-12-07).
- TP-W7.1, the detector as a HEF for Hailo-10H: hub CON315 (ModelANT). TP-W7.2, the Hailo backend: OxidANT
  TP-W7.2. TP-W7.3's hub half (the libhailort packaging contract, `hailo_pci`): hub CON313. TP-W7.5, Hailo-10H
  GenAI: hub LAI-H6's spikes.
- TP-W8.5, the ESP32 protocol crate as wasm for Web Serial: OxidANT TP-W8.5; the page is the browser port's step 10.
- TP-W8.9, receipts for the CPU and JSEP web builds: hub CON306.
- TP-W11.1's QNN device: OxidANT TP-W11.1. TP-W11.3, MIGraphX on Windows: OxidANT TP-W11.3 and hub CON314.

- [ ] **TP-W1.5: a downloaded model on the cards** (S, ★★). The hand run downloads Qwen3 from the catalog and runs it on the GPU
  since 2026-12-27. Left: the receipts of the next release.
- [ ] **TP-W1.11: a language model on MIGraphX** (M, ★★). MIGraphX compiles Qwen3 anew for each token, about 18 s each, so the
  agent of the Linux AMD package runs on the CPU. Left: an export whose shapes stay fixed, or a route through another engine.
  Done when the hand run's agent passes on MIGraphX.
- [ ] **TP-W2.2: model management on the board's page** (M, ★). The app downloads the lock's models with progress and a checksum
  on Linux, Windows and the web. The page that ObservANT serves hides the Assistant, so it has nothing to manage. The owner
  wants it there too (2026-12-27). Done when that page lists, downloads and deletes the board's models, and a test on
  ObservANT's endpoints holds it.
- [ ] **TP-W4.3: `auto` is the Windows default** (S, ★★★). The CPU package takes DirectML when it loads, else the CPU. The
  DirectML receipt of 2.3.0 comes from an RX 9070 XT. On a Snapdragon X `auto` measures all three and takes the NPU
  (2026-12-27). Left: the CPU package's own run on an NVIDIA card and an AMD card.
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
- [ ] **TP-W5.9: ObservANT on the graphics card under Linux** (M-L, ★★). Windows runs it: on 2026-12-24 the package took 9 to
  10.5 ms a picture with DirectML on an RTX 2080, against about 104 ms on the CPU, and found the same two cats. The Camera
  page and the `device` setting choose the card. Left: a GPU package for Linux, and a receipt.
- [b] **TP-W6.4: the agent's tool registry over app state** (L, ★★★). Linux and Windows have it (2026-12-01):
  OxidANT's Rust read tools and the app's acts behind Approve (`agent_acts.dart`, `agent_test.dart`); the web has
  the browser loop with `set_observant_settings` behind Approve (2026-12-02, `test/agent_mode_test.dart`, the web
  lane's `test-web-text-generation.sh`). The packaged ObservANT reads `day_summary` and waits for Approve on
  `set_observant_settings` (2026-12-07, `test-observant-package.sh`). Left: Android's acts, whose Agent tab is
  hidden until TP-W2.4. `start_camera` is refused
  unless the Live page is open (`test/agent_mode_test.dart`, `test/agent_live_test.dart`). Done when those run in
  a test and none acts without an approval. Blocked: Android's acts, whose Agent tab stays hidden until TP-W2.4 is proven on a device.
- [ ] **TP-W6.9: the agent on the cards** (S, ★★). The hand run checks the agent and Qwen3's tool call since 2026-12-27. All
  four packages pass a rehearsal, on an RTX 2080 and an RX 9070 XT. Left: the receipts of the next release; Linux AMD waits for TP-W1.11.
- [ ] **TP-W6.13: the agent on Qwen3-0.6B looks before it answers** (M, ★★★). On 2026-12-29 it called no tool in 17 of 17 questions
  about the camera and the detections, in English, German and French, and made its answers up: "The camera is currently running"
  with no camera. Two system prompts that demand a tool did not change that; one of 18 questions then reached a tool. Since
  2026-12-30 the page says below such an answer that nothing was looked up. Left: OxidANT's loop forces a tool call in the
  first step (llguidance can). Done when both sample questions reach their tool in all three languages, in a test with the real model.
- [ ] **TP-W6.14: a small model that answers well in German** (M, ★★). Qwen3-0.6B is the recommended one, and its line says that it
  is often wrong: "Der Himmel ist blau, weil die Sonne in der Sonne blinkt" (2026-12-30). "Wie koche ich Reis?" ran into the
  limit of 256 tokens. Left: compare the next larger models that run on the CPU, and the limit. Done when twelve everyday
  questions in German get a right and whole answer.
- [b] **TP-W8.1: WebGPU on a real GPU, by hand** (M, ★★). NVIDIA is done: on 2026-12-24 Chrome on Windows with an RTX 2080
  ran the hosted app. The detector took 37 to 43 ms on WebGPU against 83 ms on the CPU and drew the same boxes. Qwen3 0.6B
  wrote 128 tokens in 5.7 s against 118 in 87 s. SmolLM2 was slower on WebGPU: 4.5 s against 0.2 s for 8 tokens.
  Left: AMD, and why SmolLM2 is slower. Blocked on the owner's RX 9070 XT.
- [b] **TP-W8.2: the hosted app on a phone, by hand** (S, ★★). Since 2026-12-24 the web lane opens every page in Chrome and
  Firefox and runs the detector and the text model in both. The back-off and remote ObservANT checks stay in Chrome, whose
  DevTools they steer. WebKit is out by the owner's decision (hub CON312). Blocked on the owner: the check on a phone
  (browser port step 12).
- TP-W8.3, the hosted app as a PWA with a hint page: the browser port's step 13.
- [b] **TP-W8.6: acting on a remote ObservANT from `/app/`** (L, ★). Pairing or auth, HTTPS on the board, TURN
  (browser port step 9's open part); OxidANT owns it. Blocked: after M4 (owner).

- [ ] **TP-W11.1: Snapdragon X: DirectML and QNN** (S, ★). Windows arm64 carries both since 2026-12-27
  ([camera-native.md](docs/source/camera-native.md#the-npu-of-a-snapdragon)). Left: the Linux arm64 packages carry no plugin,
  because nobody could test it on a Snapdragon with Linux.
- [b] **TP-W11.5: XNNPACK in the Windows chain ORT** (S, ★). Hub CON319 builds it in source. The docs half is done:
  `camera-native.md` names what loads and how slow it is. Blocked on the next `:winamd64`.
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
     published ORT Web and both models, and its live check matched 183 files and 11 model files. Inference in
     the live check: hub CON311.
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
  13. Here: the hosted app as a PWA that installs and runs offline (owner, 2026-11-28; TP-W8.3). Done 2026-12-25 in
      Chrome and Firefox, with the hint for old and in-app browsers
      ([browser-port.md](docs/source/browser-port.md#offline)). WebKit is out by the owner's decision (hub CON312).
      Open: a check on a phone, with TP-W8.2.
  14. Hub and here, optional: the inference core as an npm package for other web apps: the worker, the hub's
      loader, `vision_core_web` and the model manifest with its license texts, without Flutter. Check: a
      plain Vite page installs it and detects two cats in Chrome.
  Done when the hosted app has tested browser equivalents for the inventoried functions and runs its local AI
  on the visitor's device with the family's own web builds; browser support, remaining gaps and reproducible
  build, test and deployment commands are documented; recurring functionality lives in versioned scripts in
  its owning repository.

## Open — packaging

- [ ] **The APK's lowest Android follows its libraries** (S, ★★). `minSdk` is 34 by hand since 2026-12-30, as the image builds
  ONNX Runtime for that level. An image with a newer level would again ship an app that installs where its library cannot
  load. Done when `check-apk-abi.sh` reads the level in each library's `.note.android.ident` and fails above `minSdk`.
- [ ] **ONNX Runtime's notices in the APK's licence list are those of 1.32.0** (S, ★). They have ggml's licence and lack Intel
  MKL's, which 1.31.1 has. The APK has no MKL, and the desktop packages also carry the right text of their wheel. Done when
  the text in the list is that of the version that ships.
- [ ] **New patches of an unchanged GStreamer pass the licence check** (S, ★★). The list names GStreamer's patches at the hub
  commit of the images. No file in an image states that commit, so a rebuild with the same version and other patches stays
  green. Done when the image states its hub commit and `--check-image` compares it.
- [b] **A rerun of only the failed GPU candidate jobs cannot find its producer** (S, ★★). Artifact names carry
  `github.run_attempt`, but `gh run rerun --failed` keeps a green producer's attempt-1 artifacts while the rerun
  clean-host job asks for attempt 2 (`windows-gpu-candidates.yml` run 46659120018: "Artifact not found for name:
  unverified-omni-producer-amd-windows-x64-all-default-attempt-2"). Pass each producer's own attempt to its clean-host
  job, in both GPU workflows. Done when a failed-only rerun of one clean-host job finds its producer. Blocked: needs a failing GPU candidate run to rerun (CI).



## Open — oxidation roadmap

The owner's decisions of 2026-11-21 on the oxidation review (D1 to D17, all as recommended): this app keeps
flutter_rust_bridge, drops its AccelerANTgine submodule, and takes new Rust API in one bundled regeneration.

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
- [b] **Smaller native steps** (S each, ★). CET on the Windows runner only after a launch
  smoke on CET-capable hardware (D8), then without the `REMOVE_ITEM` in `windows/runner/CMakeLists.txt`; `--privileged` dropped from `web.yml:56` and
  `linux-gpu-candidates.yml:119` if the lanes stay green; D3's size change, read from the release
  artifacts before and after 9236da02, and a panic provoked in a profile build. D3 itself is in since 2026-11-21
  (`liboxidant.so` unwinds on Linux x64 and arm64, runs 44911736528 and 44911736662), and D12 too (CodeQL default
  setup for c-cpp and actions, the 96 alerts of three deleted workflows dismissed), and googletest's `URL_HASH` since
  2026-11-28. The Windows compiler cache works since run 52845787664: 810 of 824 requests hit (99 %), saved at the end.
  `--privileged` comes off the web lane and the GPU candidates (PR #97, its runs pending); the flatpak steps keep it. CET needs CET hardware.

## Open — waiting on the owner

- [b] **False arrivals on the test Pi: nearly gone, one mark left.** On 2026-10-12 and 13 a drying rack at
  the bottom edge of the test Pi's frame made dozens of "visits" a day at 0.26 to 0.65, each
  with a clip encode, and one reached the phone. Since 2026-10-14 two fixes are in place:
  a detection starts a visit only where something moved in the last 10 s, and the Settings
  page's "Not a cat" makes ObservANT ignore a boxed spot for good
  (`docs/source/observant.md`, *Detection, visits and /healthz* and the Settings page).
  - 2026-10-14 by 09:30: one rack visit (09:09, score 0.36, 172 s, as morning light or a
    hand on the laundry moved near it), against 33 by noon on 2026-10-12. Motion alone
    narrows it; the spot needs "Not a cat" once, which the owner presses on the Settings page
    while its box shows.

  Blocked on the owner marking the rack. Done when a day counts no visit the rack made,
  while a real cat still arrives.

## Release and installers

2.4.0 is out since 2026-12-26, with real receipts from an RTX 2080 and an RX 9070 XT on Windows and Linux.

- [b] **The Windows installers are signed** (M, ★★★). The project's own certificate signs the MSI and the MSIX since
  2026-12-25, but Windows still warns about an unknown publisher, and the MSIX needs that certificate imported first. A
  certificate Windows knows would end both, for example from SignPath Foundation, free for open-source projects. Blocked on
  the owner's application, which they postponed without a date.
- [b] **winget installs both programs** (S, ★★★). Requests [517874](https://github.com/microsoft/winget-pkgs/pull/517874) and
  [517875](https://github.com/microsoft/winget-pkgs/pull/517875) are open since 2026-12-26 and wait for a moderator at Microsoft.
  Once they are in, the owner adds the token and the switch, and each release sends the next two itself
  (`docs/source/windows-builds.md` § *winget*).

## Next, after 2.3.0

The owner picked these on 2026-12-24.

- [ ] **An apt repository** (S, ★★★). The release page is the repository, and `release.yml` signs the lists. ObservANT keeps
  its nightly updater, because apt does not put a bad release back. On 2026-12-26 a clean Ubuntu 26.04 went from 2.3.0 to
  2.4.0 through it and installed ObservANT. Left: the same on a Pi.
- [b] **Flathub** (M, ★★). Both flatpaks in the software centre of most Linux desktops. The AppStream data it asks for is
  there. The owner does this by hand: Flathub takes no manifest and no request that an AI wrote
  ([its rules](https://docs.flathub.org/docs/for-app-authors/requirements)). Done when both are listed and install.

## Ideas, for the owner to pick

- **An NPU as a device** (L, ★★): the list already has a place for one. Snapdragon X through QNN is TP-W11.1; Intel and
  AMD Ryzen AI need a provider in the hub's ONNX Runtime first.
- **A language model on the NPU without GenieX** (L, ★★): today it needs that server beside the app
  ([ai-playground.md](docs/source/ai-playground.md#a-language-model-on-a-snapdragons-npu)). It takes an export for ONNX Runtime GenAI
  on QNN.
- **Two cameras in one ObservANT** (L, ★★): the feeding trough and the living room on one computer, sharing one model.

## Later, parked by the owner on 2026-12-24

- [b] **TP-W7.3: Hailo packaging and host contract** (M, ★). libhailort with its licence rows, the `hailo_pci` DKMS
  and the video group, the flatpak device argument, the Windows driver; the shared contract is hub CON313. Blocked
  on OxidANT TP-W7.2. Done when a package with a Hailo device found offers "Hailo (experimental, unverified)".
- [b] **TP-W7.4: ObservANT on Hailo on the Pi 5 AI HAT+ 2** (M, ★). The proof device for Hailo. Blocked on OxidANT
  TP-W7.2 and the HEF (hub CON315). Done when a board's `/healthz` names Hailo and a receipt matches the CPU's cats.

## Agentic loop

Adopted 2026-09-13: `scripts/agentic-loop/` (config, runner wrappers, prompt overlays).
Engine, models and build driver: AGENTS.md § 2. Rules and run commands: AGENTS.md § 5.

## Quality queue

The top 5 of `logs/code-quality/queue.md` (`bash scripts/linux/quality-report.sh`), leaving out `doc-dupes-hub.allow`, which the owner keeps in every AGENTS.md; re-sync when it moves.

Owner decision 2026-11-20: only real code duplicates are merged; a pair that shares a parameter block, a test's setup
or fixture stubs stays, and a deliberate one gets a `code-dupes.allow` row with its reason. The rows below are of that kind.

- [ ] `scripts/linux/tests/test-detect-check.sh:23` 92 shared shingles with scripts/linux/tests/test-text-check.sh:22 (duplicated_blocks)
- [ ] `scripts/windows/tests/OrtRunner.Tests.ps1:146` 43 shared shingles with scripts/windows/tests/OrtRunner.Tests.ps1:226 (duplicated_blocks)
- [ ] `scripts/windows/tests/Installer.PEReuse.Tests.ps1:44` 31 shared shingles with scripts/windows/tests/OrtRunner.Tests.ps1:291 (duplicated_blocks)
