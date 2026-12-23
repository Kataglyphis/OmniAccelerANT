# Measuring performance

**The code's benchmarks live in each project's own tooling, and CI tracks them** (2026-10-14,
owner): a change that costs time shows in the run's summary. The yardstick is the **median** of
the default branch's last 20 runs on that arch, not the run before, so a slowdown that creeps in
a few per cent per commit still shows (2026-10-15). Above +25 % a run warns; a gated value at
more than double the median fails it, once 3 earlier runs exist. A shared runner is noisy, so
only stable values are gated, and a run the report failed never joins the history.

- **Rust:** OxidANT's Criterion benches under `cargo bench`, run by its Linux lanes: what a frame
  pays before the model, and a whole detection on the real model (OxidANT's AGENTS.md).
- **The desktop frame path:** the Linux plugin gtest's `FramePath.PushAndCopyAreTimedPerFrame`
  pushes 300 frames through `knt_push_frame` and reads each back through `copy_pixels`, at
  640x480 and 1280x720. `knt_push_frame` copies the frame once; since 2026-11-15 `copy_pixels`
  takes that buffer and hands its old one back to the producer instead of copying again, and shows
  the last frame once more when none arrived. The native
  lane hands its milliseconds per frame (`out/perf/frame-path.json`, google-benchmark's shape) to
  the hub's `bench-history` under `frame-path-<arch>`, which only warns. On a Pi 5 in the CI
  image (2026-11-15), 720p cost 0.59 ms push plus 0.62 ms copy before the buffers changed owner,
  and 0.67 to 0.74 ms push with no copy after (640x480: 0.30 ms, then 0.18 to 0.24 ms). Pushing
  now fills the buffer Flutter last read, which is colder than the one it used to reuse.
- **Flutter:** `integration_test/performance_test.dart`, driven in profile mode by
  `flutter drive --profile -d linux --driver=test_driver/perf_driver.dart
  --target=integration_test/performance_test.dart`. Flutter's `watchPerformance` times the
  frames of the app's start, three rounds through every tab, resizes across both layout
  breakpoints, and a playground answer streamed by a fake `TextClient` at about 60 pieces a
  second beside three earlier Markdown answers (`playground_streaming`); the driver keeps them in `out/perf/frontend.json`, and
  ANTfrastructure's `frontend-perf-report.py` makes the table (frames, build and raster time on
  average, at the 90th percentile and at worst, missed build budgets). The native lane runs it
  under Xvfb on x64 (`run_frontend_performance`); the hub's `frontend-perf-report` action keeps
  the default branch's last 20 results in `.perf-baseline/`. Gated: the average and the 90th-percentile
  build time; the worst frame is one frame and only warns.

**When a frame is slow, find what it builds.** The report says *that* a scenario got slower; a
profile timeline says *where*. Write an entry point outside the tree, say
`build/probe/main.dart`, that sets `debugProfileBuildsEnabled = true` (and
`debugProfileBuildsEnabledUserWidgets`) before calling the app's `main()`, run `flutter run
--profile --trace-startup -d linux -t build/probe/main.dart` under Xvfb, then
`python3 third_party/ANTfrastructure/linux/scripts/05-frameworks/flutter/flutter-trace-summary.py build/start_up_timeline.json`. It lists the
slowest UI and raster frames and the slowest UI frame's self time per event, per widget with
that flag. That found the 2026-10-15 start-up fix: `StreamPage` held 938 ms of a 963 ms build,
because its `initState` enumerated cameras synchronously. Without the flag the same command
still splits a frame into BUILD, LAYOUT, PAINT, SEMANTICS and garbage collection. A DevTools
*Export timeline* file reads the same way.

The app also shows its own times in debug and profile builds. The *Profiling*
page on the desktop and on Android records how long each frame takes to build and to draw, how long the
camera model needs per frame and how long each playground answer takes. It shows them as charts
and a table per step, and it can export a trace for the Perfetto viewer. Press *Record*, use the
page you want to measure and come back; the camera keeps running meanwhile. After a few minutes the oldest steps make
room, and the page says how many seconds its figures cover.

With the camera on, the page splits a frame's way into its parts: capture, handing it to the video
texture, waiting for the model, preparing it, running the model, reading the result and reaching the
page. The Rust core times them (`crates/probes` in OxidANT). It does not see GStreamer's own
conversion and scaling, nor the upload to the graphics card. Windows arm64 shows no parts, because
its core is a prebuilt release library.

On Android the core gets a copy of the picture twice a second, so a frame's way starts with that copy. Android tells
neither the machine's processor use nor the graphics card's load.

*Measure* under *Inside the camera model* lists which kinds of operation take the time in the Stream page's detection
model, over up to 20 runs after three warm-up runs. It needs no recording and uses a session of its own, so the running
camera is never measured. On a graphics card the operations show only the time to hand them over.

The page also names the app's threads by the processor time they used. That covers what no probe
times, such as GStreamer's own threads. Two charts show the processor and memory use of the app and
the machine, and the graphics card's load. NVIDIA's driver library tells the card's figures. For
other cards it is `amdgpu` on Linux and WMI on Windows.

Release builds hold neither the page nor its recorder nor the core's probes. `check-no-profiling.sh`
proves that on the release libraries and the APK, and `Test-NoProfiling.ps1` on the Windows app. The
profile build of the performance test is the positive control.

**Two tools measure what the boards really do**, which no runner can. Repeat them after a
change that could cost time there, and compare with the baseline below.

- `scripts/linux/observant/bench/model.sh PICTURE MODEL.onnx...`, on a board: the installed
  service runs each model nonstop on a still picture on a spare port (no camera, no state, the
  live service untouched) and prints its time per run, runs per second, CPU and memory.
- `scripts/linux/observant/bench/viewer.sh BOARD [SECONDS]`, from another host: the API's
  response times; the service idle and while one phone-sized headless Chrome plays the stream;
  and that page's cold load: the files on the boot path with their times, the renderer the
  browser got, the first Flutter frame and the first video frame, the requests and main-thread
  time once it runs, and when the signalling socket opened and answered.

**The baseline, 2026-10-14** (Pi 5 boards, the SpacemiT K3 board, the web client a headless
Chrome on a Pi 5):

| What | Pi 5 | SpacemiT K3 (riscv64) |
| --- | --- | --- |
| A model run in the service, DEIM-D-FINE-N / YOLO26n | 332 / 233 ms | 592 / 404 ms |
| The model alone at 1 / 2 / 4 threads (DEIM-D-FINE-N) | 420 / 258 / 265 ms | |
| Preprocessing, postprocessing per run | 3 ms, < 0.01 ms | |
| Per frame: I420 to RGBA, pixelation, motion thumbnail | 1.7, 0.7, 0.5 ms | |
| A snapshot JPEG | 10.7 ms | |
| The service idle, with one viewer (% of one core) | 3 to 4.5 %, 18 to 19 % | 1 %, 49 % |
| Memory idle, with one viewer | 180 to 190 MB, +30 MB | 245 MB, +27 MB |
| `/healthz`, `/snapshot.jpg` over the LAN | 0.3 to 4 ms, 0.3 to 19 ms | 3 ms, 38 ms |

The cold page is 4.9 MB in 105 to 112 requests: the renderer `skwasm_heavy.wasm` (2.2 MB)
and `main.dart.wasm` (1.5 MB) on the boot path, then six font files (0.5 MB), then the Rust
core (65 kB). The first Flutter frame came after 4.5 to 6.4 s on the board with Wi-Fi at
0.7 MB/s, the first video frame 3 to 3.5 s later. An open page then makes 48 requests a
minute and keeps the main thread 1.9 % busy.

What it says:
- **The model is 99 % of a detection.** Two threads are the fastest setting on a Pi 5; four
  are no faster.
- **Every viewer costs an encoder**: webrtcsink encodes once per viewer, about 15 % of a Pi 5
  core and half a K3 core each.
- **Plain HTTP costs 0.75 MB a visit**: Flutter loads `skwasm_heavy` (2.29 MB compressed)
  instead of `skwasm` (1.54 MB), since without a secure context the browser has no
  `ImageDecoder` (*What a browser downloads* under *The Stream page*), and without
  cross-origin isolation it renders on one thread.
