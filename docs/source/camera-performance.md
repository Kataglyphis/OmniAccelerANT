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
  frames of the app's start, three rounds through About me, the Assistant and the camera, resizes across both layout
  breakpoints, and an Assistant answer streamed by a fake `TextClient` at about 60 pieces a
  second beside three earlier Markdown answers (`playground_streaming`). The first three and the driver are ANThology's, so
  that the website measures the same. The driver keeps them in `out/perf/frontend.json`, and
  ANTfrastructure's `bench-history.py` makes the table (frames, build and raster time on
  average, at the 90th percentile and at worst, missed build budgets). The native lane runs it
  under Xvfb on x64 (`run_frontend_performance`); the hub's `frontend-perf-report` action keeps
  the default branch's last 20 results as artifacts. Gated: the average and the 90th-percentile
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
page on the desktop, on Android and in the browser records how long each frame takes to build and to draw, how long the
detection takes per camera frame and how long each chat answer in the Assistant takes. The step with the largest share of
the time stands first. Charts below show the whole recording, all over the same seconds, and the page can export a trace
for the Perfetto viewer. An agent's run is not timed. It only shows in the load, which is missing in a browser and on
Windows arm64.

Press *Record*, use the page you want to measure and come back. On the desktop and on Android the camera keeps running
meanwhile; in the browser it stops when you leave its page. The profiling page's own frames do not count. After a few
minutes the oldest steps make room, and the page says how many seconds its figures cover. The charts then keep the
longest frame of each older second.

With the camera on, the page splits a frame's way into its parts: capture, handing it to the video
texture, the time until the model starts on it, preparing it, running the model, decoding the output and reaching the
page. The Rust core times them (`crates/probes` in OxidANT). It does not see GStreamer's own
conversion and scaling, nor the upload to the graphics card. Windows arm64 shows no parts, because
its core is a prebuilt release library.

On Android the core gets a copy of the picture twice a second, so a frame's way starts with that copy. Android tells
neither the machine's processor use nor the graphics card's load.

In the browser the inference worker times its own steps. There the picture is first read back as pixels, because the
graphics card may hold it. A browser shows no processor use, no threads and no operations. It also tells no refresh
rate, so the page assumes 60 Hz there, even on a faster screen.

*Measure* under *Inside the detection model* lists which kinds of operation take the time in the Live page's
detection model, over up to 20 runs after three warm-up runs. It needs no recording and uses a session of its own, so
the running camera is never measured. While a recording runs it is off, because it would add to that recording's load.
On a graphics card the operations show only the time to hand them over.

The page also names the app's threads by the processor time they used. That covers what no probe
times, such as GStreamer's own threads. One chart shows the processor use of the app and the machine with the graphics
card's load, another the memory of the app and of the card. NVIDIA's driver library tells the card's figures. For
other cards it is `amdgpu` on Linux and WMI on Windows. There the load is that of the busiest card, and the card's
memory may be missing. With several cards the page shows the first NVIDIA card, else the first AMD card on Linux. The
model may run on another one.

Release builds hold neither the page nor its recorder nor the core's probes. `check-no-profiling.sh`
proves that on the release libraries, the APK and the web build. `Test-NoProfiling.ps1` does so on the Windows app.
The profile build of the performance test is the positive control.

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
- **The model is 99 % of a detection.** Two threads are the right setting on a Pi 5; more
  threads gain almost nothing.
- **Every viewer costs an encoder**: webrtcsink encodes once per viewer, about 15 % of a Pi 5
  core and half a K3 core each.
- **Plain HTTP costs 0.75 MB a visit**: Flutter loads `skwasm_heavy` (2.29 MB compressed)
  instead of `skwasm` (1.54 MB), since without a secure context the browser has no
  `ImageDecoder` ([The Live page](observant.md#the-live-page)), and without
  cross-origin isolation it renders on one thread.

## Comparing boards fairly

ObservANT gives the model two threads on every board (`inference_threads`). So the baseline compares equal settings. It
does not show each board's best, because a Raspberry Pi 5 has four cores and the K3 has eight X100 cores. This table
does. All rows run DEIM-D-FINE-N on our own ONNX Runtime build. They are from December 2026, except the last one, which
is the baseline's:

| Time per run | 1 thread | 2 threads | 3 threads | 4 threads | 7 threads | 8 threads |
| --- | --- | --- | --- | --- | --- | --- |
| K3, in the service | 1026 ms | 597 ms | | 358 ms | 281 ms | 297 ms |
| Pi 5, in the service | 432 ms | 315 ms | 305 ms | 325 ms | | |
| K3, the model alone | 1002 ms | 579 ms | | 333 ms | 244 ms | 232 ms |
| Pi 5, the model alone | 420 ms | 258 ms | | 265 ms | | |

- With two threads each, the Pi 5 is 1.9 times as fast in the service: 315 against 597 ms.
- With the best setting of each, the boards are about level: 281 ms on the K3, 305 ms on the Pi 5.
- Two threads stay the right setting on a Pi 5. A third saves 3 % of the time and costs 20 % more processor time. A fourth
  makes it slower.
- The Pi 5 row is one run with release 2.3.0's service. The board's own camera ran beside it, and Home Assistant too.
- The two builds are not equally tuned. Our riscv64 build turns on ONNX Runtime's blocked convolution kernels, as a
  part of `onnxruntime_USE_RVV`. The Arm switch, `onnxruntime_USE_ARM_NEON_NCHWC`, is off by default, and our arm64 build
  does not set it. So a Pi 5 may become faster. Nobody has measured it yet.
- Power is measured on the K3 only (*What the K3 draws*), and prices are not compared.
- Each K3 value is the median of four runs, taken while the live camera used less than 30 % of a core. A busy camera
  disturbs the X100 cores: the model alone then took up to 407 ms with eight threads. The A100 cores stayed at 101 ms.

`BENCH_THREADS="1 2 4 8" scripts/linux/observant/bench/model.sh cats.jpg model.onnx` repeats the service row on any
board. Compare boards only with the same ObservANT release, model and picture. The baseline's idle and viewer rows
compare two setups, not two chips: the K3 has a USB webcam, and the Pi 5 boards have Raspberry Pi cameras.

## The K3's AI cores

The K3 also has eight A100 cores, made for AI. ObservANT does not use them yet. A benchmark shows what they could bring.
[k3-benchmarks.md](k3-benchmarks.md) measures a language model on the same cores.

Every setting ran for 15 seconds on one still picture. A cell holds the median time of one run, and the energy that the
whole board used for it. `deim-32bit` is the detector in full precision, `deim-16bit` in half precision. "Ours" is ONNX
Runtime 1.30.0 from the installed ObservANT package, SpacemiT's is 1.24.2:

| Model | ONNX Runtime | Cores | 1 thread | 2 threads | 4 threads | 8 threads |
| --- | --- | --- | --- | --- | --- | --- |
| deim-32bit | ours | X100 | 998 ms, 15.1 J | 577 ms, 9.8 J | 331 ms, 6.7 J | 236 ms, 5.9 J |
| deim-32bit | ours | A100 | 3254 ms, 46.9 J | 1777 ms, 28.4 J | 1086 ms, 19.3 J | 719 ms, 15.5 J |
| deim-32bit | SpacemiT | A100 | 1014 ms, 15.3 J | 547 ms, 9.0 J | 340 ms, 6.1 J | 203 ms, 4.4 J |
| deim-16bit | ours | X100 | 1036 ms, 15.7 J | 599 ms, 10.0 J | 355 ms, 7.1 J | 252 ms, 6.2 J |
| deim-16bit | ours | A100 | 3375 ms, 50.3 J | 1880 ms, 30.6 J | 1090 ms, 19.5 J | 757 ms, 15.7 J |
| deim-16bit | SpacemiT | A100 | 535 ms, 7.8 J | 284 ms, 4.4 J | 165 ms, 2.9 J | 100 ms, 1.9 J |

[k3-vision-speed.csv](data/k3-vision-speed.csv) also has the slowest runs, the watts and the heat.

- At its best the A100 group is 2.4 times as fast as the X100 group. It needs a third of the energy.
- Our build runs on the A100 cores, but it needs three times as long as on the X100 cores. It has no code for SpacemiT's
  AI instructions. Every thread also has to register itself through `/proc/set_ai_thread` first.
- SpacemiT's build is slow on the X100 cores: about 333 ms. Never take it as the CPU side of a comparison.
- With eight threads, 95 % of the runs on the A100 cores stay under 103 ms. On the X100 cores that value is 552 ms.
  The live camera uses the same cores.
- The hottest sensor showed 46 °C with the X100 cores and 42 °C with the A100 cores.

### The same answers on both kinds of cores

Half precision and the A100 cores cost almost no accuracy. The table holds COCO's average precision in percent, from
the first 500 pictures of its validation set. The last row is the same model on a PC. The file is
[k3-vision-accuracy.csv](data/k3-vision-accuracy.csv):

| Model | Cores | All classes | Cats |
| --- | --- | --- | --- |
| deim-32bit | X100 | 46.8 | 86.2 |
| deim-16bit | X100 | 46.8 | 86.0 |
| deim-32bit | A100 | 46.8 | 86.2 |
| deim-16bit | A100 | 46.7 | 85.5 |
| deim-32bit | PC | 46.8 | 86.2 |

Every accuracy on this page comes from pictures that Pillow scaled with its bilinear filter. The detector in our
packages takes the [nearest pixel](camera-streaming.md#the-detection-model) instead. So the numbers compare the cores,
and the packages' own accuracy can differ. That difference is not measured.

### Repeat the benchmark

The two conversions run on a PC, with the model that ObservANT downloads. The rest runs on the board:

```bash
convert="uv run --python 3.13 --with onnx --with onnxconverter-common scripts/linux/observant/bench/half_precision.py"
$convert model.onnx deim-32bit.onnx --keep-single
$convert model.onnx deim-16bit.onnx
scripts/linux/observant/bench/k3-ai-cores.sh cats.jpg deim-32bit.onnx deim-16bit.onnx -- --threads 1 2 4 8 --seconds 15 --csv speed.csv
scripts/linux/observant/bench/bench_table.py speed.csv
```

The board needs ObservANT, Ubuntu 26.04 with `python3-numpy` and `python3-pil`, and a C compiler. The script installs
nothing: it fetches SpacemiT's packages by checksum into a temporary folder. `--plug ADDRESS` adds the watts and joules
of a [smart plug](#what-the-k3-draws).

A busy board spoils a result. With an unplugged webcam ObservANT kept two cores busy. The X100 cores then needed 690 ms
instead of 228. So each K3 script waits until other programs use less than one core. It repeats a disturbed run. The
column `other_cores` names their load. `--rounds 4` repeats all settings in random order.

For the accuracy, get the validation pictures and `instances_val2017.json` from [COCO](https://cocodataset.org/#download).
Copy the first 500 pictures to the board and let the A100 cores find the objects. Then score the answers on a PC:

```bash
bench=scripts/linux/observant/bench
$bench/k3-ai-cores.sh --python $bench/coco_accuracy.py detect deim-16bit.onnx pictures/ answers.json --spacemit
uv run --with pycocotools $bench/coco_accuracy.py score instances_val2017.json answers.json --csv accuracy.csv
```

Leave out `--spacemit` for the X100 cores. `--python` runs any other script with SpacemiT's ONNX Runtime too.

### SpacemiT's provider

Four things to know about SpacemiT's provider for ONNX Runtime (`spacemit-ort` 2.0.9):

- It fits one ONNX Runtime. It loads into SpacemiT's build `1.24.2+spacemit.a2`. With `1.31.1+spacemit.a0` the import
  stops at an undefined symbol, because it uses ONNX Runtime's internal C++ functions. It also needs `libspert.so.1` from
  SpacemiT's `spine-runtime`.
- Its successor is a plugin: [spacemit-ep](https://github.com/spacemit-com/spacemit-ep). The next section has its results.
- The unchanged model crashes it. Two of the model's `Clip` operators have no upper limit. With a limit filled in the
  model runs, and its results stay the same. `half_precision.py` fills it in, and `--keep-single` does only that.
- It leaves some operators over. One helper thread on the X100 cores runs them in every measurement here.

### SpacemiT's plugin

`spacemit-ep` (MIT) loads into an unchanged ONNX Runtime from 1.31.1 on. The hub pins that version. SpacemiT publishes
its source, but no package. Version 2.1.0-a4 ran here with SpacemiT's package `1.31.1+spacemit.a0`.

| Model | ONNX Runtime | Cores | 8 threads |
| --- | --- | --- | --- |
| deim-16bit | SpacemiT | A100 | 101 ms, 2.0 J |
| deim-16bit | plugin | A100 | 59 ms, 1.3 J |
| deim-16bit | SpacemiT+TCM | A100 | 85 ms, 1.8 J |
| deim-16bit | plugin+TCM | A100 | 43 ms, 1.0 J |

TCM is the A100 cores' scratch memory. The accuracy with the plugin is 46.7, as with 2.0.9. The data is in
[k3-vision-plugin.csv](data/k3-vision-plugin.csv). On another day the scripts below ran
several rounds:

| Model | ONNX Runtime | Cores | 8 threads |
| --- | --- | --- | --- |
| deim-32bit | ours | X100 | 228 ms, 5.7 J |
| deim-32bit | ours | A100 | 725 ms, 15.7 J |
| deim-32bit | SpacemiT | A100 | 202 ms, 4.3 J |
| deim-32bit | plugin+TCM | A100 | 107 ms, 2.5 J |
| deim-16bit | ours | X100 | 248 ms, 6.1 J |
| deim-16bit | ours | A100 | 755 ms, 15.7 J |
| deim-16bit | SpacemiT | A100 | 98 ms, 1.9 J |
| deim-16bit | plugin | A100 | 55 ms, 1.2 J |
| deim-16bit | plugin+TCM | A100 | 42 ms, 0.9 J |

To repeat it, build the plugin on an amd64 PC. The script checks every download, and also brings `libspine_tcm.so`:

```bash
bench=scripts/linux/observant/bench
$bench/k3-plugin.sh BOARD bench/plugin
# On the board, in the folder bench:
export PLUGIN_FOLDER=$PWD/plugin LD_LIBRARY_PATH=$PWD/plugin/tcm
./k3-ai-cores.sh cats.jpg deim-32bit.onnx deim-16bit.onnx -- --threads 8 --rounds 4 --csv plugin.csv
```

Five things to know:

- Without `plugin/tcm` in `LD_LIBRARY_PATH` the plugin runs too, but slower and without a warning.
- The hub's own ONNX Runtime 1.31.1 works too. Both libraries need 42 ms and give the same boxes to the last bit.
- The hub's library needs GCC 16's `libstdc++.so.6`. The board's system lacks it. ObservANT ships it.
- `ort_cores.c` repeats this test. Build it with the image's headers. Name the plugin's path instead of `ai`.
- ResNet-50 shows the effect best. It takes 33 ms without this memory and 11.6 ms with it. SpacemiT's
  [own result](https://github.com/spacemit-com/spacemit-ep-benchmark) is 10.3 ms.

Long load works on this board. It ran [24 hours](k3-benchmarks.md#a-day-of-full-load) without a stall. Another K3 CoM260
owner [reports stalls](https://github.com/spacemit-com/linux-6.18/issues/17) after minutes.

## What the K3 draws

A smart plug measures the whole board, with its power supply, fan and webcam. The board draws 13 W at rest, while the
live camera waits. The joules in the tables contain this rest.

**Compare the rows, not the watts.** This plug was never calibrated. It shows 295 V, and the socket has about 230 V. So
its watts may be off too, but by the same factor in every row.

`--plug ADDRESS` reads a plug with Tasmota during a benchmark. `plug_power.py` does the same for any other command. Both
only read the plug. `plug_power.py` also warns when the voltage is impossible:

```bash
scripts/linux/observant/bench/plug_power.py PLUG --settle 25 -- ssh BOARD BENCH_THREADS=2 ./model.sh cats.jpg model.onnx
```
