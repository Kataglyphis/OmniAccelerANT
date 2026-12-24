# Changelog

Versions follow `version:` in `pubspec.yaml`; `msix_config.msix_version` carries
the same three numbers with a fourth field of 0 (AGENTS.md § 4).

## Unreleased

### 2026-12-24 — the app wears the kataglyphis-theme

- The app has the look of the family's slides: the brand's own colours, square parts and large titles, from
  ANThology's `kataglyphisTheme`. The video frame, the detection boxes and the charts are square too, and
  `test/square_corners_test.dart` keeps it that way.

### 2026-12-24 — the owner's details come from the Kataglyphis profile

- The app reads name, links, photo and skills from `third_party/Kataglyphis/profile/`, as the website does. Its own
  copy is gone; it had drifted and still listed React and Node.js. Change a detail there, then bump the submodule here.

### 2026-12-24 — every dependency is current

- The submodules follow their `develop`: ANTfrastructure ea7ab334, OxidANT 5b05f368 and ANThology 727cd63.
- Refreshed locks: `archive`, `csv`, `image` and `record_darwin` for the app, `thiserror` for the ESP32
  firmware. The licence list is regenerated from them.

### 2026-12-24 — the K3's benchmarks build their own parts and wait for a quiet board

- `k3-plugin.sh` builds SpacemiT's plugin and `k3-models.sh` fetches the three language models, both by revision and
  checksum. `k3-ai-cores.sh` measures the plugin with `PLUGIN_FOLDER`.
- An unplugged webcam kept two cores busy, and a benchmark took that for a slow chip: 690 ms instead of 228. The K3
  scripts now wait until other programs use less than one core and repeat a disturbed run.
- `--rounds` repeats all settings in random order. Two new data files hold the repetition of 24 December.

### 2026-12-23 — the emulator check waits for the first detection

- `check-apk-on-emulator.sh` stopped waiting at "frame detection: the model is …", which the app writes before it
  loads the model. It now waits for the line that names the backend, for up to 165 s as intended.

### 2026-12-23 — the Kotlin loop finds Gradle

- `kotlin-loop.sh` called `android/gradlew`, which only a Flutter build writes, so its first run stopped there. It now
  has Flutter write the file first, without building the APK.

### 2026-12-23 — ObservANT's Linux packages can be built again

- The package jobs wrote the page's licence list without the Flutter tree that built the page, and arm64 has no ONNX
  Runtime Web of its own. The web lane now finishes the page once and hands it to both.
- The check of the installed MSIX no longer calls Windows' own HEVC and VP9 codecs foreign, as the MSI's never did.

### 2026-12-23 — the web console capture runs for the first time

- The CI image has Playwright since 23 December, so the capture no longer skips. It failed on the Stream page's
  signalling server, which its plain file server does not have; that error is now expected. It asked for WebKit too,
  which the image leaves out on purpose. It runs in Chromium and Firefox.
- The test of the median timings imported a file outside `test/`, which Chrome is not served, so no test compiled there.
  The file moved to `test/support/`. A suite now finds such imports on pull requests, which do not run the web lane.

### 2026-12-23 — the Android lanes run in the Android image

- The CI image of 23 December no longer carries the Android SDK, so the APK lane stopped with "No Android SDK found".
  `android.yml`, the Kotlin loop and `Invoke-LinuxLane.ps1 -Lane android` use its add-on, `:latest-android`.

### 2026-12-22 — two complete benchmarks for the SpacemiT K3

- **Computer vision.** `k3-ai-cores.sh` now also measures the energy per picture, the slowest runs and the heat.
  `coco_accuracy.py` checks the same model on COCO's photos: half precision on the A100 cores costs 0.1 points
  (`docs/source/camera-performance.md`, *The K3's AI cores*).
- **A language model as an agent.** `agent.sh` starts a second ObservANT with an invented visit log, asks its agent 26
  questions and checks each answer against the log. `k3-llama.sh` builds llama.cpp for both kinds of K3 cores, and
  `k3_llm.py` measures its speed and energy (`docs/source/k3-benchmarks.md`).
- **Data to reuse.** Every script adds its rows to a CSV file, and `bench_table.py` prints the tables of the docs from
  them. The measured files are in `docs/source/data/`. A test fails when a page and its file differ.
- **Slides and a video script.** `slides/spacemit-k3/` holds a PowerPoint deck in Markdown about the board and both
  benchmarks. The text to speak is in `slides/spacemit-k3-video-script.md` (`docs/source/project-operations.md`, *Slide
  decks*).

### 2026-12-23 — the K3 slides are about AI on RISC-V

- The deck has a new look, from DocumANTation's new slide templates: a cover, numbered chapters, large numbers and
  drawn figures. The cat camera and the agent open it. The cats' photo has a new background, but the boxes on it are
  the detector's real result (`slides/spacemit-k3/`).
- The deck and the video script start with all key measurements of both jobs, computer vision and a language model as an
  agent. The camera is one chapter now (`slides/spacemit-k3/`).
- Two photos show the real board, its webcam and its box.
- SpacemiT's new plugin for ONNX Runtime runs on the board. The detector needs 43 ms instead of 101, for half the
  energy and with the same accuracy (`docs/source/camera-performance.md`, *SpacemiT's plugin*). The data is in
  `docs/source/data/k3-vision-plugin.csv`, and the backlog item is no longer blocked.
- `k3_ai_cores.py` and `coco_accuracy.py` can run the plugin with `--plugin LIBRARY`.
- The A100 cores' scratch memory makes Qwen3 4B read 19 % and write 11 % faster (`docs/source/k3-benchmarks.md`).
- With the scratch memory, ObservANT's agent needs 23 s for an answer instead of 30 s on the same day. The data is in
  `docs/source/data/k3-llm-agent-scratch-memory.csv`. The page also has the time to the first token.
- A new chapter shows these results next to SpacemiT's own.
- The slides show power in watts, no longer energy in joules. Two slides hold recordings: the camera and the agent's chat.

### 2026-12-23 — the K3 power test no longer depends on the machine's load

- The fake `llama-bench` waits before it lowers the load. On a busy machine one reading of the next phase counted as
  the last one's power, so the suite failed in 2 of 14 runs.

### 2026-12-23 — a second demo, built from develop

- `/app/` stays the stable demo from the latest release. `/develop/app/` is new: every push to `develop` publishes it
  without waiting for the tests, so it has more features and breaks more often. The two keep separate saved data.

### 2026-12-23 — the Linux program is hardened like its plugin

- `omni_accelerant` takes ANTfrastructure's `Hardening.cmake`: a stack protector, eager binding and
  `_FORTIFY_SOURCE=3`. The plugin has had them since November, the program did not.
- The native lane grades both files in the release bundle.

### 2026-12-23 — the Windows program has Control Flow Guard

- `omni_accelerant.exe` takes ANTfrastructure's `Hardening.cmake`, as the plugin does. Windows checks a process's
  indirect calls only when the program has `/guard:cf`, so the plugin's own checks did nothing until now.
- The packaging script refuses a program or a plugin without ASLR, DEP or Control Flow Guard.
- The shadow stack (`/CETCOMPAT`) stays off until the app has started on a CET-capable machine.

### 2026-12-23 — the README shows which hardware is supported

- A small table opens the README's highlights: the hardware, what runs on it, where inference runs and how far it is.
  The feature-by-feature matrix stays in `docs/source/support-matrix.md`.

### 2026-12-23 — the tests' stand-in GPU image comes from ANTfrastructure

- The Windows GPU tests build their ONNX Runtime install and wheel with ANTfrastructure's fixture. They test what
  `WindowsGpuBuild.Common` decides itself; ANTfrastructure tests the comparison with the wheel.

### 2026-12-23 — the licence texts of the Rust crates come from OxidANT

- The licence list reads OxidANT's reviewed policy and texts, and `scripts/licenses/cargo-policy.json` holds only the
  eight crates missing there. Before, 32 crates were kept in both repositories, so each update had to be entered twice.
- `ring` and `dart-sys` had texts in OxidANT's packages that the app's list lacked. It carries them now.

### 2026-12-23 — Ctrl+K opens a command palette

- Ctrl+K, Cmd+K or the search button in the app bar finds every page, AI mode, post and profile, and switches the theme
  and the language. The palette and its shared commands are ANThology's, as on jonasheinle.de.

### 2026-12-23 — ANTfrastructure checks the finished Linux GPU packages

- `verify-gpu-candidate.sh` names the places of the app's files, and ANTfrastructure's `verify-gpu-packages.sh` opens and
  checks the tarball, the DEB and the AppImage. A dangling ONNX Runtime link in a package is refused now.
- The suite packs its stand-ins with ANTfrastructure's fixture. The check of the image has a suite of its own.

### 2026-12-23 — the GPU installers are searched for stray ONNX Runtime DLLs

- The packager checks the finished MSI and MSIX with ANTfrastructure's `Assert-PackagePayload`. It compares every listed
  file and refuses an ONNX Runtime or DirectML DLL in any other folder. Before, only the provider DLLs beside the
  program were counted.

### 2026-12-23 — ANTfrastructure installs the Flatpak for its start test

- The start test of the app's Flatpak installs it with ANTfrastructure's function, which brings the D-Bus that a
  container lacks. A bundle that cannot be installed fails the lane as before.

### 2026-12-23 — the script suites run through ANTfrastructure

- The rules that find the script suites and name their lanes moved to ANTfrastructure, and every repository uses them
  now. The suites run side by side, each with its own temp folder and a time limit. On Windows the push hook runs them
  in the CI image. Before, it skipped them there.

### 2026-12-23 — the container-guard test starts the lane scripts

- The test that every lane entry refuses a host run starts each script now, through ANTfrastructure's
  `t_assert_container_only`. Before, it searched them for the call.

### 2026-12-22 — one licence check for every package

- Windows: every licence text of the app folder must be in the ZIP, the MSI and the MSIX. Before, ObservANT's ZIP was
  checked for ONNX Runtime's texts only, and the CPU packages never for the detector model's terms.
- ObservANT ships the Visual C++ runtime's terms in `licenses/msvc-runtime/`. They were missing. The app has had them
  since November.
- The app's and ObservANT's packagers check each format with ANTfrastructure's `verify-package-licenses.sh`. The
  AppImage had its own path, which unpacked the image again for each of its nine texts. Now two calls do.
- The packager names the file it wrote. `package_with_project_license` no longer works out four file names itself.

### 2026-12-22 — the Windows detector parity check is the hub's

- `check_gpu_detector_parity.py` names the app's executable and its command line. ANTfrastructure's
  `check_detector_parity.py` checks the package's model files, photo, runtime and adapter and makes the runs.

### 2026-12-22 — the generated localizations follow Flutter 3.50.2

- `lib/l10n/app_localizations.dart` is the file Flutter 3.50.2 writes. Before, `flutter pub get` on the next CI image
  changed the tracked file, and the image's acceptance refuses a consumer that changes its own sources.

### 2026-12-22 — the GPU package checks run on the hub's functions

- `verify-gpu-candidate.sh`, `profile-gpu-packages.sh` and `gpu-profile-metadata.py` use ANTfrastructure's checks for
  finished packages. All three formats now go through one proof and one loop.
- A packaged program sees no inherited `KATAGLYPHIS_*`, `ORT_*`, `MIGRAPHX_*` or `GST_*` setting at all. Before, a list
  named the ones to clear.
- `verify_detector_model.py` is gone: the hub's `verify_locked_files.py` checks the model files. It checks every file
  that OxidANT's `models.lock` pins, not only the first model's three.
- `Assert-WindowsGpuImage` uses the hub's `Assert-ChainOrtGpuRuntime`. It also covers the DNNL provider and, for NVIDIA,
  `DirectML.dll`, and it needs no scratch folder.

### 2026-12-23 — the profiling page shows where a camera frame's time goes

- The steps stand first, by their share of the recording. The way of a camera frame through the core is a row of bars,
  each of which starts where the one before it ended. The page also tells how many frames the model left out.
- *Measure* times each kind of operation inside the detection model, on the device chosen on the Stream page. On a
  graphics card that is only the time to hand them over, and the page says so.
- The page ranks the app's threads by processor time and follows the load of processor, graphics card and memory, a
  sample a second. All charts cover the same seconds, and the exported trace holds the same recording.
- The page's own frames do not count. After a few minutes the oldest steps make room. The page then says how many
  seconds are left, and the charts keep the longest frame of each second.
- OxidANT's `crates/probes` measures the core's part, in debug and profile builds only.
- A model path typed on the Stream page now lasts until the app is closed, in every build, so that *Measure* times the
  same model.

### 2026-12-23 — one slow frame no longer fails the performance check

- The native lane measures the frame timings in three app processes and compares the median. One commit's start took 5.8,
  10.6 and 44.3 ms per frame on the same day, and the last run failed. A start that is slow twice still fails.

### 2026-12-23 — the profiling page on Android and in the browser

- Debug and profile builds for Android and the web have the page too. On Android it splits the way of each picture that
  the Stream page hands to the model, and in the browser the inference worker times its own steps.

### 2026-12-23 — every release is checked for profiling code

- `check-no-profiling.sh` also reads `liboxidant.so` and every web build, the public site's too, and
  `Test-NoProfiling.ps1` reads the Windows release. A lane fails when it finds a profiling marker there.

### 2026-12-22 — CI installs ObservANT's MSIX, and the installer checks use the hub's helpers

- `web.yml` installs the ObservANT MSIX on the x64 runner and on `windows-11-arm`, starts it through its alias and
  removes it. Until now CI only read the package, since a container cannot install one.
- `Test-OmniAccelerANTInstallers.ps1`, `Test-ObservANTWindows.ps1` and `Test-ObservANTMsix.ps1` install and remove
  through ANTfrastructure's shared modules. The copies here are gone.
- `Test-ObservANTMsix.ps1 -Install` therefore runs on a hosted runner only, no longer on a desktop.
- A `-testcert.cer` that did not sign the MSIX beside it fails the check.
- A failed uninstall now prints the end of its log, as a failed install did.

### 2026-12-22 — the Android lane's emulator has two cores

- The app died there while `libonnxruntime.so` loaded. An arm64 app reads two cores in `/proc/cpuinfo` on that emulator,
  and with more in sysfs the image's ONNX Runtime writes through a null pointer (ANTfrastructure#1033).
- With two cores the app stays up, and its detector ran on that emulator for the first time: `ort on xnnpack` (run
  51187118110, TP-W5.3). What Android's camera page still lacks is TP-W5.10.

### 2026-12-22 — the AMD plugin's licence texts come from the hub

- `stage_plugin_ep_notices` and `verify_plugin_ep_notices` from ANTfrastructure replace OxidANT's copies. They also
  refuse links, empty files and anything extra beside the texts.
- In an AMD package the texts now sit in `licenses/onnxruntime-ep-amdgpu/licenses/`, beside `provenance.txt`.

### 2026-12-22 — a profiling page in debug and profile builds

- The desktop rail has a *Profiling* page in debug and profile builds. It records each frame's build and raster time,
  the camera model's time per processed frame and each playground answer, shows them as charts and a table per step
  (median, 90th and 99th percentile, longest, total) and exports a Chrome trace for ui.perfetto.dev.
- Release builds hold neither the page nor its recorder. `scripts/linux/check-no-profiling.sh` looks for its marker in
  the release `libapp.so` and APK, and as the positive control in the performance test's profile build.
- `app-page-routes.sh` also reads a page that the table adds behind an `if`.

### 2026-12-22 — a server address may end in a slash in the web chat

- The web build asked for `//v1/chat/completions` when the server's address ended in `/`, which many servers refuse.

### 2026-12-22 — a failed Approve or Deny keeps the question

- When the camera cannot be reached, or is busy, the act waiting for Approve or Deny stays on the Stream page, so it
  can be answered again. A camera that no longer waits for it says so and the card goes.

### 2026-12-22 — the emulator check shows how the app crashed

- When the app dies on the emulator, the check prints how its crash report begins: the signal, the abort message and the
  crashed thread. It printed the last 80 lines, and those are the other threads' stacks.

### 2026-12-22 — a board's power, measured at the wall

- `scripts/linux/observant/bench/plug_power.py` runs a command and averages what a smart plug with Tasmota shows
  meanwhile. It only reads the plug, and it warns when the plug was never calibrated.
- On the SpacemiT K3 one detection takes the A100 cores 2.2 J, and the X100 cores 5.7 J. The whole board draws 13 W at
  rest (`docs/source/camera-performance.md`, *What the K3 draws*).

### 2026-12-22 — fair board comparisons, and the SpacemiT K3's AI cores

- `scripts/linux/observant/bench/model.sh` takes thread counts in `BENCH_THREADS`. ObservANT uses two threads on every
  board, so the published times compared equal settings, not each board's best. With seven threads the K3 needs 281 ms
  instead of 597 ms, about as long as a Raspberry Pi 5 (`docs/source/camera-performance.md`, *Comparing boards fairly*).
- `scripts/linux/observant/bench/k3-ai-cores.sh` times a detector on both kinds of K3 cores: 232 ms for our ONNX Runtime
  on the X100 cores, 100 ms for SpacemiT's provider on the A100 cores. ObservANT still runs on the X100 cores.
- `scripts/linux/observant/bench/half_precision.py` writes the half-precision model and fills in the `Clip` limits that
  SpacemiT's provider needs.

### 2026-12-22 — the Linux Pester run needs no image

- The pull request job that runs the Windows scripts' tests on Linux checks out the repository on the bare runner. It
  pulled the 39 GB family image first: nine minutes for a test run of ten seconds.

### 2026-12-22 — only valid addresses from another camera

- The Stream page asked and linked whatever another ObservANT named among its `peers`, and one string that was no address
  broke the page. It now uses only plain `http://` or `https://` origins, each once.

### 2026-12-22 — the licence list follows Renovate

- A pull request that moves a lock file or the OxidANT pin made the shipped licence list stale, and a person had to
  regenerate it. `licences-follow-renovate.yml` now commits the new list to Renovate's branch. The checks of that commit
  start with *Approve workflows to run* on the pull request.

### 2026-12-22 — the local Dart check formats packages/ too

- `Invoke-DartChecks.ps1` left out `packages/`, so a lane refused a file that the local check had passed.

### 2026-12-22 — newer OxidANT and ANThology

- The pins of OxidANT and ANThology move. The new OxidANT brings AWS-LC (its TLS now uses `aws-lc-rs`)
  and tract 0.23.11, so the third-party licence list is regenerated and `cargo-policy.json` takes over OxidANT's
  reviewed entries and licence texts for them.

### 2026-12-22 — lock file maintenance

- Renovate's lock-file update (the app's Dart packages and the firmware's crates), with the third-party licence list
  regenerated for the new versions.

### 2026-12-22 — the web chat ends a request it refuses

- When a server's answer is refused, such as an error chunk or a line over the limit, the web chat now aborts the
  request. Before, the response stayed open and the server went on generating. The fix is ANTfrastructure's; the hub
  pin and the copied `web/javascript/endpoint-generate.mjs` move to it.

### 2026-12-22 — the container wrapper is the hub's template

- `scripts/linux/run-in-container.sh` is ANTfrastructure's `run-in-container-sh` template, declared in
  `.antfrastructure-shared.manifest` so the shared-config check compares it. Only its `RUN_IN_CONTAINER_ARGS` line is
  this repository's: the `omni-build`, `omni-pub-cache`, `omni-oxidant-target` and `omni-sccache` volumes, as before.
- `submodule-pins.yml` stops pinning Pester 6.2.0; the hub's workflow reads `PESTER_VERSION` from its `versions.env`.
- The Pester suites run at the hub's `PESTER_VERSION` instead of a copied 6.2.0. `windows-arm64.yml`'s
  `ort-runner-suite` job is now ANTfrastructure's `cmake-product-pester.yml` on `windows-11-arm`. The x64 lane's suite
  step drops its `version:` line, and its named model-lock step reads the pin from the hub's `versions.env`.

### 2026-12-22 — Android gives the video window back

- Each new video texture on Android kept the native window of the one before, for example when the camera page tried a
  failed start again. The plugin now stops the old pipeline and releases its window first.
- `test-android-gstreamer-native.sh` compiles the plugin's Android pipeline code for Linux and runs it on real
  GStreamer, with stand-ins for Android's window, log and JNI strings.

### 2026-12-22 — a finer look, from ANThology

- The app takes ANThology's `editorialTheme`, still seeded by the chosen colour: flat surfaces with hairline outlines,
  tighter headings, one corner radius, 44 px buttons, slim scrollbars, and on a phone only the selected page's label.
- Every page fades in and rises a little when it is opened, and keeps its state and scroll position.
- A long page offers a button back to its top. The footer's links take 48 px taps, a footer heading wraps at large
  text, and the command palette filters as you type where it used to throw.
- The first visit no longer downloads Roboto's two italic faces (144 KB); Flutter slants Roboto itself.

### 2026-12-22 — the full run's web and arm64 findings

- The weekly run of all lanes found two tests that Chrome cannot run: one reads source files with `dart:io`, the other
  expected no serial port where Chrome has Web Serial. Both name their platform now, and a test on every pull request
  finds a file that reads through `dart:io` without saying so.
- The arm64 packages work on a clean Ubuntu, but their check failed on `libcamera`, which stays the host's on purpose.
  The workflow names it, and the hub's action lets it pass.

### 2026-12-22 — the AI pages start somewhere

- Chat, Agent, Images and Speech share one heading with a switch between them, and each build shows only what it runs.
  The two links above the chat are gone.
- An empty conversation says what to do first: the model to load and what it is good for, then questions to try. After
  the first message the model moves under *Model and settings*. A message typed before a model was there used to vanish;
  now the field is shut until something can answer.
- The agent answers in the chat's frame, under the question it was asked, and *New conversation* works for it too.
- The Images page keeps the picture, its boxes and what was found together, side by side in a wide window, and has an
  example picture. It used to draw the last picture's boxes over the next one. The build's figures are under *Technical
  details*.
- Every page that draws boxes names them in the page's language. Two names at the same corner stand one under the other;
  they used to cover each other.
- On the public site the rail starts with *Camera*: detection on the visitor's own camera. The figures and filters stand
  beside the picture, and until the first frame has been looked at the page says that the model loads. The page used to
  open on an ObservANT address and a stream that nothing there could send. Whoever has an ObservANT at home connects it
  in a closed line below. Its settings are no longer on that site's rail, for they work only on the camera's own page.
- The Images page leads to the live camera with *Detect on my camera*.
- An error says what happened and what to do, with the technical message small under it. When the browser's model
  cannot be planned, *Try again* asks once more.
- Fixed: with Qwen3 saved as the browser's model, a late answer for SmolLM2 could show SmolLM2's size.
- The Device page is in German and English throughout and says what the board is for. *Connect* waits for a port, and a
  browser that knows no board yet offers *Add a board* first.
- The rail's last entry but one is *Blog*, for it lists the posts; it was called *Homepage*, and the app opens on the AI
  page. Its cards and the layout of *About me* are ANThology's, which the blog at jonasheinle.de shows too.
- On a phone the bottom bar marks *AI* while the Images or Speech page is open. It marked *Stream*.
- The app opens in the visitor's light or dark scheme until they pick one. Its start screen and cookie notice are
  ANTfrastructure's shared ones and follow it, and the app bar links the documentation. The start screen stays until the
  first page is drawn, so no white page flashes in between.
- The installed web app turns with the device; it was locked to portrait.

### 2026-12-22 — the browser camera turns off when you leave it

- The image page's browser camera stops when you go to another page of the app. It no longer stays on when you leave
  or press Start twice while the browser is still asking, and switching cameras no longer runs two detection loops.
- A camera that fails to open, or to give a frame, now says why instead of stopping without a word.

### 2026-12-22 — the GPU installer profile extracts through the hub

- `profile_gpu_installers.py` checks and extracts the MSI and MSIX with the hub's `windows_installer_payload.py`, and
  both GPU scripts run processes through `windows_gpu_process.py`. `gpu_process.py`, its test and the profiler's own
  ZIP and disk checks are gone. The hub's MSI extraction also quotes a target path with spaces, which this copy did not.

### 2026-12-22 — on Android the last press on the Stream page wins

- Two quick presses on video sources no longer fight: the first one's failure used to replace the second choice. A
  stop during a slow start ends it too.
- The line under the picture says *Starting* and *Stopped*, not only *Playing* and *Paused*. It and the pipeline's
  error messages are translated.
- `PluginPipelineController` holds the pipeline's state and its fallback, which were the page's own code. Its tests
  need neither the app nor real time.

### 2026-12-22 — the catalog model tests have time to download

- The two `text_generate_test.dart` tests that fetch a released model get 5 minutes instead of the 30 s default. In the
  nightly Windows Debug build the Qwen3 test needed just over 30 s, and failed after the model had answered correctly.

### 2026-12-22 — on Android the Stream page notices a camera that stops

- While the page says *Playing* it asks the plugin every 2 s whether pictures still come. An error, the end of the
  source or 5 s without a frame ends that with a message and *Retry*. Android's camera source tells nobody when another
  app takes the camera, so the silence is the only sign.
- In the background the page gives the camera back, and it starts again when the app returns. If another app still holds
  it then, the page says so and offers *Retry*; no test picture takes the place of a camera that has played.
- Leaving the page during a slow start no longer freezes the app for up to 15 s. A stop or another source ends such a
  start at once, too.

### 2026-12-22 — the CI-image guard is the hub's

- The CI-image guard `require_container_run` is ANTfrastructure's `linux/scripts/lib/container-guard.sh`;
  this repository's copy is gone. The hub pin moves to `8077d38`, the first commit that has it.

### 2026-12-22 — every Pester run takes the hub's version

- `linux-x64.yml` and `windows-gpu-candidates.yml` run Pester at the hub's `PESTER_VERSION`. They had copied 6.2.0, and
  the hub has been at 6.3.0 since 2026-12-07.

### 2026-12-22 — profile builds measure the Rust core

- `flutter run --profile` builds OxidANT with Cargo's `profile` profile instead of `release`. The code is as optimised as
  before, and it can carry the timing probes that the *Profiling* page shows for each camera frame.

### 2026-12-22 — the Windows CMake presets inherit the hub's bases

- `windows/CMakePresets.json` includes ANTfrastructure's `KataglyphisPresets.json`, as the two C++ engines do. The six
  Windows presets keep every resolved value: the hub's preset census and CMake's own cache are the same as before.
- The nine `linux-*` presets are gone, with the build, test, package and workflow presets on them. Nothing used them,
  since Flutter builds Linux from `linux/`.

### 2026-12-21 — the MSI size reader is the hub's

- `profile_gpu_installers.py` calls the hub's `Get-MsiPayloadSize.ps1`. The copy here differed only by the hub's
  `-MaxBytes` parameter, whose default is the 4 GB the copy had fixed.

### 2026-12-22 — the browser's ESP32 page recovers by itself

- The list of boards follows plugging in and out, and why a link ended stays on screen.
- A link that ends by itself frees its serial port at once. A late frame no longer shows it as connected again.
- When a module fails to load, the next click loads it again; before, only reloading the page did.

### 2026-12-21 — googletest is pinned in the hub

- Both plugin test builds take googletest from the hub's `cmake/FamilyDependencies.cmake`, the same release archive and
  digest as before. The hub moves to `3c88216`.

### 2026-12-21 — the Windows app compiles again

- `record_windows` 2.4.0 relies on an implicit conversion that Flutter's `encodable_value.h` declares explicit, and clang-cl
  refuses it. `windows/cmake/FixRecordWindows.cmake` compiles a corrected copy and warns once a release no longer needs it.

### 2026-12-23 — skills link to their projects

- On the About me page a skill such as Rust or Flutter opens a small card with links to the repositories that use it.
  It is ANThology's card, as on jonasheinle.de. A test fails when a linked skill is missing from a profile.

### 2026-12-21 — the Windows lane saves its compiler cache

- `windows-x64.yml` asked `hashFiles()` whether the build had filled `D:\ws\.ci-cache`. That function sees only the workspace
  on the runner, so the answer was always no and the cache was never saved. A step now looks in the directory itself.

### 2026-12-17 — Cargokit re-synced from upstream

- `rust_builder/cargokit/` is fzyzcjy/cargokit at `6f7144d1`, which its `README` now names. Upstream carries the Gradle 9
  `ExecOperations` port and the `windows-arm64` target, so those two local patches are gone; it also brings the
  16 KB Android page size, riscv64 and HarmonyOS targets, toolchain alias resolution and the glibc option.
- Kept as local patches: the toolchain rustup resolves and a version pin counted as installed, the release `panic=unwind`,
  `CARGOKIT_PREBUILT_DIR`, the `project.layout` build directory, the `android-37.0` compile SDK, the POSIX
  `build_pod.sh`, the `process` block in `resolve_symlinks.ps1` and Renovate's `build_tool` versions
  ([platforms.md](docs/source/platforms.md#cargokits-rust-toolchain)).

### 2026-12-22 — every lane runs once a week, and has one badge

- Linux arm64, Windows, Android, web and the GPU candidates run every Saturday, not only when a commit asks.
- The README shows one badge per lane, with the result and date of its last run on `develop`. Some lanes had two that
  disagreed: a workflow's own badge never sees the runs that `on-request.yml` or the nightly start.

### 2026-12-17 — the hooks by absolute path

- `AGENTS.md` and `project-operations.md` set `core.hooksPath` by absolute path, `"$(git rev-parse --show-toplevel)/scripts/git-hooks"`: the hub's lint gates warn that a relative one runs no hook in a linked worktree.

### 2026-12-16 — speech to text on Linux: a clip, transcribed on this computer

- The AI page links to a speech page, Linux only for now. It records a 16 kHz, mono, 16-bit WAV clip with the `record`
  package (on Linux that runs `parecord` and `ffmpeg`) and shows the transcript that the Rust core's `transcribeWav`
  returns: Whisper base on the CPU, from OxidANT's `kataglyphis_speech`. The clip is deleted after the answer.
- Windows, the browser and Android follow once each is verified, in the owner's order.

### 2026-12-16 — the long pages are short ones

- ObservANT's page is split too: `observant.md` (what it does), `observant-install.md`, `observant-alerts.md` and
  `observant-packaging.md`. It names boards, not the machines they are.
- `platforms.md` keeps Linux, Android, Raspberry Pi and the web; `windows-builds.md` has everything about Windows.
- The Project Operations page keeps the gates, docs, releases and git hooks. New beside it: `linux-lanes.md`, `web-build.md`,
  `gpu-packages.md` and `licences.md`; dependency and bridge updates moved into `upgrade-guide.md`. Run logs and old
  measurements went; the git history keeps them.

### 2026-12-16 — CI runs in the family's three tiers

- Tier 1 (pull requests into `develop` or `main`, pushes to `develop`): the cheap gates and `linux-x64.yml`,
  whose clean-host package check moves to the nightly run. Every such workflow gets the family's
  concurrency group, so a newer push cancels an older run except on `develop`.
- Tier 2: `nightly.yml` at 01:41 UTC runs `linux-x64.yml` in full, `ort-license-mutations.yml`,
  `code-quality-report.yml`, the docs site and `windows-x64.yml` when `develop` moved, then `Nightly verdict`.
- The license mutations and the quality report skip their job on pull requests and pushes. They keep both
  triggers, on `develop` and `main` only, for the hub's consumer-lanes gate.
- `docs.yml` builds no site on a pull request or a `develop` push; the nightly run builds it, `main` publishes it.
- `codeql.yml` scans `actions` and `c-cpp` through the hub's reusable workflow on Sundays and on `main`,
  in place of GitHub's default setup.
- `on-request.yml` has a group per run that never cancels, so each lane's own group still decides which request wins.
- `docs.yml` has a group per ref that never cancels, so a publish never stops half-way.

### 2026-12-15 — the docs site uses the family's shared builder

- The README shows the newest release in its Release row, by the
  [family's versioning rule](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/docs/versioning.md).
- The site is built by the hub's markdown builder (`builder: markdown`, `api: dartdoc`): the README is the start page, its
  documentation table the cards and the sidebar, and the API reference sits under `api/`. It looks and works like every
  other docs site of the family.
- The README's documentation table is the only map of the guides; `docs/INTRODUCTION.md` is gone. A guide moves from
  `guide-<name>.html` to `docs/source/<name>.html`; the web app stays at `/app/`.

### 2026-12-15 — the x64 runner stamps the chain's DNNL files and ships the OpenMP runtime they import

- The images from ANTfrastructure PR #745 build the amd64 chain ORT with the DNNL execution provider, and the hub's
  `Copy-ChainOrtBeside` always stages `onnxruntime_providers_dnnl.dll` and `dnnl.dll`. G6 called the provider
  `STRAY … is not a stamped chain file` (hub issue #757), so no `ort-chain-stamp.json` was written either.
- The runner stamp (`WindowsOrtRunner.Common`, schema `ort-runner/4`) covers both files. `dnnl.dll` is no ORT-family
  name, so a host re-check hashes it separately.
- `Copy-RunnerDnnlRuntime` copies what the DNNL files import from the VS redist into the runner, `vcomp140.dll` from
  `Microsoft.VC*.OpenMP` included, through the hub's `Copy-PeImportClosure` over `Get-MsvcRedistSearchPath`; it
  refuses a runner whose `dnnl.dll` imports `vcomp140.dll` when no folder holds it. This needs the hub commit that adds
  `Get-MsvcRedistSearchPath`.
- A GPU installer proves the DNNL files and `vcomp140.dll` byte for byte like the other runtime files.
- `native-components.json` lists the DNNL provider under ONNX Runtime, `vcomp140.dll` under the VC++ runtime and a new
  oneDNN entry with its v3.0.1 `LICENSE` and `THIRD-PARTY-PROGRAMS`.
- The regenerated inventory also takes serde 1.0.230 from the OxidANT pin c38283ee moved: develop's `--check` failed
  on that input already.

### 2026-12-14 — local runs go through the CI image, with both sccache levels

- The hub pin moves from f856f6d54 to 0aa933283, whose `run-in-ci-image.sh` mounts the host's sccache S3 key, keeps
  a named disk-level volume, sets `RUSTC_WRAPPER` and `KATAGLYPHIS_IN_CONTAINER=1` by default; its
  `run-in-linux-container` action sets the marker in CI, and its git hooks run the lint gates in the CI image.
- `scripts/linux/run-in-container.sh` runs a command in the CI image on a Linux host through that runner, with the
  volumes `Invoke-LinuxLane.ps1` uses: build, pub cache, OxidANT's target and `omni-sccache`.
- `ci-container-run-{native-linux,android,web-linux}.sh` and `agentic-build.sh` refuse a host run through
  `require_container_run`; the hub's action and `Invoke-LinuxLane.ps1` pass `KATAGLYPHIS_IN_CONTAINER=1`.
  `test-require-container-run.sh` covers the guard.
- The four GNU presets in `windows/CMakePresets.json` use sccache instead of ccache.

### 2026-12-14 — permission_handler_windows comes from pub.dev again

- The `pubspec_overrides.yaml` git override of `permission_handler_windows` is gone: its fork no longer exists, so
  `flutter pub get` could not resolve. pub.dev's 0.2.6 and later carry the fork's clang-cl fix (`EncodableValue`
  around the request results, a `size_t` loop index), so the lock takes 0.2.8 from pub.dev (the owner's decision).
- Both Windows build scripts stop calling the hub's `Update-PermissionHandlerWindows`; it has nothing to patch in 0.2.6+.

### 2026-12-14 — Renovate moves the hub pin; the ORT Web loader retries its adapter

- Renovate moves `third_party/ANTfrastructure` from 3c5a45455 to f856f6d54. The sync script refreshes
  `web/javascript/ort-web-loader.mjs`: a first `requestAdapter()` that answers null is tried once more, and the
  probe reports `adapter_tries`.
- The hub's agents-drift gate now checks that every backtick path in `AGENTS.md` and the guides exists. The
  guides name hub and OxidANT files by their `third_party/` path, generated and deployed files by name and
  directory, and the Stream page's status line by its current file.

### 2026-12-08 — the playground's stream is proved on a fake server, cross-origin

- `test-web-endpoint-stream.js` runs the web endpoint reader in Chrome against a fake OpenAI server with CORS: words
  arrive as the body streams, and a stop ends the answer and closes the request. It runs in the web lane. The real
  server stays open (the owner's decision).

### 2026-12-08 — the ESP32-S3 firmware lane builds all three trees (TP-W1.7)

- `firmware.yml` builds `firmware/esp32-s3`, `firmware/esp32-s3-probe` and the EYE app in the family image's toolchains
  (CON309). The EYE app builds with ESP-WHO's lock (esp-dl 3.2.4, BSP 5.0.2, esp32-camera 2.1.4); the 3.3.13 patches
  are gone, by the owner's decision. It runs by hand until the image rebuild carries the toolchain (CON309).

### 2026-12-08 — the backlog names what each open item waits for

- The hardware, CI-runner and owner-decision items are blocked, each with what it waits for (the owner's decision of
  2026-12-08). TP-W8.10 is done by hiding the AI and Images pages on the board, as TP-W8.7 does. The thinking text
  reaches the app (OxidANT #86, OmniAccelerANT #89).

### 2026-12-08 — the on-request lanes show their last result (TP-W10.7)

- `on-request.yml` ends with a `badges` job on develop: it writes each lane that ran as `badges/<lane>.json` on
  the new `gh-pages` branch, and the README's *On request* badges read those files through shields.io.
  `scripts/linux/ci/publish-lane-badges.sh` does the writing; `test-lane-badges.sh` checks it.
- The hub's `readme-badges.json` takes `endpoints` (ANTfrastructure #607).

### 2026-12-08 — Hailo is experimental (TP-W10.4)

- The support matrix and `platforms.md` § *Hailo* state the owner's decision: opt-in on x64, never picked by `auto`,
  no silent CPU fallback, proven first on the Pi 5 AI HAT+ 2.

### 2026-12-08 — the playground names how much a model thought

- The figures under an answer add `N characters of thinking` from `done`'s `thinkingChars` (ANThology #16).

### 2026-12-08 — camera-streaming.md is six pages (TP-W10.7)

- The ObservANT package, the Windows ObservANT, the WebRTC pipelines, the Rust webcam inference and the performance
  notes are pages of their own, each in `generate-docs.sh`'s list. Every link into them moved with them.

### 2026-12-08 — the web endpoint reader replays the tool-call contract (hub CON308)

- `test-endpoint-tool-calls.sh` runs `endpoint-generate.mjs` in node over the hub's
  `openai-tool-calls.json`: 9 requests, 6 whole answers and 5 streams. The web lane runs it.

### 2026-12-08 — the browser checks its storage before the 141 MB model (TP-W8.4)

- The inference worker compares the missing model files with `navigator.storage.estimate()` before it fetches.
  Too little room ends the load with `storage-quota`, and the AI page says so as a failed save.
- Loading a model asks `navigator.storage.persist()`, so the browser keeps the cached model under pressure.
- `test-web-text-generation.sh` loads the tiny model under a 1 kB quota in Chrome and requires the refusal before
  any model fetch.

### 2026-12-07 — Android detects on the camera's frames (TP-W5.3)

- The Android pipelines tee their RGBA frames into `appsink name=frames`, unscaled. The APK's GStreamer has no
  `videoscale`, so `setPipeline` now refuses a pipeline whose parse names a missing element. Before, it played
  half-linked. The plugin
  gains `latestFrame` (JNI, Kotlin, channel) and `detectorModel`. `detectorModel` copies the APK's `assets/models/`
  to the files directory. The copy is written beside the target and then renamed, and it is redone after an update.
- The Stream page runs `AndroidFrameDetection` while it plays. It names the APK's model with `useAppModel` and
  sends the newest frame to `detectFrame` twice a second, one frame at a time. The boxes go over the picture with
  the desktop's `DetectionOverlayPainter`, and the engine shows beneath it.
- The APK stages the image's `libonnxruntime.so` even without GenAI. `lane-android.sh` fetches the detector into
  `build/apk-models/models`, and Gradle adds that folder to the assets.
- `check-apk-on-emulator.sh` waits up to 120 s more for a `frame detection:` line. With `libonnxruntime.so` in the
  APK, that line must say ORT on xnnpack or cpu.
- OxidANT moves to #79 (`use_app_model`, `detect_frame`, Android chain ORT), which now includes #78.

### 2026-12-07 — the Device page reaches the ESP32 over Web Serial (TP-W8.5)

- The web build routes the Device page. `web/esp32/esp32-serial.mjs` frames with OxidANT's
  `kataglyphis_esp32_proto_web` and keeps the desktop link's handshake and idle rules; **Add a board** grants a
  port through the browser's chooser. Without Web Serial the page refuses instead of offering a port.
- `omni_esp32_proto_web` stages the wasm module into `web/esp32/`; the web lane runs
  `test-web-serial-link.sh`. OxidANT moves to the TP-W8.5 branch, which adds the crate.

### 2026-12-05 — the README keeps to the family's README rule

- The README is one paragraph, six highlights (ten merged), quick start and the documentation table again.
  The Renovate and licence paragraphs and the *GPU package candidates* section leave it for the pages that
  held them: `upgrade-guide.md` (which gains the apply and Windows-selection facts), `project-operations.md`
  § Quality gates and `install.md` § GPU variants, each linked from the table.

### 2026-12-02 — sqlite3 3.9.2 with its sqlite3.wasm

- `sqlite3` 3.9.2 (floor `^3.9.2`) and ANTfrastructure at 0426bc644, whose `SQLITE3_WASM_VERSION` is 3.9.2: the
  package, `web/sqlite3.wasm` and the hub pin move together. The licence inventory follows the lock.

### 2026-12-02 — the Windows GPU installers get their own identity

- The NVIDIA and AMD MSI and MSIX install beside the CPU ones and remove alone: each variant has its own
  UpgradeCode, product name (`OmniAccelerANT NVIDIA`, `OmniAccelerANT AMD`), Program Files and Start menu folder,
  registry key and MSIX identity (`Kataglyphis.OmniAccelerANT.NVIDIA`, `.AMD`), all from
  `Get-WindowsInstallerIdentity` (TP-W3.8). The CPU package keeps its identity, so it still upgrades in place.
- `Test-OmniAccelerANTInstallers.ps1 -OrtProvider` checks the variant's MSI properties and MSIX identity.

### 2026-12-02 — the web agent on the endpoint, and `/ask`'s act on the Stream page

- OxidANT at 1feed7c0 (`/ask`'s settings act and thinking off for agent turns, TP-W6.8; `agentRun` on an
  endpoint) and ANTfrastructure at 33b5d4d63 (CON339: `endpoint-generate.mjs`, now taken as
  `web/javascript/endpoint-generate.mjs`). `src/api` changed only in a struct literal, so `lib/src/rust/` stays.
- The web's Agent tab runs on the configured endpoint while no browser model is loaded, through the hub's
  endpoint generate in the worker; a loaded model answers first, and the panel names who answered (TP-W6.11).
- The Stream page's questions show an act `/ask` waits on, with Approve and Deny to `/ask/approve`, and name
  `answered_by` and `model` under the answer (TP-W6.12).
- `test-web-text-generation.sh` runs an agent on a fake endpoint before any model loads.

### 2026-12-02 — the Windows integration test runs its tests, and a failing one fails the step

- `text_generate_test.dart` and `performance_test.dart` init the bridge through `initRustLibOnce`, as the other
  integration files do. In `desktop_test.dart` the text file's own `RustLib.init` came after an earlier file's, so its
  setUpAll threw "Should not initialize flutter_rust_bridge twice" and no test ran (runs 46594130152, 46760309640).
- `Invoke-WindowsIntegrationTest.ps1` reads the app's test log: `flutter drive` exited 0 after that setUpAll failure.
  A failure count, "Some tests failed." or no passing test now fails the step. `IntegrationTestLog.Tests.ps1` holds the
  failed run's log and a passing one.

### 2026-12-02 — the browser's agent loop, llguidance and the Qwen3 picker

- OxidANT at d86529c6 (llguidance and the agent loop in `kataglyphis_text_web`, TP-W6.7) and ANTfrastructure at
  b0e51e0e8 (CON316: `ort-web-generate.mjs` applies a grammar's token mask); `web/javascript/ort-web-generate.mjs`
  re-synced. `src/api` is unchanged, so `lib/src/rust/` stays. `assets/licenses/` regenerated for the new wasm
  crates; OxidANT's `instant` shim takes the workspace licence (`cargo-policy.json`).
- The inference worker runs each turn through `text_web`'s `WebChat` and OxidANT's `text-web-agent.mjs`, which
  `omni_text_web` now ships into `web/text/`. A JSON schema or a forced call runs under llguidance; the `done`
  reply carries `tool_calls`. New steps `agent` and `agentDecide` run the agent loop in the worker.
- The web build gets the Agent tab on the browser's loaded model, with the same `AgentRunView` and Approve. The
  read tools answer as on a target without their data; the new act `set_observant_settings` POSTs to the page's
  ObservANT `/settings` after Approve (TP-W6.4).
- The browser panel has a model picker, SmolLM2 by default and Qwen3-0.6B; the choice is saved as `browserModel`.
  `build-docs-site.sh` mirrors Qwen3's lock rows again, after SmolLM2 (TP-W6.10).
- `test-web-text-generation.sh` wants the tiny model's schema answer `7`, three agent runs (approved, denied, a
  read tool) and Qwen3's call from the turn's `tool_calls`.

### 2026-12-01 — the agent's camera needs the Stream page; Android's Agent tab waits; Qwen3 off the site

- `start_camera` answers a tool error unless the Stream page is open; `WebcamControl` no longer runs a session without
  a texture.
- The Agent tab is hidden on Android until local text runs there (TP-W2.4).
- `build-docs-site.sh` no longer mirrors Qwen3-0.6B; its lock rows stay for `OMNI_WEB_TEXT_LLM=qwen3` until the model
  picker lands (TP-W6.10). The browser tool round checks the `get_weather` call, never token ids.

### 2026-12-01 — the AI page's agent mode, with Approve before every act

- OxidANT at cbff6047 (the agent loop, its Rust read tools, each generation's time budget, Qwen3-0.6B in
  `llm.lock`) and ANThology at c4851eed (the agent run widgets); `lib/src/rust/` regenerated.
- The AI page gets an Agent tab on Linux, Windows and Android. Dart registers the acts (`start_camera`,
  `stop_camera`, `set_detection_classes`, `set_detection_threshold`, `clear_detection_history`,
  `set_esp32_led`); a target that cannot run one does not offer it. An act runs only after Approve in
  `AgentRunView`. The run uses a downloaded Qwen3-0.6B, else the endpoint, and names which one answered
  ([ai-playground.md](docs/source/ai-playground.md#agent-mode)).
- `WebcamControl` shares the threshold, classes and session between the Stream page and the acts.
- `integration_test/agent_test.dart` runs on the Linux lanes and in `desktop_test.dart`: a scripted endpoint's
  read, approved act and denied act in order, and the tiny model's forced read. A reordered script fails it.

### 2026-12-01 — Qwen3-0.6B in the browser

- `scripts/web/text-models.lock` locks ModelANT's `qwen3_0_6b-v1` (the int4 cpu export, its LICENSE and NOTICE), and
  `build-docs-site.sh` mirrors it after SmolLM2, which stays the default. The inference worker picks a text model by
  `model` and passes `tools` to the template ([browser-port.md](docs/source/browser-port.md#text-ai)).
- In Chrome on ORT Web's CPU build, Qwen3 answers ModelANT's Paris case with its exact ids and calls `get_weather` for
  Paris, at 4 to 5 tokens/s on a Ryzen 9 9950X. `OMNI_WEB_TEXT_LLM=qwen3` runs it in `test-web-text-generation.sh`.

### 2026-12-01 — the CUDA candidate's GenAI passes G6, the Windows parity fixture an 8.3 TEMP

- `check-bundle-closure.sh` hands the ORT census `--library-path lib/glibc:lib` for every GPU bundle, not only AMD:
  `:latest-nvidia`'s `libonnxruntime-genai.so` names only `/usr/local/lib/onnxruntime-gpu/lib`, so the NVIDIA
  candidate failed `UNRESOLVED /lib/libonnxruntime-genai.so` (run 46609023466). `test-check-bundle-closure.sh` covers it.
- `test_gpu_detector_parity.py` resolves its temp root, since the checker resolves the stage and the runner's TEMP is
  `RUNNER~1` (run 46609028255).

### 2026-12-01 — the Windows Dart format gate fits cmd.exe's command line

- `Build-Windows.ps1` passes the tracked `.dart` files to `dart format` in batches under 7000 characters
  (`Split-CommandLineBatch`): `dart` is `dart.bat`, and at 183 files the single call passed cmd.exe's 8191-character
  limit (`The command line is too long.`, hub issue #462). `DartFormatBatch.Tests.ps1` covers the split and the wiring.

### 2026-12-01 — the native Images page opens a file dialog

- `NativeImageDetectionPage` takes its picture from the system's file-open dialog through ANThology's
  `FileActions.pickFile` (`file_selector`: GTK on Linux, `IFileOpenDialog` on Windows); the typed path field is gone.
  The web Images page uses the same call, whose file input moved from `image_file_picker_web.dart` into ANThology;
  only the drop listener stays here (`image_drop_web.dart`).
- `image_detection_test.dart` answers the dialog with `anthology_test_support`'s `FakeFileActions` under a
  `FileActionsScope`, since Xvfb cannot drive a native dialog. ANThology f32e78e.

### 2026-12-01 — only the owner's GPU receipts count, and no self-hosted GPU jobs (TP-W3.1)

- `gpu-promote` reads each `gpu-receipt.yml` run's `actor` and `triggering_actor` and takes the newest receipt both
  name as `github.repository_owner`; `pick-gpu-hand-receipt.py` names every other run in the log, and a tuple without
  an owner receipt fails. `test-gpu-receipt-promotion.py` covers a newer foreign receipt, an owner rerun of a foreign
  dispatch and malformed run lists.
- Both candidate workflows lose the `gpu-profile` jobs and the `self-hosted-gpu` input, Windows also
  `amd-device-index` (owner: no self-hosted runners); the hand commands keep `gpu-receipt-profile.sh` and
  `Test-GpuPackageProfile.ps1`.

### 2026-12-01 — a native Images page on Linux and Windows (TP-W5.1)

- `/imageDetection` on the desktop is `NativeImageDetectionPage`: a typed image path, decoded by the engine and
  detected by the bridge's `detectRgba` with every class, boxes at 0.4 or more, class names in German too. Android
  hides the AI page's link; its APK has no model.
- `integration_test/image_detection_test.dart` opens the page in the real app and finds two cats in OxidANT's
  `two_cats.jpg`: the Linux lane under Xvfb, both Windows lanes through `desktop_test.dart`.

### 2026-12-01 — the AI page downloads its language model (TP-W2.2)

- On Linux and Windows the local source lists OxidANT's `llm.lock` models with their sizes and downloads one into the
  support directory, with progress and cancel; the archive is checked by SHA-256 before it is unpacked, and a
  failed check deletes it and says so. The typed *GenAI model directory* field is gone (F5). OxidANT a16bbcc5
  (`kataglyphis_text::download`, `text_model_*` bridge functions), bindings regenerated.
- The text integration test serves the tiny model as an archive, refuses it with a changed byte and decodes it
  whole, and lets the app download SmolLM2-135M from the catalog; the Linux and Windows lanes no longer fetch it.
- The web build words a failed SHA-256 check of its browser model the same way, and `test-web-text-generation.sh`
  refuses a mirror with a changed byte.

### 2026-12-01 — a user install-and-run guide (TP-W10.3)

- `docs/source/install.md`: each release file and where it installs, first start of the .deb, AppImage, flatpak,
  tarball, MSI and MSIX, the MSIX's per-build test certificate, `--onnx-check`, the camera, the AI page's model and the
  GPU variants (opt-in, unverified until receipts, one Windows identity until TP-W3.8). In `generate-docs.sh`'s page list.

### 2026-12-01 — a parity manifest and the support matrix (TP-W1.6, TP-W10.1)

- `docs/parity.toml` maps 11 targets × 26 feature IDs (C1-C10, A1-A8, F1-F8) to a test, a test plus the row for the
  rest, a backlog row, or an n/a the owner approved. The hub's agents-drift gate fails a missing cell, an untracked
  test, a gap whose row is closed and a `docs/source/support-matrix.md` cell the manifest contradicts.
- The support matrix page replaces overview.md's feature table and platform summary; the README links it. TP-W1.9
  collects the cells no other row closes.

### 2026-12-01 — GPU receipts are hand runs, and a release promotes only receipted bytes (TP-W3.1)

- `scripts/linux/gpu-hand-receipt.sh RUN nvidia|amd` and `scripts/windows/Invoke-GpuHandReceipt.ps1 -RunId RUN -Vendor
  nvidia|amd` download a run's GPU candidate by artifact ID, profile it on the GPU against the CPU and file a
  `gpu-model-inference` receipt through the new `gpu-receipt.yml`. No self-hosted runner: the `gpu-profile` jobs run only
  with `self-hosted-gpu`.
- With `verify-gpu` both candidate workflows upload a producer receipt; Windows gains a clean-host job (the hub's
  `windows-clean-gpu-check`). Neither uploads `omni-accelerant-gpu-*` any more.
- `release.yml` drops the `gpu-receipts` gate for `gpu-promote` (environment `gpu-receipts`): the hub's
  `resolve-gpu-producer` and `stage-gpu-artifact` stage a GPU package only when its clean-host and hand receipts name
  its bytes. `test-gpu-receipt-promotion.py` dry-runs that with fake packages.
- Runbook: `docs/source/project-operations.md` § *GPU receipts*.

### 2026-12-01 — `/app/` publishes only a commit the browser suites passed (TP-W0.3)

- `docs.yml` passes the hub's new `await-green-jobs: web / Flutter web build`: a push whose web lane failed or did not
  run (no `[ci web]`) publishes nothing, so the site and `/app/` stay as they were. Hub fadf44e9f.

### 2026-12-01 — the licence inventory lists llguidance's crates (TP-W2.1)

- The 50 Rust crates llguidance 94fa3912 builds into GenAI's library, with their original texts: the generator stages
  `scripts/licenses/vendor/llguidance/`, upstream's manifests and Cargo.lock with GenAI v0.19.0's workspace patch, for the
  four desktop targets with feature `rayon`, as GenAI's Corrosion build does.
- The vendored lock carries hub CON333's bumps, anyhow 1.0.103 (RUSTSEC-2026-0190) and crossbeam-epoch 0.9.20
  (RUSTSEC-2026-0204), and drops `instant`, which only the unused `wasm` feature pulls in (RUSTSEC-2024-0384).

### 2026-11-30 — the installed Windows packages decode the tiny GenAI model (TP-W1.3, first half)

- `Test-OnnxSelfCheck.ps1 -TextModel` runs `--text-check` with every installed MSI and MSIX on x64 and arm64, and
  a missing model must exit 1. Both lanes write the model with the hub's `tiny-genai-model.py`, which needs only the
  standard library.

### 2026-11-30 — installed Linux packages decode text and detect on a clean host (TP-W1.4)

- `omni_accelerant --text-check <dir>` decodes the hub's tiny GenAI model greedily on the CPU and exits 0 only for
  `defg`. The release lane runs it on the bundle (gate `text check`, wiring in `test-text-check.sh`), and the
  clean-host job runs it and `--detect-check` with every installed `.deb`, AppImage and tarball, from the lane's new
  `clean-host-fixtures` artifact.
- Hub b8e936408: a bundle with GenAI no longer fails the ORT wheel licence match.

### 2026-11-30 — the desktop packages carry the chain GenAI (TP-W2.1)

- Linux bundles `libonnxruntime-genai.so` beside ORT in `bundle/lib`; the x64 and arm64 Windows runners stage
  `onnxruntime-genai.dll` after the ORT with the hub's `Copy-ChainGenAiBeside` (hub 3ee2221af), and the runner stamp
  covers it. Its licence texts and llguidance's are in the third-party inventory.
- OxidANT a1a95cda loads the verified chain ORT by path before GenAI opens one by bare name.

### 2026-11-30 — the installed Windows packages run the detector (TP-W1.1)

- `windows-x64.yml` and `windows-arm64.yml` pass `-CheckOnnx -DetectImage two_cats.jpg` to
  `Test-OmniAccelerANTInstallers.ps1`: the installed MSI and MSIX each run `--onnx-check`, then `--detect-check` must
  find two confident cats in OxidANT's photo and exit 1 on a blank image, as the Linux lane does.
- `Test-OnnxSelfCheck.ps1 -DetectImage` runs both on the CPU with only Windows on PATH; the blank frame is the hub's
  `New-TransparentPng`. `OnnxSelfCheck.Tests.ps1` covers a miss, a phantom box and the lanes' wiring.

### 2026-11-30 — target parity, milestone 0: no release before GPU receipts, /app/ after a green pipeline

- The owner's target-parity plan is in `BACKLOG.md` § *Open — target parity*, with the decisions of 2026-11-30.
- `release.yml` gains a `gpu-receipts` job ahead of every lane: a release fails at once until each GPU package has a
  hardware receipt the release can promote (TP-W3.1). A dry run passes it.
- Linux arm64 NVIDIA has no candidate any more: no device proves it (owner). `linux-gpu-candidates.yml` offers
  `nvidia-x64` and `amd-x64`.
- `docs.yml` publishes the site and `/app/` only after every other push run of the commit is green, and never a
  commit the branch moved past (the hub's `await-green`).
- Dart coverage is back over the 96 % floor (96.3 %): `test/native_build_test.dart` covers the native stubs, the
  camera types and the text client's browser branch.
- Stale docs fixed: GPU candidates and releases, the browser's local models, Windows' default device and llguidance,
  the AMD evidence, `/healthz`'s backend fields, the lane tables, and text from before AccelerANTgine left.

### 2026-11-28 — the AI Playground runs SmolLM2 in the browser (browser port step 11, slice 3)

- On the web the playground's *Local* source is the default: ModelANT's int8 web export of SmolLM2, mirrored to
  `/app/models/` from `scripts/web/text-models.lock` with the hub mirror's new `--genai`. The page shows the
  141 MB download, the build it would run on and an English-only notice, and loads only on *Load model*; each file
  is checked by SHA-256 and kept in Cache Storage. iOS or under 4 GB of `navigator.deviceMemory` warns.
- The inference worker gains `planText`, `loadText` (with progress), `generate` (one message per token, then
  `done` with `stop_reason`) and `cancel`, on the hub's `ort-web-generate.mjs` (shared asset
  `web-ort-generate-mjs`) and OxidANT's `kataglyphis_text_web`, built into `web/text/` by `omni_web_app_build`.
  WebGPU only on a real adapter, else the CPU build; *Advanced* holds temperature, top-k, top-p, seed, length and
  the backend. A JSON schema is refused visibly.
- The hub pin moves to 4de62003 (the mirror's `--genai`) and the OxidANT pin to 3fbb6a38; the native
  inventory lists `kataglyphis_text_web`'s 91 wasm32 crates; the web inventory knows the module and a `genai` model's files.
- Tests: `test/browser_text_test.dart`, `test/text_engine_web_test.dart` (Chrome, also dart2wasm) and
  `scripts/linux/tests/test-web-text-generation.sh` in the web lane.

### 2026-11-28 — browser port step 3 recorded: vision_core as wasm in OxidANT

- Step 3 landed in OxidANT on 2026-11-24 (ebee710, 33ba88e) and the pin here took it in 22c1342, but the BACKLOG
  step stayed open. It now names the work: `crates/vision_core_web`, `scripts/linux/vision-core-web.sh` with
  ModelANT's contract in node bit for bit against native, the gating CI step and the wasm32 clippy in
  `fmt-clippy`. `browser-port.md` § *Pre- and postprocessing* links OxidANT's test page for that check.

### 2026-11-28 — the Images page detects on the visitor's own camera

- Browser port step 7. The Images page has a camera view: it opens the browser camera, lists the cameras,
  sends one frame at a time to the inference worker and draws the boxes over the video, with fps and ms.
- The worker's new `detectFrame` step takes a transferred `ImageBitmap` and runs the same steps as `detect`.
  `detect` and `detectFrame` share one function from the pixels on.
- A refused camera names its reason in English and German: no secure page, refused, no camera, in use,
  overconstrained, or the browser's own message.
- Tests: `camera_detection_view_test.dart` (the loop, the refusals, stop) and a Chrome case proving the frame
  is transferred, not copied. `check-web-camera.sh` now runs in the web lane.

### 2026-11-28 — the browser app detects in a still image on the ORT Web build it can run, and says why

- The Images page (`/imageDetection`, linked from the AI page) takes a picked or dropped image to the new module
  worker `web/inference/inference_worker.mjs`. It decodes the file to RGBA, preprocesses with OxidANT's
  `vision_core_web` (`web/vision/`, which `omni_web_app_build` now builds with OxidANT's contract check), runs
  DEIM-D-FINE-N and decodes the boxes and COCO labels there, so only results come back. The page draws them with
  their scores and the ms per image. The rail keeps six entries: a seventh overflowed the phone's bottom bar.
- The worker runs the hub's loader (`web/javascript/ort-web-loader.mjs`, shared asset `web-ort-loader-mjs`): JSPI
  with JSPI and a WebGPU adapter, Asyncify with the adapter alone, the CPU build otherwise. It checks the ORT files
  and the model (`models/manifest.json`, the hub mirror's format) by SHA-256 before ORT sees them. The panel shows
  the build and its hash, the ORT version, GPU or CPU, the reason in English or German, the adapter (SwiftShader
  marked software), isolation, threads, whether the files matched, the model's release and SHA-256 and the nodes on
  the provider. Opening the page plans only: nothing of the build is fetched before the first image.
- `lib/src/inference/` holds the interface, a native stub that refuses with `not-web`, and the web part, which
  talks to the worker in JSON strings so dart2js and dart2wasm pass the same values. `build-docs-site.sh` stages
  the image's ORT Web builds into `/app/ort/`.
- Proven on the Pi: the panel, the page and the parsing in the VM; the web binding against real module workers in
  Chrome under DDC and dart2wasm (step 4's files; step 5's additions are not run yet). The step 4 worker in Chrome
  157 with ORT 1.31.1 (arm64 wasm, npm bundles) chose and loaded JSPI, Asyncify (JSPI hidden), CPU for no adapter
  and for no WebGPU, JSPI on one thread without isolation, and refused `unverifiable` on an insecure origin; the
  same in `test-web-inference-fallbacks.sh` against the hub check's stand-in ORT. Not run yet: the vision module
  build from this repo, `test-web-image-detection.sh` (two cats on CPU and JSPI, compared by the hub's
  comparator), the whole Dart suite after step 5, the lint gates and the web lane.

### 2026-11-28 — the showcase's model is mirrored to /app/models/ and checked live by its bytes

- `build-docs-site.sh` runs the hub's `mirror-app-models.py` right after it copies the app into `doc/api/app`:
  DEIM-D-FINE-N and its LICENSE and NOTICE from OxidANT's `models.lock` land at `/app/models/<sha256>/<file>`,
  with `/app/models/manifest.json` for the still-image page (browser port step 6). It runs before anything that
  lists the app's files, so the web license inventory sees the models. The mirror fetches through the hub's
  `fetch-data-lock.py` and refuses bytes that differ from the lock or a model without its license texts.
- The hub's `live-check` job after each publish finds that manifest in the published tree and downloads each
  mirrored file, comparing its SHA-256, so a page the host serves in a model's place fails the run.
  `browser-port.md` § *Models* and *Hosting* and the BACKLOG's step 6 say so; the browser's own fetch and hash
  check stay with steps 4 and 5.

### 2026-11-28 — the remote panel names ObservANT's read_origins

- OxidANT 06f0f63 gave ObservANT `read_origins`, origins that may read status, visits and pictures without
  being listed as cameras (owner decision). The remote panel's unreachable text, in English and German, now
  names that list for the page's origin instead of `peers`, as do browser-port.md and the remote check's
  fixture comment.

### 2026-11-28 — the web Stream page asks an explicit ObservANT address and says what blocks it

- Browser port step 9. The web build's Stream page has an ObservANT address field. Empty, the page asks
  the ObservANT that served it, as before. Filled, `observant_api_web.dart` sends every request, picture and
  clip link there. The address is checked as an `http(s)` origin and kept in the browser's local storage;
  native builds keep their stub. Before a request the page decides what the browser would do. An https
  page and an http address get the mixed-content notice and its two ways out, with nothing sent. An address
  more private than the page asks for Chrome's Local Network Access: the panel tells the visitor to choose
  Allow, waits up to 60 s, and names a refused permission and where to change it. The status has typed
  errors: unreachable (with the page origin ObservANT's `peers` must list), timeout, an error status with
  ObservANT's reason, and an answer that is not ObservANT. `check-web-browser.sh --remote` runs it in
  headless Chrome against a fixture ObservANT: an http page connects, an https page refuses an http
  address unsent, a denied permission refuses unsent, and the same public page connects once it is granted.
  The web lane runs it after the other browser checks.
  [browser-port.md](docs/source/browser-port.md#remote-modes) § *Remote modes*.

### 2026-11-28 — the web build's licenses page lists what `/app/` ships

- `scripts/licenses/web-license-inventory.py --write --app <dir>` writes `assets/web-licenses/index.json` and its
  text chunks into a built web app. Every component comes from what the directory ships: the Dart packages from the
  build's own `dart2js.d` and `dart2wasm.d` with their `NOTICES` blocks (39 on the 2026-11-24 build, where `NOTICES`
  names 175), the Flutter engine's notices, the crates of each wasm module, each ORT Web build from
  `ort/manifest.json` with its `LICENSE`, `ThirdPartyNotices.txt` and probe license, each model from
  `models/manifest.json`, and the app's files, fonts, `sqlite3.wasm` and `gstwebrtc-api` from
  `scripts/licenses/web-components.json` with pinned upstream texts. A shipped file without an entry, an entry
  without a file, bytes that differ from a manifest and a compiled package without a text fail it.
  `omni_web_app_build` and, as its last step, `build-docs-site.sh` run it. On a copy of the 2026-11-24 `/app/` it
  lists 142 files in 144 components: the app, the engine with 65 notice texts, 39 Dart packages, the Rust core and
  `sqlite3.wasm`, 94 crates, six fonts and `gstwebrtc-api`.
- On the web the licenses route shows that inventory, grouped, with each component's files and texts loaded on
  opening, in English and German; native builds keep ANThology's page.
- The native inventory records `wasm_roots` per crate and the wasm32 closure of `kataglyphis_vision_core_web` (29
  crates; its own crate takes OxidANT's workspace `LICENSE` in `cargo-policy.json`), so the web inventory lists each
  wasm module's crates.

### 2026-11-28 — the x64 Debug job runs the ASan + UBSan plugin gtest it builds

- The `clangcl-debug` build compiled `kataglyphis_native_inference_test` with ASan and UBSan, but no step ran it:
  the hub's sync to the host skips a preset's CMake tree and every pdb. `Invoke-PluginGTest.ps1 -StageTo` copies
  the exe and its pdb into a tree `-BuildDir` can name, `Build-Windows.ps1` stages a preset's gtest into
  `build/windows/x64/plugin-gtest/<preset>`, and `windows-x64.yml`'s Debug job runs it on the host against the
  `…-Debug-app` runtime (flutter_windows.dll and the staged ASan runtime) with `UBSAN_OPTIONS=halt_on_error=1`.
  `PluginGTestStage.Tests.ps1` covers the staging; dropping the exe or the pdb copy fails it. On-request run
  46132511591 staged it and passed 13 of 13 under the sanitizers.

### 2026-11-28 — the Android emulator check requires a source that plays

- `check-apk-on-emulator.sh` passed an app whose GStreamer initialised while no source ever reached PLAYING. It
  now requires `play set_state(PLAYING): SUCCESS`, waits 45 s instead of 20 (two failing sources may wait 15 s
  each before `videotestsrc` plays) and names the first PLAYING's time in its OK line. On the emulator of on-request
  run 46132772625 the app played at 10:24:26.298 and stayed up the 45 s; `test-check-apk-on-emulator.sh` adds the
  case of an initialised plugin with no source playing.

### 2026-11-28 — the Linux plugin's ELF hardening is a release gate, and a red Linux lane keeps its uploads

- The native Linux lane's bundle checks run the hub's `verify-elf-hardening.sh` on
  `libkataglyphis_native_inference_plugin.so` as a library: RELRO, BIND_NOW and the stack protector's
  `__stack_chk_fail` import. It takes `no-fortify`: `Hardening.cmake` compiles the plugin with `_FORTIFY_SOURCE=3`,
  but nothing it calls can be bounded, so the shipped plugin of Linux x64 run 46082263143 has no `__*_chk` import and
  fails the fortify check while it passes the other three. `test-plugin-elf-hardening.sh` reads the spec out of
  the lane and runs it on a hardened fixture library and one each without BIND_NOW, the stack protector or RELRO.
- `reusable-linux.yml`'s three uploads (Dart coverage, the tar, the packages) run unless the job was cancelled, so
  a lane that fails a gate after packaging still uploads what it built.

### 2026-11-28 — the Linux texture refuses a wrapping size, and the web lane, a gate and two tests do what they say

- `test_profile_gpu_installers.py`'s only case that runs `Get-MsiPayloadSize.ps1` on a real MSI waited for
  `OMNI_TEST_PWSH` and `OMNI_TEST_MSI_VALID`, which nothing sets, so it skipped on every run and a reader querying a
  `Files` table stayed green. It now runs wherever Windows and `pwsh` are, through the hub's
  `Test-WindowsInstallerPayloadFixture.ps1 -AdditionalReader`, which builds a 595-byte `File` table through the
  Windows Installer COM object and requires 595 from this reader too. The `Files` mutant and a reader that counts
  records instead of summing sizes both fail it now; against the old case the `Files` mutant left the suite green.
- `settings_asset_paths_test.dart` kept a `filePath` only under `assets/`, and every `filePath` in
  `blog_settings.json` is `packages/anthology/...`, so it never checked the blog pages' markdown, only the one zip
  the `docsDesc` entries name. It now takes `packages/<name>/` keys and looks them up in that package's root from
  `.dart_tool/package_config.json`, an unknown package counting as missing. Two cases hold it: every `filePath` in
  `blog_settings.json` is collected, and on a fixture package config a missing package file and an unknown package
  are named while a present file is not. No Flutter SDK was at hand, so CI's Dart run is their first.
- The Linux texture sized `create` and `knt_push_frame` as `width * height * 4` in `size_t`, which wraps to 0 at
  2^31 x 2^31: `malloc(0)` handed back a block the queued colour then overran on the raster thread, and a push of
  that size copied nothing and reported a frame. `my_texture_frame_bytes` returns 0 for a zero side or a count
  `size_t` cannot hold; `create` answers `bad_args` for it and `create_failed` when the allocation fails, where
  `my_texture_new` now returns `nullptr`, and `knt_push_frame` answers `KNT_BAD_ARGUMENTS`. The Windows
  `BufferBytes` and `knt_push_frame` follow, so the ABI stays one: the shared case
  `TextureAbi.ASizeWhoseByteCountWrapsIsRefusedAndChangesNothing` failed on both textures before (Linux returned
  `KNT_OK`, Windows `KNT_OK` and then aborted on a 16 EiB `new`), as did
  `MyTexture.ASizeWhoseByteCountWrapsIsRefused`. Both gtests ran under ASan and UBSan in WSL against stub Flutter
  headers; a `>=` mutant of either check fails them.
- The web lane's smoke server set `trap … EXIT` in the lane's own shell, which replaced the sccache drain
  `setup_compiler_cache` had installed there, so a local run with the S3 level dropped the wasm build's queued
  uploads at the container's end. The server and its trap now live in a subshell, which also waits for the server
  it kills. `test-web-lane-exit-trap.sh` runs the real lane script on stubs (the real `setup_compiler_cache`, a
  sleeping `python3 -m http.server`) and requires the drain once on a green run, a failed integration smoke and a
  failed browser check, and the server gone; the three drain checks failed before.
- `check-rust-toolchain.sh` read the `.comment` stamps through a bare `grep` under `pipefail`, so an ELF with no
  `rustc version` entry ended the gate on that assignment: exit 1, no `FAIL … carries no rustc stamp` line, and no
  later file or `--require-unwind` check graded. The empty match now reaches the branch that reports it, and the
  suite's new case runs `c-only.so pinned.so` and requires both the FAIL line and the `OK` for `pinned.so`, which it
  missed before.

### 2026-11-28 — the Windows texture sizes in size_t, and the arm64 Debug job is named for what it checks

- The Windows texture's constructor and `SetColor` computed `width * height` in `uint32_t`, so a texture of 2^32
  pixels or more got a wrapped buffer, and a same-size `PushFrame`, sized in `size_t`, then copied past its end;
  `create` accepts any positive `int` size. All four sites now take `KataglyphisTexture::BufferBytes`, in `size_t`,
  and the gtest case `BufferBytesDoesNotWrapAtTwoToTheThirtyTwoPixels` checks 65536 x 65536 against 2^34 bytes.
- `windows-arm64.yml`'s `app-debug` job was "Flutter app Debug/ASan" but instruments nothing: the plugin takes ASan
  and UBSan on x64 only (`kci_plugin_quality`), and the runner never took them. The job, its steps and
  `Build-WindowsArm64App.ps1` drop the ASan name and the `myproject_ENABLE_SANITIZER_ADDRESS` switch nothing read on
  arm64; the build is otherwise unchanged.
- Both desktop gtests run a seeded texture ABI case,
  `TextureAbi.SeededPushesOfRandomSizesNullBuffersAndUnknownIdsKeepTheLastGoodFrame`: 300 pushes of random sizes up
  to 48 x 48, a null buffer, a zero side or an unknown id, each checked for its return code and for the frame the
  texture then shows. Raw `mt19937` output, so libstdc++ and MSVC's library replay the same steps. Against the
  Windows texture on Linux with stub Flutter headers it passes, and it fails for a zero height accepted, an unknown
  id answered as bad arguments and a texture that never shrinks. OxidANT 7a97c60 refuses a slice shorter than its
  frame before it calls `knt_push_frame`; this app takes it with the next OxidANT pin.
- The Pester suites pass on Linux as well: `FlutterAot`'s two patterns and `ThirdPartyLicense`'s installer paths take
  either separator, and the junction case, `OnnxSelfCheck` (it builds its fake self-check with `csc.exe`) and the
  eight `OrtRunner` cases that run G6 (the hub's provenance module reads Windows paths) skip off Windows. Under pwsh
  7.6 and Pester 6.2.0 on Linux 72 pass and 16 skip; on Windows all 88 still pass.
  Linux x64's `pester-linux` job runs them in the image through the hub's `Invoke-PesterSuite.ps1` (hub pin
  b224ed005). Its first run was red (#421): the image's `PYTHON_WHEELS_FREE_THREADED` names
  `/opt/wheels-free-threaded`, whose chain ORT twins joined G6's reference set in the CUDA provider case. Each
  `OrtRunner` case now gets its own empty free-threaded store; with a foreign twin in that variable the case fails
  before the fix and passes after it.
  On f48b571d the job passed (run 46126825103, 72 pass and 16 skip), so the BACKLOG item "The Pester suites run
  only on Windows" is done.
- `KataglyphisTexture::BufferBytes` takes clang-format 23.1.5's one-line body; the Linux x64 and arm64 code-quality
  steps refused the four-line form (#421, #422).
- Both plugin gtests fetch googletest 1.18.0 as its release asset, `googletest-1.18.0.tar.gz`, checked by
  `URL_HASH SHA256=6e3191c1…`, the digest GitHub publishes for the asset; the generated tag zip they fetched before
  was checked by nothing. The hub's Renovate refuses to move a URL behind a `URL_HASH`, so a bump moves both by hand.

### 2026-11-28 — the Pester suites speak Pester 6

- The 13 suites under `scripts/windows/tests` run under Pester 6.2.0, the hub's `:latest` copy, and
  `windows-x64.yml`, `windows-arm64.yml`, `windows-gpu-candidates.yml` and `submodule-pins.yml` pin it instead of
  3.4.0; the two steps that count exact passes install it through the hub's pinned installer. `Should Be` and its kin
  take their dashed forms, a `Throw` message keeps its substring match as `*message*`, and `Assert-MockCalled` is
  `Should -Invoke`. Block- and file-level setup moved into `BeforeAll`, which Pester 5 and 6 run after discovering a
  file, and what it sets for the tests is a `$script:` variable; `LaneSccache` closes its listener in `AfterAll`, and
  `GpuImage`'s two `-Skip` probes stay at file level, which discovery runs. All 88 tests pass under 6.2.0 locally,
  three runs in a row, as under 3.4.0 before; the counted steps still see 4 and 5. The hub's lint gate finds no trap
  and no analyzer warning, as before.

### 2026-11-27 — the app's own amd64 code is built for x86-64-v3

- The amd64 packages needed AVX2, FMA and BMI2 already, through the image's ONNX Runtime, GStreamer and
  libstdc++, while this app's clang and Rust code kept the generic level and nothing stated the floor. The owner
  decided the app's code follows: `scripts/linux/lib/cpu-floor.sh` exports `-march=x86-64-v3` to clang and
  `-C target-cpu=x86-64-v3` to cargo's x86_64 target, called by the native lane before `flutter build linux` and by
  `package-observant.sh` before its `cargo build`. It refuses a set `RUSTFLAGS` or `CARGO_ENCODED_RUSTFLAGS`, which
  cargo would let replace the floor. The lane's new `cpu floor` gate reads the build tree's `CMakeCache.txt`;
  `test-cpu-floor.sh` covers both. `camera-streaming.md` § *The amd64 CPU floor* names the CPUs that cannot run
  the packages.

### 2026-11-27 — the GPU installers' provider check is the hub's

- `Package-OmniAccelerANT.ps1` checks the GPU MSI's and MSIX's ORT providers with the hub's
  `Assert-PackageOrtProviderSet` instead of two hand comparisons (hub #364); `Test-WindowsGpuPins.ps1` asks the pinned
  hub for it, and `Installer.PEReuse.Tests.ps1` pins both calls. The hub pin moves to 5f8bc07ae.

### 2026-11-27 — the Windows packagers share one installer plan and licence check

- `Package-OmniAccelerANT.ps1` and `Package-ObservANT.ps1` each ran their own copy of the same three licence checks
  on their MSI and MSIX: the project `LICENSE` in Flutter's `NOTICES`, the third-party inventory and ONNX Runtime's
  wheel texts. `WindowsAppInstallers.Common` now holds them once in `Assert-AppInstallerLicense`, and
  `New-AppInstallerPlan` states once per app what both installers share; `New-AppMsi` and `New-AppMsix` build from
  it, and `License.rtf` is `New-AppMsi`'s default. Same checks, same order, same files. `ThirdPartyLicense.Tests.ps1`
  runs the check on synthetic archives and recorded hub calls; ten mutations of it go red.
- `overview.md`'s four feature tables are one table with an Area column; every row and status stays.
- Both `code-dupes.allow` rows go. One row is left (budget 103), and the scan's findings fall from 71 to 69.

### 2026-11-27 — the Linux packages name Wayland's client libraries

- Flutter 3.50's `libflutter_linux_gtk.so` needs `libwayland-client.so.0` and `libwayland-egl.so.1`, so the bundle
  now ships both, and every Linux package failed its inventory check (`has no component in
  native-components.json`) once the text generation test no longer aborted first. `native-components.json` gains
  the `wayland` component (MIT) with upstream's `COPYING`; the inventory and docs/source/third-party-components.md
  are regenerated.

### 2026-11-27 — the first C++ exception no longer aborts the Linux app

- Flutter 3.50's `libflutter_linux_gtk.so` exports LLVM libunwind's `_Unwind_*`, and the runner loaded it ahead
  of libgcc_s. GenAI's refusal of a missing model directory, a caught exception, then aborted the app (SIGABRT in
  `__cxa_call_terminate`), and every later text generation test reported `did not complete` (hub develop-red #408
  on x64, #411 on arm64). `linux/CMakeLists.txt` links `gcc_s` before `flutter`; `check-unwinder-order.sh` fails a
  release bundle whose load order puts another `_Unwind_RaiseException` first, and its suite plants both orders.
  docs/source/platforms.md § Two unwinders has the trace.

### 2026-11-25 — the NVIDIA AppImage passes with the core the bundle ships

- `verify-gpu-candidate.sh` calls the hub's AppImage check with `--nvidia-core libonnxruntime.so`: the bundle stages
  only that bare soname, and the check still asked for `libonnxruntime.so.1` after the TAR and DEB passed. The hub pin
  moves to 8063fed3, which has the option and builds NVIDIA arm64 by SBSA cross by default; the GPU preflight
  requires the option. Two mutations hold both.

### 2026-11-25 — Material and Cupertino from the split packages

- Every import of `flutter/material` and `flutter/cupertino` moves to `material_ui` and `cupertino_ui`, which
  Flutter 3.50 asks for and the Windows lane's analyzer failed on. `third_party/ANThology` moves to 1bde27f, whose
  `material_compatibility.dart` gives packages still on `flutter/material` the app's theme and localizations. Tests
  that build their own `MaterialApp` pass `anthologyLocalizationsDelegates` and `anthologyMaterialBuilder`, never
  gen-l10n's `localizationsDelegates`. gen-l10n's output carries an `ignore_for_file: deprecated_member_use`
  header (owner-approved) until it emits the new delegates. 433 tests pass under Flutter 3.50.1.

### 2026-11-25 — the NVIDIA candidate check asks for the core the bundle ships

- `verify-gpu-candidate.sh` required `libonnxruntime.so.1` in every GPU bundle, but 7e822d7 stages only the bare
  `libonnxruntime.so` ort dlopens, so every NVIDIA candidate failed its last check (a run at 647bccb, before the
  CON231 pins, failed the same way). NVIDIA now requires the bare soname and its two providers; AMD still
  requires `.so.1`, which AMD's plugin module imports. Two mutations hold both.

### 2026-11-25 — the hub pin carries the font-lock fallback for the published Flutter

- `third_party/ANTfrastructure` moves ccc834c4 -> 8a9e92c7, then -> 9ae7b5bf for 7480ebf0, whose web smoke test
  accepts the transition lock's fonts the build placed. 88b76cdd lets the fallback-font lock accept the
  Flutter 3.47.9 engine the published `:latest` still ships, so the docs and web builds stop failing on fonts
  the lock names for 3.50.1.

### 2026-11-25 — the web app starts in the browser's language

- Without `?lang=`, the web app starts in the first language from the browser's list (`navigator.languages`)
  that it offers, otherwise in its first one. `main.dart` passes them as ANThology's new
  `KataglyphisAppShell.preferredLocales`, tried after `initialLocale`; the `third_party/ANThology` pin moves to
  carry it. A native app passes none. The language menu still changes it afterwards.

### 2026-11-25 — AMD bundles run MIGraphX on the card (ANTfrastructure CON231)

- `third_party/OxidANT` moves from 33ba88e to 02f7c97, whose MIGraphX registration is the hub's shared plugin
  policy. The bridge's `src/api` and `Cargo.lock` are unchanged, so the bindings and the licence inventory stay.
- An AMD bundle's launcher preloads its own `libgcc_s.so.1` (hub `bundle-loader.sh --gcc-unwinder`, hub pin
  ccc834c4): without it every AMD GPU start aborted with an uncaught `filesystem_error`, because the Flutter
  engine's exported unwinder could not catch an exception ROCm handles internally. `verify_gpu_host_launchers`
  refuses an AMD launcher without the preload; two mutations hold both halves.
- `preflight-gpu-candidate.py` reads `ORT_AMDGPU_EP_ROOT` from OxidANT's exact hub copy `ort_plugin_eps.rs`, where
  02f7c97 moved it, and requires the pinned hub's `--gcc-unwinder`; the GPU lanes' preflight failed on the old file.
- A release bundle built in the ROCm image ran MIGraphX operators on an RX 9070 XT, and
  `profile-gpu-candidate.sh` passed CPU/GPU detector parity. Not yet measured here: the packaged TAR, DEB and
  AppImage: local packaging stopped because `libwayland-client.so.0` and `libwayland-egl.so.1` have no
  `native-components.json` row, which CI against the published image has not reported.

### 2026-11-25 — the showcase app: English by URL, its own start page, a live check after each publish

- `?lang=en` (or `de`) on the app's address picks the starting language: `main.dart` passes it to ANThology's new
  `KataglyphisAppShell.initialLocale`. The `third_party/ANThology` pin moves to carry it.
- The hosted build opens on the AI playground (`--dart-define=OMNI_START_ROUTE=/aiPlayground`, read by
  `OmniRoutes.getRouterConfig`). The camera page called `/healthz` and `/webrtc-ws` on the static host, and both
  answered 404.
- `docs.yml` passes `live-url`, so the hub's `build-docs.yml` runs `check-live-site.js --isolated` on `/app/` after
  each publish.
- `scripts/linux/web-app-screenshot.js` takes `images/web-app.png` with the hub's Chrome launcher. It sets the
  consent cookie first, so the cookie notice is not in the picture.
- Suites: `test/url_options_test.dart` (new), `test-build-docs-site.sh`.

### 2026-11-25 — the OxidANT pin at its roadmap step 4

- `third_party/OxidANT` moves from 5caf446 to 33ba88e: `vision_core` (preprocess and decode without ORT, which
  `kataglyphis_core` now depends on for `Detection`), `bridge_support`, `accel_bridge` and `vision_core_web`. The
  bridge's `src/api` is unchanged, so the bindings regenerate byte for byte.
- `scripts/licenses/cargo-policy.json` names `kataglyphis_vision_core`'s licence, the workspace LICENSE, and the
  third-party inventory is regenerated from the new lock.

### 2026-11-24 — the browser app at /app/ of the docs site (browser port step 6)

- `docs.yml` runs `scripts/linux/build-docs-site.sh`: `generate-docs.sh`, then the web app with
  `--base-href /app/` into `doc/api/app`, published with the docs on a push to `develop` or `main`. The
  hub's stager adds the isolated-app `.htaccess` there (`isolated-apps: app`): COOP `same-origin`, COEP
  `require-corp`, `camera=(self)`, the `.wasm` and `.mjs` types and `no-cache`.
- The hosted build sets no STUN server; the build fails if its `webrtc_settings.json` names one.
- The web lane and the docs build share `scripts/linux/lib/web-app-build.sh` (`omni_web_app_build`).
- The README links the app with a picture. `project-operations.md` no longer names nginx for the hosted
  site: it is Apache over FTP with the hub's template.

### 2026-11-24 — the browser port's plan and decisions

- `docs/source/browser-port.md` plans the browser app: the inventory of every function with its browser
  equivalent, the architecture (a worker with ORT Web from the hub and OxidANT's `vision_core` as wasm), the
  models' mirror and hash check, provenance, hosting at `/app/` of the docs site, the tests and the traps. The
  docs build lists it.
- BACKLOG's browser item holds the owner's decisions of 2026-11-24 and twelve steps, each with its repo and
  check.

### 2026-11-24 — the docs match the tree, without the test Pi's host name

- The docs, BACKLOG and this changelog call the Pi the cameras were tested on "the test Pi", not its host name.
- Stale facts match the tree again: the CMake format gate has 17 files, and clang-format runs at the hub's
  `LLVM_RELEASE`. No platform answers `add`, and the Windows pipeline methods answer "not implemented". A native
  reply without words ends as the `noAnswer` failure. BACKLOG names the current OxidANT pin, and the install steps
  drop their 2.1.0 notes.
- New how-tos: the Dart gate on a Linux host, staging a moved OxidANT pin before the bindings, and adding a failure
  sentence. `testing.md` links the Dart gate commands.

### 2026-11-24 — the bundled regeneration (oxidation roadmap, owner D12 to D14)

- `third_party/OxidANT` moves to OxidANT's roadmap step (3) and the bindings are regenerated with
  `generate-frb-bindings.sh`. `TextEvent.kind` and `finishReason` are enums, `done` carries `thinkingChars`, and a
  failed turn ends the stream with a `failed` event whose `TextFailure` holds a `TextFailureKind`, the English
  message and an endpoint's HTTP status. The playground keeps it as `failure` and words it by an exhaustive switch,
  so a kind OxidANT adds fails the build until it has a sentence: the regex table in `text_failure.dart` and the test
  that scraped OxidANT's `TextError::kind` went. New sentences in English and German: `aiErrorNoAnswer` for a reply
  without words (`no_answer`, owner D13) and `aiErrorContextLength` (`context_length_exceeded`). A failure without a
  kind (a panic, the web client's) still shows its text as `error`.
- The webcam slider starts at `defaultScoreThreshold()`, hub CON235's 0.25, instead of 0.5.
- `--detect-latency` asks OxidANT's `detectorLatencyJson` for the p50 and p95 line; the Dart timing loop and
  `latencyLine` went. The Rust timer leaves out the bridge's copy of the frame on every run, so the figures can read
  lower than a `perf/baseline-<cpu>.json` measured before.

### 2026-11-23 — the AccelerANTgine submodule leaves (add-demo retirement, step d)

- `third_party/AccelerANTgine` is gone with its `.gitmodules` entry: nothing builds or links it since step (c). The
  license inventory drops AccelerANTgine, its `rusty_code` crates and the C++ libraries compiled into it (spdlog,
  {fmt}, nlohmann/json, toml++, Microsoft GSL) with their texts, and is regenerated with
  `generate-third-party-licenses.py --write`. CodeQL's scope, Renovate's note, the VS Code CMake source directory
  (now `windows/`), AGENTS.md and the docs follow; the Linux test fixtures no longer name the library.
- Measured on one preset, image and cache (`x64-ClangCL-Windows-Release` in the winamd64 image, the lane's sccache
  restore at its 0.94 % hit rate, so in effect cold), the Windows x64 lane's `build-clang` job before (run
  44937953066, job 136950975412) and after (run 45203326534, job 137792539390): the container step 21:25 → 17:04 min,
  `CMake Configure` 38.3 → 13.2 s, `CMake Build & Install` 768.3 → 589.2 s, the runner folder 195 → 192 files
  (79.41 → 79.08 MB), its arch gate 115 → 114 PE files; the plugin gtest runs 11 → 10 cases (the `add` case went).
  The arm64 natives' build step went 11:38 → 6:32 min (run 44947497052 → 45203326534), their tree from 57 to 32 PE
  files. The step (d) run 45214116738 repeats it: 17:23 min, 192 files.

### 2026-11-23 — the Windows plugin builds no AccelerANTgine (add-demo retirement, step c)

- The Windows x64 and arm64 plugin no longer builds or links AccelerANTgine: the `add` handler and its gtest case, the
  `add_subdirectory`, the arm64 `KATAGLYPHIS_ACCELERANTGINE_PREBUILT` import and its C API includes went. On the Dart
  side `NativeInferenceChannel.add`, its `kNativeInferenceMethods` row and the About page's add(3,4) line went; the
  channel test now holds that no platform answers `add`.
- The arm64 natives build only `oxidant.dll` and the runtime closure. G6 needs a host exe in the tree it proves, and
  `AccelerANTgine.exe` stood in for the app's until now: a one-line Rust stub, built with the toolchain that built
  `oxidant.dll`, sits where `omni_accelerant.exe` will sit, and the app job re-proves the stamp with the real exe. The
  natives also stage the VC++ runtime's notice (`Copy-MsvcRuntimeNotice`), which the arm64 runner lacked since step (a).
- The scripts follow: no preset copy from AccelerANTgine (`windows/CMakePresets.json` is tracked), the plugin gtest
  copies no DLL beside itself, and the packaging lists, the GPU delivery check and the installer checks name
  `oxidant.dll` where they named `AccelerANTgine.dll`. The arm64 arch-gate floors rise to what the trees must hold:
  12 for the natives, 16 for the app.
- The Windows plugin and its gtest runner link `kci_plugin_quality`, as Linux's do: the hub's warning set (not as
  errors) and its hardening (`/sdl`, `/guard:cf`, and `/CETCOMPAT` on x64). An x64 Debug build takes the hub's
  ASan and UBSan there instead, which AccelerANTgine's PUBLIC options had carried into the plugin until now.

### 2026-11-23 — the Linux plugin takes the hub's warnings and hardening

- `packages/kataglyphis_native_inference/linux/CMakeLists.txt` links the plugin and its gtest runner to
  `kci_plugin_quality`, an INTERFACE target the hub's `CompilerWarnings.cmake` and `Hardening.cmake` fill (owner D1
  (b)). Warnings stay warnings, as Flutter's and GTK's headers are not this plugin's. A release build in the CI image
  shows `_FORTIFY_SOURCE=3`, `-fstack-protector-strong`, `-fstack-clash-protection`, `_GLIBCXX_ASSERTIONS`,
  `-Wshadow` and `-Wconversion` on the plugin's objects and RELRO with BIND_NOW on its `.so`; the 8 plugin gtests pass.

### 2026-11-23 — the think split replays here

- The hub pin moves to 7b1e32d2 (ANTfrastructure CON288 (b)). `endpoint_think_split_test.dart` replays the 11 cases of
  `think-split.json` through `ThinkingSplitter`: what is shown, the answer, the thinking count and the late closes.

### 2026-11-22 — the playground's endpoint reader follows owner decision D8

- The hub pin moves to 44d37673 (ANTfrastructure CON288). `endpoint_reply.dart` keeps the raw `finish_reason`
  (`tool_calls` read as `stop` before), and a usage needs both counts as whole, non-negative numbers, a whole-number
  float among them; a count left out read as 0 before. `endpoint_stream_lines_test.dart` replays the 22 stream
  cases, stopping at `[DONE]` as the playground does, and the 10 whole answers of `openai-chat-answers.json`
  through `parseWholeAnswer`.

### 2026-11-21 — the Linux bundle drops `libonnxruntime.so.1` (add-demo retirement, step b)

- `rust_builder/linux/CMakeLists.txt` stages only `libonnxruntime.so`, which `ort` dlopens: the `.so.1` copy served
  `libAccelerANTgine.so`'s DT_NEEDED, and in run 44947497149's Linux bundle no ELF needs it any more (`readelf -d`
  over its 44 shared objects).

### 2026-11-21 — the Linux plugin builds no AccelerANTgine (add-demo retirement, step b)

- The Linux plugin no longer embeds AccelerANTgine: its `add` handler and `import kataglyphis.c_api`, the link, the
  bundled `libAccelerANTgine.so` and the overrides the embedded build needed went. `kNativeInferenceMethods` lists
  `add` for Windows alone, so `pluginAnswers('add', linux)` is false and the About page shows the add(3,4) demo on
  Windows only; the channel contract test follows. Embedded, AccelerANTgine built with hardening off, so the plugin
  lost none; the hub modules on the plugin target and the `libonnxruntime.so.1` copy come next.
- The plugin's `cxx_std_20` is PUBLIC: CMake synthesizes a target for its public module file set, which took
  AccelerANTgine's PUBLIC `cxx_std_23` until then, and without it the Linux build stopped at generate time (run
  44942466873).

### 2026-11-21 — the x64 VC++ runtime is the app's own (add-demo retirement, step a)

- `windows/CMakeLists.txt` installs the x64 VC++ runtime beside the exe and its `licenses/msvc-runtime` notice through
  the hub's `InstallRequiredSystemLibraries` and `kataglyphis_install_msvc_runtime_notice`; the plugin's embedded
  AccelerANTgine skips its copies (`CMAKE_INSTALL_SYSTEM_RUNTIME_LIBS_SKIP`), so the app's rule is the one CI tests.
  The runner's files stay the same; removing AccelerANTgine (owner D1) no longer takes the runtime along.

### 2026-11-21 — OxidANT 56865c4: a failed text turn reaches the page

- The OxidANT pin moved from 7d33f96 to 56865c4 (be95984), with OxidANT's fix that sends a failed text turn and a
  refused ESP32 connect into the stream instead of only closing it. `text_generate_test.dart` now expects a missing
  model directory to end the stream with `model_load_failed: the model directory could not be loaded`, the sentence
  the AI playground shows.

### 2026-11-21 — the Android plugin path proven on the emulator; a Rust panic reaches Dart

- The emulator check installs with `-g`, so the start runs the plugin's create, its JNI and `gst_init`; it requires
  `GStreamer initialized`, fails on `Create failed` and `UnsatisfiedLinkError`, and on a `bus error` that no later
  `play set_state(PLAYING): SUCCESS` follows. It streams logcat from the start (a fresh emulator's ring buffer had
  dropped the first lines) and reads the log with `awk` (a `sed | grep -q` pipe failed under `pipefail` on a long log).
  Run 44909804182 passed with it: `ahcsrc` is missing, `autovideosrc`'s fake source fails, `videotestsrc` plays.
- `stream_page_native_test.dart` answers `command_failed` with the plugin's own texts, the code the source fallback
  keys on, and fails without that branch.
- Release and profile builds unwind a Rust panic (owner decision D3): cargokit sets `CARGO_PROFILE_RELEASE_PANIC=unwind`
  for non-debug builds, `Build-WindowsArm64Natives.ps1` for its own build, and `check-rust-toolchain.sh
  --require-unwind` holds the Linux bundle to it.
- A failure the bridge streams reads as its sentence (`AnyhowException.message`), for the AI playground and the ESP32
  link; the `detector_cpu` row pins ORT on the CPU.
- CodeQL default setup runs for c-cpp and actions (owner decision D12); the 96 alerts of three deleted workflows are
  dismissed.

### 2026-11-20 (the first AMD candidate of the plugin layout)
- `linux-gpu-candidates.yml` with `gpu-tuple: amd-x64` (run 44719507853) passed the image check, the native build and
  bundle census, `verify-gpu-candidate.sh amd x64` and the clean-host job: without a card each package refuses
  `migraphx` by name through its own module and runs `auto` on the CPU. The card run stays the owner's.

### 2026-11-20 (the quality queue's real duplicates)
- `Test-ObservANTFixtureLock.ps1` opens the built and the finished zip through one `Use-ZipEntry` instead of two copies.
- `code-dupes.allow` keeps three pairs on purpose: two verbatim BSD licence texts, `overview.md`'s repeated table header
  and the two packagers' MSI step, which differs in WiX file, notice name and extensions.

### 2026-11-20 (the endpoint reader replays the hub's stream lines)
- `test/endpoint_stream_lines_test.dart` replays the hub's `shared/contracts/openai-stream-lines.json` (pin
  `14ea0aaf`, ANTfrastructure CON237), the file OxidANT and OrchestrANT replay too.
- `parseStreamLine` fails on an `error:` line with the server's words; it skipped that line before (owner decision
  2026-11-19: an `error:` line is the server's error).

### 2026-11-19 (the strict Python lane passes again)
- `scripts/windows/check_gpu_detector_parity.py` loads the hub's `check_detector_parity` through
  `importlib.import_module`: ty follows no `sys.path` entry, so the static import of 85eddd8 failed
  `Linux x64 · Python static analysis` (run 44405289832), as OxidANT's 398021a fixed there.

### 2026-11-18 (the Windows GPU parity run is the hub's)
- `scripts/windows/check_gpu_detector_parity.py` keeps its launcher (`omni_accelerant.exe --onnx-profile-image`),
  its `verify_detector_model.py` check and its 180 s timeout; the three clean processes, their profiles, the pairwise
  comparisons, the photo digest, the confined runtime and the DirectML adapter check come from the hub's
  `shared/python/check_detector_parity.py` (ANTfrastructure CON252). The hub pin moves from `ed3d1707` to `c5a5a637`.

### 2026-11-17 (the Stream page shows a visit answer as the camera decodes it)
- `VisitQuestionsController` asks `/ask` through the new `streamFromObservant` with `Accept: application/x-ndjson`
  and fills the bubble with each `piece` as it arrives; `facts` show at once, `done` ends the answer, an `error` line
  is a failure in the camera's words, and a stream that ends without `done` is one too. A refusal before the
  stream and a camera that answers whole (an older ObservANT) are read as before. OxidANT's `/ask` streams since
  6153f1d (owner decision). The browser's body reader moved to `lib/utils/fetch_body_web.dart`, shared with the
  playground. Six tests on a fake camera stream.

### 2026-11-16 (the web playground asks for a streamed answer)
- `endpoint_request.dart` posts `'stream': true` with `stream_options.include_usage` (owner decision, replacing
  LAI-F2's whole answer), so the web playground shows each piece as it arrives and measures the time to the first
  token and the decode rate; a server that answers whole is still read as before. A test holds the two fields, and
  `docs/source/ai-playground.md` says so. Not yet run against a real endpoint in a real browser (BACKLOG).

### 2026-11-16 (one error code per fault in all three plugins)
- A bad `create` is `bad_args` on Linux too (was `Invalid args`), and a texture the engine refuses is `create_failed`
  on all three platforms (Linux sent `Error`, Windows `texture_error`). The table `kNativeInferenceMethods` and
  `test/plugin_channel_test.dart`, which reads the codes out of the sources, say so.

### 2026-11-16 (the plugin's channel has one typed API and one table)
- `packages/kataglyphis_native_inference/lib/native_inference_channel.dart` holds the channel name, a typed call for
  each of its ten methods (`NativeInferenceChannel`), and the table `kNativeInferenceMethods`: arguments, result, and
  the error codes each platform sends. The Stream page, the Rust webcam view and the package call through it, and no
  `MethodChannel(` is left under `lib/`.
- `test/plugin_channel_test.dart` reads the handled method names, the error codes and the channel name out of the
  Kotlin, Linux and Windows plugin sources and compares them with the table on every push; it failed on a method
  taken out of the table and on a `MethodChannel(` put back into `lib/`.
- The About page shows the `add(3, 4)` line only where the plugin answers `add`, Linux and Windows: on Android it
  would have shown a `MissingPluginException`.

### 2026-11-16 (the text failure kinds test reads OxidANT's source on Windows too)
- `test/text_failure_test.dart` turns CRLF into LF before it looks for the end of `TextError::kind`: on a Windows
  checkout the search found no bare-LF brace and the test threw a `RangeError` in both Windows Flutter lanes.

### 2026-11-16 (the Windows plugin's dead pipeline methods and the package template are gone)
- The Windows plugin no longer answers `setPipeline`, `play`, `pause` and `stop`: they did nothing, and nothing
  called them, since the Rust view drives the camera on Windows and only Android builds the pipeline buttons. They
  now answer "not implemented", which a C++ test holds. The plugin package's `lib/main.dart`, Flutter's counter
  template, and the `test/widget_test.dart` that only mounted it are deleted.

### 2026-11-16 (a browser test sees the Stream page with nothing behind it)
- `scripts/linux/check-web-browser.sh --empty` serves the built app with nothing behind it, as on the hosted site:
  `web-smoke-server.js --empty` answers every camera path with 404, refuses the signalling socket and counts both;
  `scripts/linux/tests/web-empty-page.js` keeps `/#/stream` open in the hub's headless Chrome for 60 s from the first
  Flutter view and fails above 16 camera requests or 8 socket attempts, or when either count is 0. On a Pi 5 the minute
  held 12 `/healthz` requests (two pollers) and 6 socket attempts; with `backoffDelay` disabled, 19 and 11, which
  failed. The socket count also catches a gstwebrtc-api that renames `_config`. The web lane runs it after the
  browser smoke.

### 2026-11-16 (Android: a start that timed out is no start)
- `GStreamerNative.play()` answered true when the pipeline was still on its way to PLAYING after the wait, so the page
  showed "Playing" over a pipeline that never got there; it now answers false with "Pipeline still ASYNC after 10s on
  the way to PLAYING", which reaches the page as its play error. The wait for PAUSED asks for the 15 s
  `wait_for_state` caps every wait at, and the texts and the plugin's comment say 15 s instead of 20 s. Built by the
  Android lane; no device ran it.

### 2026-11-16 (every text failure kind has its sentence)
- `describeTextFailure` gives the remaining seven kinds of OxidANT's `TextError::kind` a sentence in English and
  German: a failing tokenizer or chat template, a question that cannot be encoded, a generation error, an oversized
  stream line, an unsupported JSON schema and a model that cannot embed. A VM test reads the kinds from
  `third_party/OxidANT/crates/text/src/lib.rs` at the pin and fails for a kind without a sentence in either
  language, so a new kind waits for its strings.

### 2026-11-15 (OxidANT pin b78745c -> 7d33f96)
- The pin brings, among others: a text failure that names its kind (`model_load_failed: ...`, which the playground
  now shows as a sentence), the endpoint client's limits per phase (`endpoint_timed_out`), an idle in-process model
  unloaded after 600 s in the text bridge as in ObservANT, a camera session that ends when the camera goes silent
  (`no frame for 10.0 s`) and the wgpu GUI on the media crate's session. `lib/src/rust/` regenerates unchanged.

### 2026-11-15 (the signalling socket backs off too)
- `WebRTCStreamController` counts signalling drops in a row and, inside each `disconnected`, sets the client's next
  retry through `SignallingClient.retryAfter` with `backoffDelay`: 5 s for three drops, then 10, 20, 40 and 60 s, and
  5 s again after a connect. The gstwebrtc-api client writes it into the library's merged config
  (`GstWebRTCAPI.liveConfig.reconnectionTimeout`), which the library reads right after that event. The message says
  "retrying in N ms" now. A controller test with a fake client.

### 2026-11-15 (the Stream page asks less often when nothing answers)
- The status line and the camera overview poll `/healthz` through `backoffDelay` (`poll_gate.dart`): 5 s for three
  misses in a row, then 10, 20, 40 and 60 s, back to 5 s on an answer or when the page shows again. An answer that
  is no ObservANT, as on the hosted site, stops the overview's polling. Ten minutes with nothing behind the page are
  now 15 requests instead of 121 per widget. Tests in `test/poll_gate_test.dart`, `detection_status_test.dart` and
  `camera_peers_test.dart`.

### 2026-11-15 (a text failure reads as a sentence)
- `describeTextFailure` (`lib/Pages/AiPlaygroundPage/text_failure.dart`) reads the kind OxidANT's bridge puts before
  its text failures (`TextError::kind`) and shows a translated sentence with the detail after it for a model that
  does not load, a missing GenAI, a missing device, an endpoint that does not answer or answers too late (OxidANT's
  `endpoint_timed_out` since 039797d) and refused settings; any other
  kind keeps the raw text. `test/text_failure_test.dart` checks German and English.

### 2026-11-15 (the app's ObservANT parsers read ObservANT's own answers; OxidANT pin b78745c)
- `test/observant_api_goldens_test.dart` parses `third_party/OxidANT/crates/observant/tests/fixtures/api/`:
  `/settings` into `ObservantSettings`, `/visits` into a stay, `/ask` and `POST /summary` through
  `VisitQuestionsController`. OxidANT's `web.rs` writes and checks those files, so a key ObservANT renames fails
  there first, and here at the next pin. VM only, as the `/healthz` one: a browser run reads no files.
- OxidANT pin 6ccffab -> b78745c: the API goldens, the healthz goldens embedded for the Windows arm64 runner, the
  function-size gate on every crate, shared text provider names; `lib/src/rust/` regenerated (two doc comments).

### 2026-11-15 (a Linux frame is copied once)
- `copy_pixels` takes the frame `knt_push_frame` filled and hands its old buffer back to the producer instead of
  copying the frame a second time; with no new frame it shows the last one again. Flutter uploads `buffer` before
  it asks again, so the producer never writes what the raster thread reads. On a Pi 5, 720p went from 1.21 ms to
  0.67-0.74 ms per frame and 640x480 from 0.30 ms to 0.18-0.24 ms (three runs). New gtest case
  `MyTexture.ATakenFrameStaysUntilTheNextAndTheNextMayChangeSize`. The playground's streaming answer built in
  6.1 ms per frame, so its Markdown parse on every piece is left to ANThology for now.

### 2026-11-15 (the desktop frame path and a streaming answer timed)
- The Linux plugin gtest `FramePath.PushAndCopyAreTimedPerFrame` pushes 300 frames through `knt_push_frame` and
  `copy_pixels` at 640x480 and 1280x720; `run_plugin_gtest` keeps the milliseconds per frame in
  `out/perf/frame-path.json` (google-benchmark's shape) and `reusable-linux.yml` hands it to the hub's
  `bench-history` as `frame-path-<arch>`, warning only. Pi 5 in the CI image: 0.13/0.17 ms at 640x480,
  0.59/0.62 ms at 720p.
- `integration_test/performance_test.dart` times `playground_streaming`: a fake `TextClient` streams a Markdown
  answer at about 60 pieces a second beside three earlier answers. Pi 5: 6.1 ms build per frame on average, p90
  7.3 ms, no missed budget.

### 2026-11-14 (the `/healthz` tests read ObservANT's own goldens; OxidANT pin 6ccffab)
- `test/observant_health_test.dart` parses `third_party/OxidANT/crates/observant/tests/fixtures/healthz/`
  (`idle`, `visit`, `problem`), which OxidANT's `status.rs` writes and checks, instead of a copy of one answer taken
  once; `test/fixtures/observant_healthz_idle.json` is gone. A key ObservANT renames now fails in OxidANT first, and
  here at the next pin. The page settings and a finished arrival are set on the visit golden, every key from it;
  the stats test reads every number shown from the idle golden and finds none empty.
- `scripts/linux/tests/web-smoke-server.js` serves the idle golden as `/healthz`, not its own body with a
  `detection.count` nothing read.

### 2026-11-14 (OxidANT pin 790f8bb: ObservANT in its own profile, the native body without defaults)
- **ObservANT is packaged from OxidANT's `observant` profile** (release with `panic = "unwind"`, owner decision of
  2026-11-13: a panic in one answer costs a 502, not the camera). `package-observant.sh` and
  `Package-ObservANT.ps1` (x64 and arm64) build `--profile observant` and take `target/observant/`, and
  `package-producer-bundle.sh` takes `/cargo-target/observant/`; OxidANT's shared producer helper builds the same
  profile. `scripts/linux/tests/test-observant-profile.sh` holds all three paths and the pin's profile.
- **The native playground leaves `top_p` and `top_k` out at their defaults**, as the web body already does
  (`ai_playground_settings_test.dart` holds its keys): OxidANT's `chat_body` does so since 494293f, which this pin
  brings. The Flutter bindings need no new generation: OxidANT's `src/api` did not change between the pins.
- The licence inventory follows the pin: one Rust crate fewer (itertools 0.12.1).

### 2026-11-14 (a mutation recipe holds the web client's error handling)
- The mutation lane runs in the family CI image (`in-image: true` of the hub's `mutation-gates.yml`), the only place
  with the Flutter SDK, so a recipe can run a Dart test. `playground.error-body-ignored` makes `endpoint_chat.dart`
  drop the server's reason from a failed request, and `test/endpoint_chat_test.dart` fails it. The recipe sets
  Flutter up through the hub's `lane-prologue.sh` (`flutter_lane_prepare_env`) with one pub cache for every copy.

### 2026-11-14 (a failed start on Android says why once and can be tried again)
- **One message per cause, and a way back.** A start that stops before a picture now shows one message: the camera
  permission, or the texture that could not be created with the plugin's reason. A denied permission no longer adds
  "Error creating texture (null id)" beside it, and no failure promises a WebRTC preview, which a native build cannot
  show (the stub only says it belongs to the web build).
- **Retry** starts again with a new texture, and so does the return to the app, after the system settings for
  example. A permanently denied camera gets an "Open settings" button instead of opening the settings on every start.
- Tests: one widget test per cause; each finds its text once and no other, and Retry (or the return to the app)
  asks again and starts once the camera is granted.

### 2026-11-14 (the web playground reads no line over 1 MiB)
- `endpoint_chat.dart` read a reply line of any length into memory before `LineSplitter` gave it up. Lines are now
  counted on the bytes as they arrive, across chunks, and one past 1 MiB (`endpointLineLimit`, the native client's
  bound) ends the answer with "the endpoint sent a line over 1 MiB, the limit this client and the native one keep".
  Test: a line just under the bound is read whole, one just over it fails with that text, both sent in 64 KiB pieces.
  A whole non-streamed body keeps no bound of its own beyond its lines.

### 2026-11-14 (one texture behaviour on Linux and Windows; owner decision of 2026-11-13)
- **Linux shows a pushed frame at its own size, with its alpha as sent, as Windows does.** It kept the texture's
  creation size, cropped or padded a frame of another size and forced alpha to 255. Nobody saw the difference, since
  Rust sends RGBA at the asked size. `set_color` now checks the buffer under its lock, since the raster thread may
  resize it.
- **One set of cases runs on both:** `shared/texture_abi_cases.inc` holds the texture C ABI's behaviour (the colour
  before a frame, the `knt_push_frame` codes and registry, size and alpha of a pushed frame); the Linux and the
  Windows gtest each include it behind a small adapter, and the cases each side pinned on its own are gone.

### 2026-11-14 (the desktop plugins answer a call they do not expect)
- **Windows answers an unknown method with `NotImplemented`.** `TextureMethodCall` took the result by value, so an
  unhandled call reached `result->NotImplemented()` through a moved-from pointer, a null dereference. It now borrows
  the result. `add` checks its arguments with `std::get_if` (a string threw `bad_variant_access`), and `create`
  refuses a negative size before the cast that made -1 a 4-billion-pixel texture.
- **Linux drops a texture whose registration failed**, so the next `create` no longer answers the id of a texture
  Flutter never registered. No unit test reaches a refusing registrar; the fix is one `g_clear_object`.
- Tests: gtests for an unknown method, `add` with a string and `create` with -1, in the Windows runner job.

### 2026-11-13 (a board puts a release back that does not come up healthy; owner decision)
- **The nightly updater checks the camera after an install and goes back on a miss.** It ended at `dpkg -i` or
  `observant --install --user`, and a broken build restarted every 5 s until someone looked. Now it keeps the running
  package first (the installed version's `.deb` from its release, checked against `SHA256SUMS`; a user install's
  bundle copied), then asks `/healthz` for up to 90 s for `"ok": true`. On a miss it installs the kept package again,
  exits 1 and records the version in `skipped-version`, so later nights skip it and the next release is tried. A
  board that did not answer ok before the update is not judged. Docs: observant.md § *Updates from the
  releases*.
- `test-observant-update.sh` covers both install kinds: a broken release put back and skipped, the next one
  installed, and a board not judged. Four planted faults (no rollback, no skip, judging a silent board, no check)
  each failed it, run by hand: the mutation lane runs on a bare runner, where the suite (root, dpkg) cannot run.

### 2026-11-13 (macOS is no target; owner decision)
- **The Stream page keeps no macOS half.** The plugin has Android, Linux and Windows, yet the page sent macOS through
  the plugin's MethodChannel pipeline, with desktop source buttons (`avfvideosrc`, SMPTE and snow patterns) and
  colour buttons for it. All of that goes: `GStreamerPipelineBuilder` builds Android pipelines only, the source chain
  has no macOS row, and macOS starts no plugin pipeline. The plugin's `setColor` call is no longer sent by the page.
- **The Stream page's plugin tests run as Android.** 13 of them ran as macOS, a platform the plugin does not have;
  they now run as Android with the camera permission granted, and one test holds that macOS starts nothing.

### 2026-11-13 (one reader for ObservANT's `/healthz`, and one question at a time)
- **`/healthz` is read by key in one file.** The status line, the stats panel, the camera settings and the
  questions panel each read the body by key, with the `cat` fallback and `privacy == 'pixelate'` typed twice. They
  now take their fields from `ObservantHealth` (`lib/Pages/StreamPage/observant_health.dart`); a source test
  fails when another file reads `detection`, `cat`, `stats` or `model_runs` by key.
- **The tests read a real answer.** `test/fixtures/observant_healthz_idle.json` is what
  `kataglyphis_observant --camera test` (OxidANT 7abcc12, with its model) answered, unchanged; every number of the
  stats panel must be found in it. It is a copy taken once, not ObservANT's own golden: BACKLOG.
- **An answer needs `ok` to count.** The stats panel and the questions panel also read a body without `ok`;
  every ObservANT sends it, and the status line and the settings required it already.
- **One poll at a time.** A `/healthz` request may take 8 s to fail and the page asks every 2, 3, 5 and 10 s, so
  requests to a slow camera piled up. The status line, the stats, the peers and the settings now skip a tick while
  the request before still waits (`PollGate`); a read-back after a save is not skipped.
- **The questions panel asks again when the page shows.** It asked once, at its start, whether a language model
  answers; a camera that got its model later is now offered when the Stream page comes back into view.

### 2026-11-13 (the web and native twin files share their types)
- **A drifted twin fails the analyzer on every lane.** `observant_api_stub.dart` and `observant_api_web.dart` each
  implement `ObservantApi` (`lib/Pages/StreamPage/observant_api.dart`) and export `createObservantApi()`; the stream
  page and the camera settings page call through that type, and the widgets still take plain functions. Both view
  files hold `const WebRTCViewBuilder buildWebRTCView = WebRTCView.new` and a `PlaybackStatsSource`
  (`webrtc_view_api.dart`), and the stream page builds the view through the constant. Before, the two sides were free
  functions picked by a conditional import and kept in step by a comment, so only a `[ci web]` run noticed a drift.
- **No behaviour changes.** The five panels on the stream page and the settings panel are no longer `const`, because
  a method of an object is not a constant.

### 2026-11-13 (AMD packages carry AMD's plugin MIGraphX module; the hook pair)
- **Not run with AMD's module.** Everything below is proven on fixtures on an arm64 host. No AMD candidate of this
  layout was built, no native build ran, and nothing ran on a card: BACKLOG, *The Linux AMD packages have not run with
  the plugin module*.
- **The pins move.** OxidANT d3c45e3 to a8fa8d5 and AccelerANTgine 71b89a4 to d577307: both register AMD's plugin
  module `libmigraphx-ep.so` under the name `MIGraphX` instead of loading the in-tree provider, which the rocm image
  no longer has; AccelerANTgine's `decode_detections` also cuts boxes to the frame. ANTfrastructure d66d390 to
  ed3d170: the profile checker expects `MIGraphX`, the bundle census takes `--library-path`, and the consumer hook
  pair; it also carries the x86-64-v3 baseline for amd64, which no published image has yet (BACKLOG, *The amd64
  packages get a CPU floor*). The bridge's surface, both `Cargo.lock` files, the texture ABI and the hub's
  `versions.env` are unchanged.
  What the hub pin needed here: two fixtures wrote the old provider name, and one passage of
  `project-operations.md` repeated text the hub's BACKLOG now holds.
- **An AMD build stages the plugin module.** `KATAGLYPHIS_ORT_PROVIDER=migraphx` takes the CPU ONNX Runtime
  (`ORT_LIB_LOCATION=/usr/local/lib/onnxruntime-cpu/lib`; the candidate workflow reads the prefix from its matrix
  row) and `$ORT_AMDGPU_EP_ROOT/lib/libmigraphx-ep.so`, whose name and place `rust_builder/linux/ort-device.cmake`
  asks the hub for. No `libonnxruntime_providers_migraphx.so` is staged, expected or listed any more.
- **The module stays the image's bytes.** The closure gives it no `$ORIGIN`, compares it with the image's module
  after every other step and stages the image's plugin texts as `licenses/onnxruntime-ep-amdgpu/` (OxidANT's
  helper). `check-bundle-closure.sh` hands the census the launcher's library path, `lib/glibc:lib`, for an AMD
  bundle only. A bundle with both GPU modules, or with an in-tree provider beside the plugin, is refused.
- **Package checks.** `verify-gpu-candidate.sh amd x64` requires the image's module and texts in tar, DEB and
  AppImage and proves the core as the wheel's stripped twin; exact wheel bytes are asked for NVIDIA only.
  `check-packaged-onnx-runtime.sh`, which the clean-host job runs, asks an AMD package for `migraphx` by name, which
  must fail at the registration of the package's own module, and for `auto`, which must run. The package checks and
  the card profile unset `ORT_AMDGPU_EP_ROOT`.
- **Licence inventory.** `libmigraphx-ep.so` has its own row with AMD's MIT text, taken from the source archive the
  hub pins by SHA-256; the ONNX Runtime row lost the in-tree provider.
- **Hooks.** `scripts/git-hooks/pre-commit` hands the commit's index to the hub's hook (checks of what is staged,
  in seconds; it used to run every gate, and nothing under `git commit -a`) and keeps the PowerShell lint, which it
  now also runs when the staged list is longer than a pipe holds (the old `printf | grep -q` skipped it there).
  `scripts/git-hooks/pre-push` is new: the hub's push hook, which runs `run-lint-gates.sh` in full and then
  `scripts/linux/pre-push-checks.sh`. That file is new too: the script suites, which the native lane now runs through
  it (`--lane`). Called bare, as the hook calls it, it skips the two suites that need the image; their headers say so
  (`# suite-lane-only:`). On the Pi a push takes about 8 min. The wrapper's own stale-recipe loop is gone; the hub's
  `mutation staleness` gate does it.
- **Tests.** 40 mutation recipes for the new lines, each proven by hand, and the two recipes for the suite runner
  re-pointed. `test-verify-gpu-candidate.sh` has an AMD leg that runs on every host, and `test-gpu-host-runtime.sh`
  runs the closure script's AMD block on a fixture bundle.

### 2026-11-12 (the web playground reads thinking models and server errors)
- **A server's error is shown in its own words (audit genai-native-6).** The web build's chat client cast the answer
  without checks: a 200 answer that carried an `error`, an empty `choices` list or a `null` content ended as a Dart
  type error under "The model failed". An `error` object or text, in a whole answer or in a stream line, now ends the
  answer with the server's text, and an answer without choices or one that is no JSON says so. A failure reads as its
  reason alone, without Dart's `Bad state:` in front.
- **Thinking is not the answer (audit genai-native-4).** `reasoning_content`, `reasoning` and a `<think>` block inside
  the text are counted and never shown, also a block that never closes or a tag cut over two chunks. As in OxidANT's
  `answer.rs`, the white space after a block is dropped, and a `</think>` without its `<think>` makes the text before
  it thinking: a whole answer shows none of it, a stream has shown it by then. A reply without a word is a failure
  that says why, not an empty bubble: `the model gave no answer (finish_reason length): it spent its budget thinking
  (412 characters of thinking, 128 tokens); set a larger maximum of new tokens or switch thinking off at the
  endpoint`. A model that ended by itself reads `it only thought` and is not told to raise the budget.
- **A silent endpoint fails after 300 s** instead of leaving the page busy for ever. That is OxidANT's limit for a
  request; here it runs until the first byte and again after each one, and the request is aborted. A server sends a
  whole answer when the model is done, so the default request must finish inside 300 s, as on native builds. Stop
  while the body arrives ends as stopped, no longer as a failure.
- **The reading is plain Dart with tests.** `endpoint_reply.dart` (stream lines, whole answers, `<think>`) and
  `endpoint_chat.dart` (the client over an injected transport) run on the VM; `web_endpoint.dart` keeps only `fetch`
  and reads the body as it arrives. Tests: `test/endpoint_reply_test.dart`, `test/endpoint_chat_test.dart` and, in
  Chrome, `test/web_endpoint_test.dart`. The fake `fetch` of `observant_api_web_test.dart` moved to
  `test/support/fake_fetch.dart` for both.
- **Not in this change.** The web build still asks for one whole answer (LAI-F2's choice; an event stream is read
  when a server sends one). It sends no `top_p` and `top_k`, the thinking is shown nowhere, and on native builds an
  answer without words is still an empty bubble. Nothing was run against a real server or a real thinking model.
- **The OxidANT pin moves from 0c85e0b to d3c45e3**, so native builds follow the same thinking rules (`answer.rs`
  there), and the detector drops a row with no such class or with swapped corners, as the family's other two
  detectors do. The bridge's surface is unchanged: no binding was regenerated, and the licence inventory matches.

### 2026-11-12 (OxidANT pin: H.264 first on Windows)
- **OxidANT moves to 0c85e0b.** On Windows the packaged camera service lists H.264 before VP8 in its offer (owner,
  2026-11-12): the installer test's new diagnostics showed viewers taking VP8 and `vp8dec` never producing a frame.
  The pin also brings a non-blocking webcam stop, `text_cancel()` during a model load, the Ollama-style stream error and
  OxidANT's own hub pin. The bridge and the lock file are unchanged.

### 2026-11-12 (the local gates see stale mutation recipes)
- `scripts/linux/run-lint-gates.sh` checks the mutation recipes before the gates: a refactor that moves a line a recipe
  names made it stale, and only CI's mutation gate said so after the push (6 of this repo's last 41 runs of that gate
  failed). The hub's `verify_mutations.py --stale-check` takes a tenth of a second. `core.<pid>` and `vgcore.*` files
  are ignored.

### 2026-11-12 (the Windows installer test says why its viewer got no picture)
- Since the Windows image carries the VP8 plugin, the packaged camera service offers VP8 beside H.264 and the test's
  `webrtcsrc` viewer connects without decoding 60 frames in 90 s. The test only printed the viewer's last lines. It now
  runs the viewer with `-v` and GStreamer's warnings, and on a failure prints the negotiated caps and the service's own
  log. Its end-of-run log dump never printed anything (`Get-ChildItem -Filter -Exclude` on a bare directory matches
  nothing); it filters by name now. VP8 stays in the package: this finds the cause first.

### 2026-11-12 (hub pin, Android NDK 30)
- **The hub moves to d66d390 and the APK builds with NDK 30.0.16248370.** The CI image is built from the hub's
  `develop` and ships that NDK since the hub's November round; the app still named 29.0.14206865, which the image no
  longer has, so Gradle tried to install it into the read-only SDK and the Android lane failed at configure for every
  commit. `android/build.gradle.kts` names the image's NDK again. The hub pin was 152 commits behind; no shared file
  this repo takes from it changed (`sync-shared-config.sh --check` agrees) and the consumer-pin gate passes.
- **The Dart `sqlite3` package moves to 3.8.0 with it.** The hub's pin fetches the 3.8.0 build of `web/sqlite3.wasm`,
  and the web-artefacts gate holds the lock to the same release; the lock still said 3.7.1, so the Linux lane failed
  right after the pin moved. `pubspec.yaml`'s floor is `^3.8.0`, only that one lock entry changed, and the
  third-party inventory is regenerated for it.

### 2026-11-12 (OxidANT and AccelerANTgine pins)
- **OxidANT moves to 276d9e0.** The webcam preview keeps the camera's rate while the model is busy, a session that
  cannot start or that ends says why through its stream, and Stop returns at once instead of holding the UI thread
  for the running inference. `text_cancel()` also ends a turn whose local model is still loading.
- **AccelerANTgine moves to 71b89a4.** Its camera pipeline keeps one frame instead of a queue of old ones, a stream
  that ends or breaks is visible with the element that failed, and a model directory outside ASCII loads on Windows.
- The bridge is unchanged (`verify-frb-bindings.py` agrees), and so are both lock files, so the third-party
  inventory stays as it is.

### 2026-11-12 (a stream is a frame, Android's stream page)
- The web view shows the video once its first frame is there. It dropped its status overlay when the
  stream object arrived, which is with the camera's offer and before ICE has connected: a viewer
  whose network let no media through looked at a black picture for ten seconds, then at another.
  The 15 s limit that rebuilds a silent connection now runs until that frame.
- Android: Play after Stop plays again. Stop releases the plugin's pipeline, so the bare `play`
  failed with "play failed"; the page sets the last pipeline again.
- Android: the plugin runs `setPipeline`, `play`, `pause`, `stop`, `setColor` and `diagnose` on a
  thread of its own and answers on the platform thread. They wait for the camera for up to 20 s,
  which on the platform thread froze the app until Android offered to close it.

### 2026-11-12 (questions about the visits)
- "What the model was told" belongs to the last answer only: after a summary, a refusal or a stop
  it still showed the facts of an earlier question.
- An answer without words is shown as a failure with the model's finish reason, not as an empty
  bubble; a model that spends its budget thinking returns exactly that.
- The answer follows the app's language when it changes while the panel is open; it stayed in the
  language the panel was opened in.
- An answer that arrives after the page was left no longer notifies a disposed controller.

### 2026-11-11 (webcam view, web stream lifetime)
- The Rust webcam view says when a session ends before its first frame (a missing model, a busy
  camera): the status only flipped to "Stopped". A running session without an event for 5 s
  shows "no frames" instead of its last rates, a stopped one keeps no boxes or rates on screen,
  and a camera-listing error is no longer wiped by the next detection.
- Refreshing the camera list drops a selection that is gone, falls back to the test pattern when
  no camera is left and says so; the dropdown no longer holds a value its list lacks.
- Detection events update the overlay and the status line through a notifier in their own
  repaint layer, instead of rebuilding the whole form for every inferred frame.
- Web stream: a tab opened in the background no longer starts a session nobody watches, and a
  tab hidden and shown again after its last view left still closes its session after the
  keep-alive.
- The visit chart labels its bars by calendar day, so they stay right around a clock change.

### 2026-11-04 (AccelerANTgine pin)
- **AccelerANTgine moves to 82597da, with its CUDA probe.** It also takes that repo's `gst-plugin-scanner` packaging, which
  only a top-level AccelerANTgine installs: this app's bundles still have no scanner and keep the fork off, and no script
  here calls its CLI, whose `--webrtc` now exits 1 on a failed stream. The third-party inventory and the bridge are unchanged.
  A real NVIDIA package with these pins is still open ([`BACKLOG.md`](BACKLOG.md)).

### 2026-11-04 (LAI-F5)
- **Questions on the Stream page.** A camera whose `/healthz` says `"ask": true` offers *Ask about the visits* and
  *Summarise today* under its visit statistics, through OxidANT's `/ask` and `/summary`. The panel states that the answer
  comes from the visit figures and may be wrong, shows those figures, and shows the camera's own words on a failure
  ([Questions on the Stream page](docs/source/observant.md#questions-on-the-stream-page)). OxidANT's pin moves for
  it, with the bridge regenerated; its `text_embed` also reaches a local model now.

### 2026-11-03 (allow debt)
- **`web/sqlite3.wasm` is no longer tracked.** The native and web lanes fetch it through the hub's checksum-verified
  `setup-sqlite3-wasm.sh`, then run `check-web-artefacts.py`, which reads the lock against the pin; the web lane fails a
  build without the file. For a local web run, fetch it once ([Getting Started](docs/source/getting-started.md)).
  `large-files.allow` is gone.
- **`rust_builder/cargokit/build_pod.sh` is POSIX sh**, which the podspecs run it with: no array, `[[` or `source`.
  `test-cargokit-build-pod.sh` runs it under this host's sh, not on macOS. `shellcheck-warnings.allow` has no rows left.

### 2026-11-03 (fresh registry)
- **No bundle pairs webrtcsink with an in-process scan.** The Flutter plugin's bundle carries neither webrtcsink nor a
  scanner, and `check-bundle-gst-elements.sh` now refuses `libgstrswebrtc.so` there. `package-producer-bundle.sh` fails
  without `gst-plugin-scanner` instead of warning and naming a wrapper it did not write.

### 2026-11-03 (hub units)
- **Windows model staging takes its scratch directory from the hub's `New-TemporaryDirectory`**, imported only when it
  fetches; `-VerifyOnly` loads nothing new. `Installer.PEReuse.Tests.ps1` reads through the harness's
  `Get-TestFunctionNames` and `Assert-TestAstCommand`, which now pins the literal `Initialize-BuildDirectory` call, and
  `OrtRunner.Tests.ps1` writes its wheel with `Write-TestFileTree` and `New-TestZipFile`.

### 2026-11-03 (model v2)

- **The shipped detector is `deim_dfine_n_coco-v2`**, through the OxidANT pin and its `models.lock`. The third-party
  inventory is regenerated for the moved gitlinks. `--detect-check` on the AMD package from run
  41583499149 finds two cats on an RX 9070 XT with DirectML.

- **`verify-gpu-candidate.sh` calls the hub's `ort-package-proof.sh`** instead of carrying its ORT library and
  notice checks; the GPU preflight requires that file. The arm64 ObservANT install test also fetches OxidANT,
  whose `models.lock` its detector model reader needs.

### 2026-11-02 (perf-host)
- **`quality-report.sh --perf-host` latency** in `quality-report.toml`, with `scripts/linux/perf-host.sh`, the app's `--detect-latency` and a tracked `perf/baseline-<cpu>.json`.

### 2026-11-02 (packaging follows the lock)
- **The real ObservANT packagers run on a fixture lock.** `package-observant.sh --models-lock` and
  `Package-ObservANT.ps1 -ModelsLock` take the lock to fetch from. `web.yml`'s package jobs repackage
  with the producer just built and check that the finished tar, .deb, AppImage and Windows zip carry
  the fixture model and not the shipped one. `windows-x64.yml` also runs
  `DetectorModelFile.Tests.ps1` by name. New `scripts/linux/observant/lib/locked-model.sh`,
  `test-observant-locked-model.sh` and recipe `consumer.omni-package-model-from-lock`.

### 2026-11-02 (one owner per fact)
- **The model file name comes from OxidANT's `models.lock`.** `verify_detector_model.py` and the new
  `scripts/windows/Get-DetectorModelFile.ps1` read its first `.onnx` row and require the matching
  LICENSE and NOTICE; packaging, its installer checks and `observant.toml` no longer name the file,
  `runtime_paths.cc` takes a bundle's only `.onnx`, and `License.rtf` names the model, not its file.
  The package fixtures now run on a lock naming another file.
- **COCO names come from `detectorLabels()`.** `coco_classes.dart` is gone; `class_labels.dart` keeps
  only the German names by class id, and shows the given name where the Rust core did not load.
- **One page table.** `lib/app_pages.dart` replaces six navbar configs and the router's positional
  page list; `test/app_layout_test.dart` and `check-web-browser.sh` (through `app-page-routes.sh`)
  read it, so `/aiPlayground` is now covered by both.
- **One CMake reader of OxidANT's `ort-devices`**, `rust_builder/linux/oxidant-ort-devices.cmake`,
  replaces the Linux and Windows copies. Five new `consumer.omni-*` mutation recipes.

### 2026-11-02 (AGENTS.md matches the tree)
- **The lint gates hold it there.** `run-lint-gates.sh` and the Linux x64 lint job run the hub's
  `verify_agents_drift.py`.
- **`AGENTS.md` names what the tree holds.** Section 5 names every workflow, program, bench-history key
  and `--perf-host`; section 1 names `WindowsGpuBuild.Common` and the eye firmware's protocol crate.
  `generate-docs.sh` publishes `ai-playground.md` and `third-party-components.md`. `BACKLOG.md` lists
  LAI-F4, LAI-F5 and the fresh-registry webrtcsink risk.

### 2026-11-02 (shared script helpers)
- **Entry scripts share one flag loop.** `scripts/linux/lib/entry-options.sh` replaces the copied
  `while`/`case` parsers in the APK, closure, toolchain, format, ESP32 and ObservANT scripts and in
  `bundle-options.sh`; flags, messages and exit codes stay, and a trailing value flag on the closure
  scripts now says it needs a value where it stopped silently. New `test-entry-options.sh`.
- **Lanes and GPU scripts share their checks.** `ci-options.sh` holds every lane's help lines and
  refusals, `ci-lane-libs.sh` their library set, `gpu-script-common.sh` the candidate target table.
- **Suites share their setup.** `tests/harness-bootstrap.sh` and `tests/fixture-common.sh` own the
  hub-harness bootstrap, mutant reruns, stub writers and refusal checks; the brand-icon mirror case
  now gets its PNG frame from the hub's `t_write_png`.
- **Windows scripts share their checks.** `Initialize-EntryScript.ps1` owns the strict preamble,
  `WindowsInstallerCheck.Common.psm1` the MSI, MSIX and `/healthz` assertions, and
  `tests/OmniTestFixtures.psm1` the Pester helpers; `WindowsOrtRunner.Common` reports through one
  finding verdict, and `Resolve-RunnerOrtLicense` leaves provider validation to `Assert-RunnerOrtStamp`.
- The commented-out blocks in `assets/documents/README.md` are gone; the rendered text is unchanged.
- The license mutation recipes follow the shared helpers, and a new recipe guards the one verified firmware-tool download.
- **Copies kept on purpose.** `observant/bench/model.sh` stays free of a helper file because it runs alone
  on a board. `package-producer-bundle.sh` keeps its soname loop because it runs inside the build
  container, outside the repo's library tree. The `Package-*` license calls stay in each script
  because `Installer.PEReuse.Tests.ps1` pins them per package. Third-party license texts are verbatim.

### 2026-11-01 (cv)
- **Class ids reach the Rust core.** `RustWebcamView` passes `WebcamStreamConfig.classes`, `[0]` by
  default, with a picker over OxidANT's `detectorLabels()`; boxes are labelled with class names, and
  the view shows each `DetectionEvent`'s backend and execution provider. It uses the bindings that
  `generate-frb-bindings.sh` produced for the OxidANT pin carrying `detect_rgba`, `detector_labels`,
  `WebcamStreamConfig.classes` and the event's `backend`/`execution_provider`.
- **`--detect-check IMAGE` and its release-lane gate.** The app decodes the image and requires at least
  two class-15 boxes at score 0.4 or more; the lane runs it on `two_cats.jpg` and on a blank frame,
  which must fail. New `test-detect-check.sh`, recipes `consumer.omni-detect-check-photo` and `-blank`.
- The webcam frame integration test requires `ort on cpu` from the real core's event.

### 2026-11-01
- **The AI Playground saves its settings, never the API key.** Each change is written to
  `ai_playground_settings.json` in the app's support directory (local storage on the web) and
  restored at the next start; `PlaygroundSettings.toJson` leaves the key out, so it lives in memory
  only. `test/ai_playground_settings_test.dart` plants a key, scans every saved byte for it and
  restores the rest. `path_provider`, already resolved through ANThology, becomes a direct dependency.
- **Seed, JSON schema and stop strings in the AI Playground.** The form takes all three and sends
  them as `seed`, `response_format` and `stop`: through OxidANT's `text_generate` on native builds,
  in the fetch body on the web. See `docs/source/ai-playground.md`.
- **The Linux lanes decode text in the built app.** `integration_test/text_generate_test.dart`
  runs OxidANT's `text_generate` on the chain GenAI: the hub's tiny model must decode `abc` to
  exactly `defg`, SmolLM2-135M (from OxidANT's `llm.lock`) must name Paris, and a recording loopback
  server must see the playground's `seed`, `response_format` and `stop`.
- **ObservANT streams on its first start again.** OxidANT moves to `c1474de`, whose
  `ensure_gst_initialized` leaves `GST_REGISTRY_FORK` unset when the caller names a plugin scanner.
  Since OxidANT `c7d3593` it had set `GST_REGISTRY_FORK=no` under the launchers' own
  `GST_PLUGIN_SCANNER`, so a fresh registry was scanned in process; where the filesystem listed
  `libgstrswebrtc.so` before the encoders, webrtcsink found no codec and the service exited
  (`No codec available for encoding stream video_0`, `web.yml` runs 41275429526 and 41278759760,
  every Linux package format; the Windows x64 MSI failed in the same run, and `install::adopt` names
  its scanner the same way). `test-observant-package.sh` now starts the service on a
  fresh registry with that plugin listed first. The move regenerates the bridge's Dart side: the
  Stream page's view asks for persons (`classes: [0]`), as its engine did before, and the AI
  Playground passes no stop strings. The license inventory records OxidANT's new `Cargo.lock`.
- **A failed ObservANT service check prints the service's log.** `test-observant-package.sh`
  shows the last 40 lines of the service's own log under the idle, user-copy, installed-copy and
  flatpak checks when one fails; before, the CI log only said the process was gone.
- **The WebRTC view tests no longer lose an offer after a reconnect.** The signalling stand-in
  (`test/support/gst_signalling_stand_in.js`) gave every message its own `setTimeout(0)`; Chrome
  clamps a timer nested five deep to 4 ms, so after the reconnect chain the offer's unnested timer
  could overtake `sessionStarted`, gstwebrtc-api dropped it, and `webrtc_view_test.dart` hung at
  "Negotiating" from the frozen-picture case on. Each socket now delivers from one FIFO queue, one
  message per task, as a real socket orders them.
- **The native lane discovers its test suites.** `scripts/linux/lib/suite-inventory.sh` replaces
  the lane's hand list: every tracked script suite runs as its own gate unless it names another
  runner with `# suite-runner:`, and the inventory gate fails when nothing is discovered or a named
  runner does not name the suite. It prints `0 unreferenced suites`; before, 15 suites ran in no
  push lane, and `test-espup-env.sh`, `test-observant-flatpak-verdict.sh` and
  `scripts/windows/tests/test-ort-device.py` ran nowhere. `test-ort-device.py` now runs on the
  `windows-x64.yml` runner on the pinned Python, in a system temporary directory instead of a
  sibling of the checkout. `test-suite-inventory.sh` and eight mutation recipes in
  `ort-license-mutations.json` prove the gate. `test-espup-env.sh` clears the image's
  `RUSTUP_HOME` and `CARGO_HOME`, so its fallback case passes inside the lane's image too.
- **Dart coverage reaches quality-report.** The lane keeps `logs/coverage/lcov.info` past
  `flutter clean`, `reusable-linux.yml` uploads it as `omni-accelerant-linux-<arch>-coverage`, and
  `quality-report.toml` reads the x64 artifact of the same-SHA `linux-x64.yml` run.

- Flutter's generated `ios/Flutter/ephemeral/flutter_lldb_helper.py` and `flutter_lldbinit` are ignored and untracked like the other ephemeral files; the helper's `lldb` import had counted as a ty diagnostic wherever no system LLDB was installed.
- **The frame-timing history is a bench-history artifact.** The hub's `frontend-perf-report` action now
  delegates to `bench-history` (artifact `bench-history-frontend-perf-x64`, kept 90 days), and
  `quality-report.toml` declares it as a `benchmark` output for fleet-health.
- **Shell allowlists emptied: trailing-conditional 18 -> 0, comment-size 5 -> 0, shellcheck warnings
  8 -> 5.** The 18 predicates in `container-steps.sh` and the ObservANT package and update tests end
  with explicit `return 0`/`return 1`, with the same answers. The two packaging scripts and two ESP32
  scripts print `--help` from a `usage()` heredoc with byte-identical output, and their headers are one
  line; `Run-AgenticLoop.sh` matches the hub template. `codeql-android.sh` returns when `cd` fails,
  `run_cmake_format_check` passes the venv directory to the one call that reads it, and the icon
  fallback array is exported. Both empty allowlist files are removed. Only the five vendored Cargokit
  shellcheck rows remain.
- **The Windows ONNX self-check suite passes on Windows runners.** Its process probe compared the
  working directory with `AppDomain.BaseDirectory` as raw strings; .NET Framework expands the 8.3
  name in the runner's `TEMP` (`RUNNER~1`) only in the working directory, so three tests saw exit
  code 5 on both Windows lanes. The probe now compares long path names for the working directory and
  `ORT_DYLIB_PATH`, and prints the expected and actual path on a mismatch. `Test-OnnxSelfCheck.ps1`
  is unchanged: the self-check still runs in the package directory with only the bundled runtime.
- **PowerShell complexity findings 14 -> 7.** `Build-Windows-Container.ps1`, `Invoke-Renovate.ps1`,
  `Package-OmniAccelerANT.ps1` and `Start-Windows.ps1` build their argument lists, GPU file list,
  runnable-build search, AOT copy and ASan staging in named helper functions;
  `WindowsOrtRunner.Common` checks proof inputs and the stamp's provider verdicts in two private
  helpers; and the installer wiring suite asserts through two helper functions. Behaviour is unchanged.
- **Python static analysis is strict.** `python-static.yml` passes `strict: true` to the hub's
  reusable workflow on every push, PR and dispatch, after the Ruff findings (10) and ty diagnostics
  (18) reached 0: shebang scripts got their executable mode, the GPU preflight and detector-model
  tests narrow regex and import-spec results before use, and the tracked Flutter LLDB helper's
  import block and format call follow Ruff.
- The six GPU profile evidence scripts added in 3d07c6a get their executable mode, which strict
  python-static requires of every shebang script.

### 2026-10-31
- **`scripts/linux/quality-report.sh`** runs the hub's `quality-report.sh` on this checkout; the
  tracked `quality-report.toml` declares the docs build list, lane outputs and repo metrics it reads.
  The code-quality-report workflow sets `quality-report: true`, so every push and PR is graded against
  the newest successful develop record and uploads `code-quality-measurements`.
- Generate the bridge through OxidANT's `scripts/linux/frb-codegen.sh`, the one input and flag
  set, instead of a local `flutter_rust_bridge.yaml` and flag copy; the wrapper passes only this
  app's Rust root and Dart output. `verify-frb-bindings.py` runs OxidANT's checker.
- Check the committed bridge pair on every push: the `frb-bindings` job in `linux-x64.yml` runs
  `verify-frb-bindings.py` and the generator wrapper's suites; three mutation recipes prove it fails
  on a changed version, hash or loader stem.
- Move OxidANT to the commit that adds the shared bridge script and regenerate the Dart side; the
  detector profiling API reaches `lib/src/rust/api/onnx.dart`, the third-party license inventory
  follows OxidANT's lockfile, and the GPU candidate preflight passes against the pinned OxidANT.

- `security-audit.yml` calls the hub's lockfile audit on push, PR, Mondays and dispatch; the lint gates arm the hub's `sha-pin` workflow convention.
- Reject GPU DEBs whose embedded package identity or architecture does not match the requested candidate.
- Scope GPU candidate uploads to the workflow attempt, reject replacement and make Linux clean-host checks require the same attempt's package.
- Allow the Linux and Windows GPU candidate workflows to be called by another workflow while keeping their outputs unverified and outside releases.
- Check the installed Windows MSIX's bundled ONNX model as well as the MSI when GPU candidates run their CPU installer checks.
- Forward exact direct-submodule selections through the Windows Renovate wrapper; the pinned hub must support this option.
- **The AI Playground page (LAI-F1, F2).** Chat with a language model on ANThology's chat widgets:
  any OpenAI-compatible endpoint on every platform, or a GenAI model directory in process on Linux
  and Windows through OxidANT's new text bridge, with streaming, stop and the speed figures. The web
  build fetches whole answers. OxidANT moves to 2a67ae86 and ANThology to 7b21c696; the generated
  bindings gain `text.dart`. See `docs/source/ai-playground.md`.
- Match the Windows app's ONNX Runtime texts to the chain wheel inside the image, where the wheel
  store is, and stamp their hashes beside the DLL's; the host MSI/MSIX packager re-proves that stamp
  instead of looking for a wheel store the CI host does not have (run 40522231228).
- List `file_saver_plugin.dll` in the Windows native-license inventory, test that every generated
  Flutter plugin DLL is covered, and give the x64 host packager the pinned Python its native-license
  gate runs (the host's `python` was the Store alias).

- Ship a generated inventory of every third-party component (native libraries, Rust crates,
  Dart packages, model) with the original native and crate license texts in every APK, TAR,
  DEB, AppImage, Flatpak, MSI and MSIX, list it on the app's licenses page and in
  `docs/source/third-party-components.md`, and fail packaging on a native file without an
  entry (#27).
- Check that every launcher icon derives from `images/logo.svg`; ObservANT's Linux packages
  install the logo itself and the MSI shows the app icon in Apps & features.
- Register the fallback fonts' license through ANThology's `registerAssetLicense`.
- Pin the CMake version of every Android module with a CMake build, `jni` included.
- Give the Windows x64 lane's formatter wiring check an absolute script path; the hub resolves a relative one against itself.

- Match bundled Linux ONNX Runtime libraries to one wheel and verify its original license and notices in Omni and ObservANT packages.

- Include and verify the original ONNX Runtime license and notices in Windows artifacts,
  selecting the image wheel by the exact shipped DLL hash.

- Check Android launcher resources and the full project MIT text in built APK, TAR, DEB,
  AppImage, Flatpak, MSI and MSIX artifacts using ANTfrastructure; resolve MSI entries from
  the installer file table.

- Install the CMake formatter on both platforms through ANTfrastructure's locked uv tool project.
- Reuse ANTfrastructure's valid synthetic PE fixtures in the Windows ORT and installer tests;
  keep the foreign, stale and malformed binary checks.
- Pin AccelerANTgine to its shared AST parser wiring check on `develop`.
- Clear nine first-party Ruff advisories in embedded Python by sorting imports and closing benchmark sample files promptly.
- Parse the Windows MSIX G6 wiring through ANTfrastructure's shared AST reader, failing the Pester gate on a syntax-broken build script.
- Remove the stale ShellCheck warning freeze after the shared CI option refactor cleared it.
- Verify ObservANT's Flatpak through ANTfrastructure's committed-ref and nonempty-artifact
  checks. A late builder failure with a committed app can finish; a green builder without
  one, or an empty bundle, fails. Reuse the hub's MSIX directory reset for both Windows
  installer staging paths.
- Share the host espup environment between the companion flash and camera build scripts,
  with a hardware-free regression suite for preferred, fallback and missing toolchains.
- Reuse ANTfrastructure's value-option parser in both Linux bundle checks, share the build-mode
  validator with the closure builder, and run parser mutation tests in the native lane.
- Reuse ANTfrastructure's MSIX archive reader in both Windows installer checks, failing on a
  missing or malformed manifest before product-specific assertions.
- Share ANTfrastructure's value-option parser across all five Linux CI entries and test their
  lane-specific flags, error statuses and a broken option target in every Linux CI lane. Web
  now fails loudly when CodeQL is requested instead of silently skipping the scan.
- Reuse ANTfrastructure's root-only inbound selector for Windows container builds;
  keep the existing Flutter output exclusions and deep tar filters.
- Keep optional JNI out of Windows Flutter bundles too; the ARM64 import walk
  now stays strict without an unused `dartjni.dll` dependency on `jvm.dll`.
- Use OxidANT's shared producer binary probe and container Cargo build in the
  small-board bundle packager, preserving automatic build, `--platform` and
  explicit Bash entrypoint behavior.
- Use ANTfrastructure's validated PE reader and shared assertion runner in all three Windows installer checks.
- Reuse ANTfrastructure's parameterized synthetic ELF and gst-inspect fixtures in the Linux bundle tests.
- Keep the copied Renovate bootstrap within strict complexity and trailing-return limits in CI.
- Keep the copied Renovate Git selector beside the bootstrap, so a real WSL apply uses Windows
  Git for a Windows-authored checkout and restores the same Git config on failure.
- Bootstrap a missing pinned ANTfrastructure checkout during a real Renovate apply and follow
  direct submodules' remote default tips; reports and previews do not clone.
- Verify the Renovate wrapper and shared config in CI without applying updates.
- Add shared CI quality reports, Ruff/ty analysis and a manual Python refactor preview.
  PowerShell checks cover local scripts and strictly grade the vendored Cargokit helper;
  generated local reports stay in ignored `logs/`.
- Keep one Flutter router across language, theme and breakpoint changes, preserving native
  webcam/device sessions and camera-form edits. Bottom navigation reports its selected branch.
- Open and save the landing page's bundled files through ANThology's shared native/browser
  adapters; failed file actions show localized feedback.
- Keep Android's optional JNI plugin out of Linux builds; Linux PathProvider needs no JVM,
  and the image's JDK otherwise introduces an unresolved `libjvm.so` bundle dependency.
- Reuse ANThology's dev-only layout and navigation contracts, including actual control taps.
- Consume the generated texture ABI header from OxidANT instead of repeating declarations;
  Rust checks its version before pushing frames. Version 1 signatures remain unchanged.
- Run the built WASM app through the hub's Chrome browser check on every route, at desktop
  and phone sizes; fail on console errors, missing files and external hosts. The web lane also
  proves the gate rejects planted console, Google-request and missing-asset failures.
- Serve Noto emoji and symbol fallback fonts locally through the hub's locked image store,
  including their OFL notice. A local CanvasKit alone still allowed Google font requests when
  scrolling About and the blog overview.

### 2026-10-31

- Pin the CodeQL CLI (v2.27.3), espup (v0.19.0) and espflash (v4.6.0) in `scripts/linux/tool-pins.env`
  with per-host sha256 values, and fetch them through the hub's `download_verified_file`; no script
  downloads a `releases/latest` asset any more.
- Pin the `permission_handler_windows` override to commit 3f446600 instead of `main`.
- Expect ObservANT's amd64 `.deb` and both Linux tarballs in a release, the packages
  `omni-observant-update` downloads, and test that list against the updater.

### Added

- **The Stream page's WebRTC view is tested in Chrome** (2026-10-20, owner). `webrtc_view_test.dart`
  and `webrtc_view_first_view_test.dart` run `webrtc_view.dart` on the gstwebrtc-api build
  `web/index.html` imports, read by a hybrid isolate, against `test/support/gst_signalling_stand_in.js`,
  which plays ObservANT: the gst-plugins-rs signalling protocol and a producer whose canvas reaches
  the view's video over a real in-page peer connection. 11 tests cover each stage's overlay, the
  frames and stats, the ICE servers, a camera leaving and returning, lost signalling, a rejected
  offer, a session that cannot start, a session ended behind a live announcement, a hidden tab, a
  remount, the control data channel and the keep-alive. 21 of 22 bugs planted in the view fail
  them, and they run 218 of its 221 mapped lines (Chrome's V8 coverage, measured once). The web
  lane runs them; its Chrome run measures no coverage, so the figure still cannot count them
  (`testing.md` § *Known gaps*).

### Changed

- **The README header shows OmniAccelerANT's own logo, `images/logo.svg`** (2026-10-21, owner): a
  sprinting ant over a lightning bolt, from the family set DocumANTation's
  `scripts/make_repo_logos.py` draws. The app's icons are rendered from it at their sizes:
  `assets/icons/kataglyphis_app_icon.svg` and `.png` (`flutter_launcher_icons`, the MSIX, the
  ObservANT packages), the Android launcher, the web icons, `windows/runner/resources/app_icon.ico`
  (now 16 to 256 px), `images/logo.png`, and the native-inference package's logo and example app.

- **The web lane fails on an engine from Google's CDN** (2026-10-21, owner: no visitor request goes
  to Google; ANTfrastructure 4e28bc3a). Its smoke test checks that `flutter_bootstrap.js` loads the
  engine from `canvaskit/` and that both engine wasm files are served. With the local engine,
  `flutter build web` also bundles its fallback Roboto. Emoji and symbol fallback fonts need
  their own local configuration and files; the scrolling browser check added on 2026-10-22
  enforces that too.
- **ANThology 5e57500: its suite runs in Chrome too** (2026-10-21). Its `docs.yml` checks job runs
  the Dart gate again with the tests in Chrome, so the boot overlay and SQLite loader this app
  takes from it are tested where they run (`boot_overlay_web_test.dart`, the new
  `sqlite_web_test.dart`); `footer_and_skills_test.dart` is `@TestOn('vm')`.
- **The web side is shared with jotrockenmitlocken** (2026-10-21, owner: jonasheinle.de gets every
  improvement made here, with as much code shared as possible). What both apps carried apart now has
  one owner:
  - ANThology ac9606a: the boot overlay (`dismissBootOverlay`), the SQLite loader, healthcheck and
    its widget (the strings now in en/de/fr), the locale helpers, the seven footer pages and the
    routing helpers. Gone here: `lib/src/boot/boot_overlay*`, `lib/src/db/sqlite3_loader*` and
    `sqlite3_healthcheck.dart`, the About page's healthcheck widget, `lib/utils/locale_utils.dart`,
    the seven footer config classes, `BlogPage`, the router's own footer, blog and error helpers,
    and `test/support/real_fonts.dart`.
  - The browser database keeps its name and path: they are constants in
    `lib/src/db/sqlite3_storage.dart`, pinned by `pinned_artefacts_test.dart` (AGENTS.md § 4).
  - The Open Source Licenses page is ANThology's `OpenSourceLicensesPage`, Flutter's licence
    registry, as on jotrockenmitlocken. Before, it was a hand-written list that named `provider`,
    a package this app never used.
  - The web shell (`web/css/`, `web/javascript/`) is ANTfrastructure's `shared/web/`, checked by the
    lint gates' `shared-config`. From jotrockenmitlocken it brings: the consent cookie lasts 400
    days (`Max-Age`, `path=/`), where `expires=2147483647` was unparsable and the notice came back
    every session; a dark loading screen; a fade-out; no inline script for the messages
    (`javascript/init.js`).
  - The hub's `check-dart-coverage.sh`, `frontend-perf-report.py`, `flutter-trace-summary.py` and
    `frontend-perf-report` action replace this repo's copies and the four perf-baseline steps.
    `check-web-artefacts.py` takes `pinned_artefacts_test`'s sqlite3.wasm, lock and icon checks,
    and the native lane runs it. The web lane now runs the hub smoke test against its build,
    which also checks that the shared shell is served.

- **The Rust core is in every build, with no feature switch** (2026-10-21; owner 2026-10-20: every
  Rust feature is mandatory, the target alone decides). OxidANT moves to 6192c6b (3.0.0, no
  `[features]` table; it vendors `tract-linalg` 0.23.8 with a fix for clang-cl, whose MASM-rendered
  AVX-512 VNNI kernel otherwise stops this repo's Windows x64 build, where `Build-Windows.ps1` sets
  `CC=clang-cl`) and AccelerANTgine to 81f9adc (no `RUST_FEATURES` option). Gone here:
  `KATAGLYPHIS_RUST_FEATURES` and its forwarding in `rust_builder/{linux,windows}/CMakeLists.txt`,
  the Cargokit patch that carried it (`CARGOKIT_EXTRA_CARGO_FLAGS`; `builder.dart` and
  `cargokit.cmake` are upstream's there again), the native lane's default and empty-string
  opt-out, `Build-Windows.ps1`'s default and its two feature checks,
  `Build-WindowsArm64Natives.ps1 -RustFeatures`, the plugin's `set(RUST_FEATURES "TRUE")`, the 19
  `RUST_FEATURES` preset lines, and the Rust-less `x64-Clang-Windows-*` presets with their
  `clang-*` aliases and the WiX package preset, which no lane used. Linux stages the chain ORT on
  every build, and the webcam frame test runs on every native lane run. The Stream page sends
  Windows and Linux to the Rust view by target: the `webcamInferenceAvailable()` probe, the Linux
  GStreamer MethodChannel fallback, and the Linux plugin's `setPipeline`, `play`, `pause`, `stop`
  and `setColor` handlers with their pipeline are gone, so the Linux plugin no longer links
  GStreamer and the bundle no longer carries the `jpeg` plugin only that `v4l2src` pipeline used.
  Android and macOS keep the MethodChannel pipeline. The web's wasm core has no detector now
  (`detect_persons_rgba` names the missing file system); no Dart code calls it.
- **The imprint and privacy policy publish `contact@jonasheinle.de`** (2026-10-20, owner;
  ANThology 4b52e2f). Both pages, German and English, show it as a `mailto:` link where they had
  `XX` and a link to `#`. The postal address and phone number stay placeholders by owner decision,
  so the BACKLOG row on the legal pages is closed.
- **The API docs site takes DocumANTation's theme** (2026-10-20). `generate-docs.sh` points
  `DARTDOC_BUILD_THEME_CSS` at the hub checkout's `third_party/DocumANTation/style/dartdoc.css`, as
  jotrockenmitlocken and ANThology do; the 420-line copy in `docs/source/_static/css/` (last changed
  2026-02-23) is gone. The shared sheet sets every property the copy did, so only the colours
  change: slate and sky blue become the family's green palette. In `:latest`: 909 documents with no
  dead link, the sidebar check green at 1400, 800 and 400 px.
- **Dependabot is off** (2026-10-20, owner: dependency upgrades go only through Renovate as a local
  CLI, ANTfrastructure `docs/dependency-updates.md`). `.github/dependabot.yml` and the README's
  Dependabot badge are gone, and the repository's Dependabot security-update PRs are disabled;
  Dependabot alerts stay on.
- **The README is a short overview** (2026-10-19, owner: the family's README rule). The feature
  matrix, platform summary and literature moved to `docs/source/overview.md`, the lane table and
  the by-hand API docs to `getting-started.md`, the app's Dart suite list to `testing.md`, and the
  ObservANT guide and by-hand runbook to `camera-streaming.md`, which already held most of it.
  Contributing, contact and licence are ANTfrastructure's `repository-family.md`.
- **AGENTS.md and the guides link the hub instead of restating it** (2026-10-19, hub a447ef3c).
  The family-wide procedures (branch sync, https submodule URLs, the Linux package closure with
  its glibc and GStreamer rules, the rootless engine, Rancher's per-boot binfmt and KVM, emulated
  arm64, `-v name:/path`, `dart format` and the SDK floor, the clang cfg pair, Dev Drive filters,
  raw `gst-launch` pipelines, opencode v2, the CI-round rule, Renovate's mechanics, the history
  rewrite) are links to ANTfrastructure's pages, beside this repo's own commands, numbers and
  exceptions. AGENTS.md § 2 lists topics, not facts, and its ObservANT entries point at
  `camera-streaming.md`. `doc-dupes-hub.allow` turns the hub's `doc-dupes --against-hub` gate on:
  seven restated passages before, one allowed after (the owner's docs rule). The `C:\workspace`
  mount trap is dated: images since 2026-09-26 hold no `C:\workspace` (hub CON29).
- **The API docs site has its own workflow** (2026-10-19, hub 89b098c9). `docs.yml` calls the
  hub's `build-docs.yml` with `command: bash scripts/linux/generate-docs.sh` and `site-dir:
  doc/api`: the site builds in the family image, gets the hub's `.htaccess` and 404 page, passes
  the built-site link gate and is published on a push to `develop` or `main` only, by a job no
  newer push cancels. Until now `reusable-linux.yml` uploaded `doc/api` at the end of the x64
  lane, so a red lane skipped the upload and the next push could cut it off half-way. The lane's
  `run-docs` input, its FTP step and the `SERVER`/`USERNAME`/`PW` secrets left
  `reusable-linux.yml` and `linux-x64.yml`; the lane scripts default to `--run-docs false`, and
  `Invoke-LinuxLane.ps1 -SkipDocs` became the opt-in `-Docs`. The gate in `:latest`: 909
  documents, 13 dead links, all guide links to non-Markdown repository files, which the hub's
  renderer leaves relative; `docs/site-links.allow` freezes them until it sends them to GitHub.
- **`release.yml` calls the hub's `release-publish.yml`** (2026-10-19, hub c3fc7585). Its version
  check and its tag-and-publish job are the reusable workflow's `check` and `publish` stages, both
  granted `contents: write` because GitHub checks the called file's every job against the grant;
  the `dry-run` input and the six lanes stay. What a release carries is the `collect:` block of
  the hub collector's options, the `omniaccelerant.options` the hub suite tests;
  `scripts/linux/collect-release-assets.sh` and its suite are gone, and the native lane no longer
  runs that suite. In `:latest` the hub collector with `release.yml`'s own block collects the same
  33 files under the same names as the deleted script, over uploads named as the six lanes name them.
- **The three Linux bundle walkers are the hub's `elf-closure.sh`** (2026-10-19, hub c3fc7585).
  `bundle-runtime-closure.sh` copies the GStreamer plugins first and then closes the whole bundle
  in one call (`--relocatable --no-runpath --no-default-system`, the system list as `--system`,
  ORT only from the proven chain directory, GCC 16.2's `libstdc++` and `libgcc_s` from the
  compiler's directory, then GStreamer's `libdir` and the ld.so cache); its `Runtime closure` and
  `Kept` lines now count from the files `bundle/lib` gained. `package-observant.sh` and the Pi
  Zero's `package-producer-bundle.sh` call it with `--ldd`, libcamera and ORT excluded. In
  `:latest` each produced the same files under the same names, byte for byte, as its own walker
  did: the Flutter bundle (the lane bundle's `install_manifest.txt` files in; 151 files out, G6
  green), ObservANT's 326-file bundle and its `.deb`, and the producer bundle's 211 entries on
  x86-64. The one difference: the walker installs each copied library 0644, where `cp -L` kept
  0755 on the GStreamer libraries, `liborc`, `libstdc++`, `libc` and `libnice`. The ObservANT
  package suite passes on the new packages (80 of 80).
- **Nine bash suites run on the hub's `lib/test-harness.sh`** (2026-10-19, hub c3fc7585):
  `test-check-apk-abi`, `-apk-on-emulator`, `-dart-coverage`, `-plugin-cpp-format`,
  `-rust-toolchain`, `-bundle-gst-elements`, `test-perf-reports` and ObservANT's
  `test-observant-update` and `test-observant-package`. Each case is one `t_case` with one
  assertion, and `t_summary` sets the exit code. The two ObservANT suites keep a `check` wrapper
  over `t_assert_eq`, so a failed check still shows its command's output (the updater's log, the
  maps outside the bundle) and the package suite still names each check's seconds; it exits 1 on
  a failure now, not the failure count. In `:latest` every suite passes with the assertions it
  had (5, 11, 8, 10, 12, 5, 23, 28, 80; the element suite's fifth was an uncounted check) and
  fails when its target breaks: a gate that accepts everything, a report script that prints
  nothing, an updater that does nothing, a `.deb` without its `libgstreamer`.
- **The agentic-loop runners are watched copies of the hub's templates** (2026-10-19, hub
  c3fc7585). `Run-AgenticLoop.sh` and `Invoke-AgenticLoop.ps1` keep their headers and take the
  templates' code: the bash runner sources the loop library through the bootstrap
  `scripts/linux/lib/antfrastructure.sh`, so `ANTFRASTRUCTURE_DIR` is honoured, and its `--help`
  range is `head -28 | tail -27`.
  `.antfrastructure-shared.manifest` declares `agentic-loop-sh` and `agentic-loop-ps1`, so both
  `sync-shared-config.sh --check` and `Sync-SharedConfig.ps1 -Check` now compare them; the
  `SC1090` freeze for the old `$AGENTIC_LIB` source left `shellcheck-warnings.allow`.
- **`docs/site-links.allow` freezes nothing any more** (2026-10-19, hub c3fc7585). The hub's
  guide renderer now sends a guide's link to any repository file to GitHub, so the 13 rows (links
  to workflows, the manifest, hub scripts and Cargokit's README that climbed out of `doc/api`)
  went STALE and are deleted; the file and `docs.yml`'s `link-allow` stay for the next link that
  has to. The site rebuilt in `:latest` (909 documents): with the rows the gate fails on 13 STALE
  entries, without them it passes with 0 findings.
- **The Windows drivers find nerdctl and docker through the hub** (2026-10-19, hub 1a174d9c).
  `Invoke-DartChecks.ps1` takes nerdctl from `Resolve-NerdctlExe` and runs the gate in one
  `Invoke-InLinuxContainerBuild` call, which creates the pub-cache volume and chowns it with the
  image (`bash -c` now, not a login shell; the script sets `PATH` itself). `Invoke-Renovate.ps1`
  resolves nerdctl the same way and no longer passes `-DockerExe`. `WindowsLaneGuard.Common`
  lost its own `Resolve-NerdctlExe`: the guard asks the hub's with `-AllowMissing`, and
  `Resolve-DockerExe` (`DOCKER_EXE`, Stevedore, then `PATH`) for the Windows build container, so
  `Build-Windows-Container.ps1` imports `WindowsContainerBuild.Reuse` first. Through Rancher's
  nerdctl, `Invoke-DartChecks.ps1 -SkipAnalyze` formatted 91 files with 0 changed and passed 225
  app and 4 plugin tests in 63 s; two new `LaneGuard.Tests.ps1` cases fail when the guard drops
  `-AllowMissing` or the docker lookup's `catch`.
- **`Build-Windows.ps1` moves the CI compiler cache through the hub** (2026-10-19, hub 1a174d9c):
  `Restore-CiCompilerCache -RequireModuleSafeSccache` after `Initialize-BuildCacheEnvironment`,
  `Save-CiCompilerCache` in its `finally`, in place of its own robocopy pair.
  `Test-SccacheModuleSafe` and `Move-CompilerCacheTree` left `WindowsLaneSccache.Common` with
  their two Pester cases, and `Build-Windows.ps1` no longer imports that module. In `:winamd64`,
  stopped at its first critical step, the image's `sccache 0.18.0` is refused and the planted
  cache stays where it was; with a module-safe stand-in first on `PATH` the cache moves in and
  back out, over `--version`, `--stop-server`, `--show-stats`, `--stop-server`.
- **The Windows installers read their version and sign through the hub** (2026-10-19, hub
  1a174d9c). `Package-OmniAccelerANT.ps1` and `Package-ObservANT.ps1` take `pubspec.yaml`'s
  version from `Get-PackageVersion -VersionFile 'pubspec.yaml' -Components 3 -Required` instead
  of a regex each; the app's `msix_version` read stays. `New-AppMsix` makes its throwaway
  certificate with `New-TestSigningCertificate`, in memory, where it passed through
  `Cert:\CurrentUser\My`, and `Invoke-MsixPackage -RequireSignature -SignerSubject` replaces its
  own `Get-AuthenticodeSignature` check. In `:winamd64`, `Package-OmniAccelerANT.ps1` on an app
  folder of the old Release runner's exe, `flutter_windows.dll` and `data\` wrote the 2.2.1 MSI
  (25 MB, 102 files) and MSIX (29 MB), signed by `CN=Kataglyphis` with the thumbprint of the
  `-testcert.cer` beside it; `CurrentUser\My` stayed empty, and a `pubspec.yaml` without
  `version:` is refused.

### Fixed

- **A TURN server in `webrtc_settings.json` reaches the browser with its credentials** (2026-10-21).
  Each `turnServers` entry is `{"urls", "username", "credential"}` and goes to the peer connection
  whole. The view passed `{urls}` alone, which Chrome refuses (`InvalidAccessError: Both username
  and credential are required`), so one TURN entry stopped every session. An entry without both is
  now skipped with a log line that names its URL, never its secret. The committed list stays empty;
  real credentials go into the served copy (`camera-streaming.md` § *The Stream page*).
  `webrtc_view_test.dart` checks a TURN entry's credentials in the peer connection's `iceServers`,
  and `webrtc_view_first_view_test.dart` that an entry without them still streams.
- **The ObservANT Windows viewer check accepts the signaller's second teardown message** (2026-10-20).
  After the 60 frames (`eos-after=60`), the signaller can also end with `Connection reset without
  closing handshake`, not only `receiver is gone`; release dry run 39347765224 failed on it with the
  frames decoded. A reset before the 60 frames still fails.
- **Three local tools no longer depend on this host's state** (2026-10-20).
  `LaneSccache.Tests.ps1` failed two cases on a host with its own `KATAGLYPHIS_SCCACHE_S3_*` key,
  which won over the test's file; `New-LaneSccacheS3Secret -EnvLookup` lets the test leave it out,
  and a new case proves the environment still wins. `Invoke-DartChecks.ps1` runs the plugin's
  `pub get` before analyze, which failed on the `package_config.json` a lane run leaves behind.
  `check-plugin-cpp-format.sh` takes the hub's `code_quality_require_pinned_clang_format`, so the
  image's pinned `llvm-target` clang-format wins over another release first on `PATH`.
- **An ESP32 board found only by its udev by-id link reports its MAC** (2026-10-19, OxidANT
  20a03fb). OxidANT dcce8a3 cuts udev's interface suffix (`E8:06:90:9D:3E:78-if00`) that left the
  Device page without a MAC for that board, and db1c25f makes `esp32Connect` check and fill the
  bridge's one link slot under one lock, so two connects cannot both pass. No `pub` item in
  `src/api` changed: `flutter_rust_bridge_codegen generate` 2.13.0 in `:latest` leaves
  `lib/src/rust/` and `src/frb_generated.rs` identical. The same commit moves AccelerANTgine to
  fc33fb0 (no C++ or CMake change) and ANThology to c3615ca (no `lib/` change).
- **The ESP32 scripts pass the lint gates** that 678b3e4 turned red: `build-firmware.sh` takes the
  image ref from the hub's `ci-image-ref.sh` (`KATAGLYPHIS_IMAGE` still overrides), every comment
  in the ESP32 firmware and scripts is one line, and `build-eye-demo.sh --help` prints its header
  only, no longer three lines of code after it.
- **The Linux lane's Dart coverage floor holds again.** 678b3e4 added the Device page at 31.6 %
  and its controller at 69.6 %, which put `lib/` at 89.5 % against the floor of 96 %.
  `device_page_test.dart` drives the page over a fake bridge (ports, loading, errors, telemetry,
  LED sliders, ping, disconnect), `esp32_controller_test.dart` covers every failure path, and
  `esp32_rust_api_test.dart` checks that `RustEsp32Api` hands each call to its generated binding.
  Both files are at 100 %, `lib/` at 97.6 % (2,131 of 2,183 lines).
- **The docs site's front page links resolve.** `dart doc` renders the README as the site's
  `index.html`, where its relative links to `docs/source/`, `AGENTS.md`, `BACKLOG.md`,
  `CHANGELOG.md` and `LICENSE` and the logo were 404s. They point at `develop` on GitHub now and
  the logo at `raw.githubusercontent.com`, per the hub's README rule. `dartdoc_options.yaml` lost
  its `additional-docs` list, which lacked `esp32.md` and `testing.md` and which `dart doc` never
  read: the published guides are `generate-docs.sh`'s `DARTDOC_BUILD_GUIDES` alone.

## 2.2.1+5 — 2026-10-18

### Fixed

- **The Windows ObservANT's viewer check judges the 60 frames, not the teardown.** The release dry
  run failed once after the viewer's EOS, when the signaller lost its peer and `gst-launch` exited 1;
  that one error after the EOS passes now, any other still fails.

### Changed

- **The Pi Zero bundle copies its plugins through the hub's `gstreamer-bundle.sh` too**, so a
  missing plugin fails with the hub's one error instead of a hand-written loop's, and its list lost
  `sdp`, a plugin the image never had (it warned on every build; `webrtcsink` needs only the
  `libgstsdp` library, which the closure brings).

## 2.2.0+4 — 2026-10-17

### Added

- **The app's Windows installers** (2026-10-17, owner): every release carries an MSI and a signed MSIX of
  the main app for x64 and arm64, beside the zip. `Package-OmniAccelerANT.ps1` builds them from the
  runner on each lane's own Windows runner, with WiX 7.0.0 as the image pins it. The MSI installs into
  Program Files with a Start menu shortcut; the MSIX has `msix_config`'s identity and a test certificate,
  whose `.cer` ships beside it. `Test-OmniAccelerANTInstallers.ps1` installs both on x64 and on the arm64
  device, starts the app from each without any PATH help and removes both. `WindowsAppInstallers.Common`
  now holds the MSI and MSIX code ObservANT's packaging used alone, and the release collector expects
  the four new files.
- **Windows CI keeps sccache's cache across runs** (2026-10-17): the Release job of
  `windows-x64.yml` restores and saves `.ci-cache`, and `Build-Windows.ps1` moves it into the
  container's sccache directory and back. It switches itself on with the first `:winamd64`
  that carries the hub's sccache build, `0.18.0+1bd7432.pr2809`, which fixes clang-cl's
  module importers (mozilla/sccache#2876). On the older image it stays off and the build log
  says why.
- **sccache on the local Linux lanes has its own volume and the shared S3 level** (2026-10-17,
  owner): `Invoke-LinuxLane.ps1` keeps `/var/cache/sccache` on a named volume, so `flutter
  clean` no longer means a cold compile. It binds the host's key at `/run/secrets/sccache_s3`
  (`WindowsLaneSccache.Common`), and the lane waits for its uploads on exit. With both local
  caches deleted, the native lane hit 1,232 of 1,235 compiles from the bucket and took 5 min
  48 s, against 6 min 50 s cold. The web and android lanes pass with the level too.
- **The local Linux lanes run on a Linux host with a rootless engine** (2026-10-17): the
  driver runs them as root there, which is the host user, with `TAR_OPTIONS=--no-same-owner`.
  Before, uid 1001 could not write the checkout (`.dart_tool/package_config.json: Permission
  denied`). On such a host the driver also no longer reads Windows' `ProgramFiles`.
- **Turn the picture from the Stream page** (2026-10-16, owner): ⟲ and ⟳ beside each camera's
  name turn it a quarter each way, and the camera keeps it in its `settings.json`, so every
  board can sit at its own angle. The Camera page could do it before; now it is one click
  from the stream.
- **ObservANT without sudo** (2026-10-16): the tarball's `observant --install --user` installs
  it for the calling user, as a systemd user service with linger, its own settings in
  `~/.config/omni-observant/observant.toml` and a nightly user timer that installs a newer
  release's tarball once it matches `SHA256SUMS`. A Raspberry Pi 4 (himbeergsaelzweckle) runs
  it so. `test-observant-package.sh` and `test-observant-update.sh` cover it, the latter also
  without dpkg.
- **A Windows arm64 ObservANT** (2026-10-16): cross-built in `:winarm64`, its MSI installed and
  tested on `windows-11-arm`, and part of every release.
- **A release dry run** (2026-10-16): `gh workflow run release.yml --ref develop -f dry-run=true`
  runs every lane and the collector on `develop` and publishes nothing.
- **The Raspberry Pi 3 runs ObservANT** (2026-10-15, owner). himbeerGsaelz, a Pi 3 Model B with a
  Camera Module 3 Wide, runs the arm64 `.deb` at about 2 s per detection, 226 MB of memory;
  `docs/source/camera-streaming.md` § *Where it runs* lists every camera now.

### Fixed

- **The app flatpak starts again** (2026-10-17): it aborted at once (`No provider of
  eglGetPlatformDisplayEXT found`), because the launcher of the same day ran it under the bundled
  glibc 2.43 while org.freedesktop.Platform 26.08's Mesa needs 2.44. The hub's `bundle-loader.sh` now
  takes the bundled glibc only when the host's is older, and keeps it in `bundle/lib/glibc`;
  `runtime_paths.cc` turns GStreamer's scanner fork off wherever the bundled plugins are, since the
  bundle ships no scanner. The native lane starts the app flatpak for 20 s, and the bundle on both
  glibc paths (`KATAGLYPHIS_BUNDLED_GLIBC=1` forces the bundled one).
- **Whole-frame false visits** (2026-10-17, owner): ObservANT drops a detection covering more
  than `max_box_area` of the picture (default 0.9) before it counts. Eight of the test Pi's last
  20 visits were such boxes at scores near 0.3; `max_box_area = 1` keeps them.
- **The Linux app starts outside the build image.** The bundle carried GStreamer and ONNX
  Runtime but took `libstdc++` from the system, and the image's is GCC 16.2's
  (`GLIBCXX_3.4.36`), newer than any distro's, Ubuntu 26.04's included. It travels in
  `bundle/lib` now, and the `.deb` declares `libc6 (>= 2.43)`: the image's ORT and orc need its
  glibc, so the app runs on Ubuntu 26.04 and newer. Debian 13 and Ubuntu 24.04 need the image's
  loader as ObservANT carries it (ANTfrastructure BACKLOG CON97).
- **A clean-host job proves it** after each Linux lane: a bare `ubuntu-26.04` (`-arm`) runner
  installs the `.deb` with apt and starts it, the AppImage and the unpacked tarball for 20 s
  under Xvfb, the way the lane's launch smoke does inside the image.
- **The image's glibc travels too** (2026-10-17), so the app starts on Debian 13 and Ubuntu 24.04:
  `omni_accelerant` is a launcher that runs `omni_accelerant.bin` through the image's loader,
  kept beside it because Flutter finds `data/` from `/proc/self/exe`. The `.deb` no longer asks
  for `libc6 (>= 2.43)`. The flatpak installs the bundle whole, so its runner finds `data/` too.
- **The `.deb` declares `libegl1`, `libgles2` and `libgl1`.** That job's first run (38973418685)
  aborted the app at once with `Couldn't open libEGL.so.1`: libepoxy loads the GL libraries at
  run time, so no `NEEDED` names them, and GTK does not depend on them. Every desktop has them; a
  bare Ubuntu does not.
- **The Windows ObservANT carries ONNX Runtime's own DLLs**, the VC++ runtime included, so
  it starts on a Windows without Visual Studio's redistributable.
- **`inference = "auto"` runs the model on 1 GB boards** (OxidANT f8a2dfc). It skipped the model
  below 1024 MiB, but a 1 GB Pi 3 reports 905 MiB, so it streamed without detection; the line is
  768 MiB, above a 512 MB Pi Zero 2 W's ~430.

### Changed

- **The Linux app loads only its bundled GStreamer plugins** (2026-10-17, owner: the family's own
  GStreamer, never a distro's). `runtime_paths.cc` empties the system plugin path when the bundle
  carries its plugins, so a host's distro plugins never load beside them.
- **The app bundle and ObservANT copy their GStreamer plugins through the hub's
  `gstreamer-bundle.sh`** (CON100): one shared copy with one error for a missing plugin, instead
  of three hand-written loops; the app's element gate is the hub's `check` behind a thin wrapper.
- **The hub at `5c65bec8`, AccelerANTgine at `24de58f`.** The app's AppImage and ObservANT's take
  the image's pinned AppImage runtime instead of downloading `continuous` (`appimagetool` 1.9 never
  read the staged one), and ObservANT's packager uses the hub's `app_packaging_appimage_runtime_file`
  instead of its own copy; the bundle launcher leaves no stray child behind its `exec`; the linked
  AccelerANTgine library gives the bundle's GStreamer a registry of its own.
- **A gate proves every pipeline element loads from the bundle alone.**
  `check-bundle-gst-elements.sh` runs the image's `gst-inspect-1.0` under the app's plugin
  environment for each element the Linux pipelines name, after the closure gate; a stub suite
  plants the ways it must fail, and a Dart test ties the list to the Dart pipelines.
- **The Windows ObservANT ships the web build as Linux does** (2026-10-17): without the `wimp` and
  `webparagraph` renderers and the `*.symbols` maps (about 18 of 55 MB less), and on x64 with a zopfli
  `.gz` beside each file the server gzips, so the service no longer compresses them at run time.
  The arm64 package still gzips at run time: its producer cannot run where it is packaged.
- **One icon for the family: the ant** (2026-10-17, owner). The README logos and the plugin example
  app's Android and Windows icons are now the app's own ant (`assets/icons/kataglyphis_app_icon.png`),
  which the app already used.
- **A build report that was committed by mistake is gone** (2026-10-17):
  `android/build/reports/problems/problems-report.html` (134 KiB, Gradle's problems report)
  came in with a47525e. `/android/build/` is ignored now, so the next one stays out.
  OxidANT moves to 41845f9, whose README image is a 2.1 MiB WebP instead of a 7.5 MiB GIF.

- **A camera nobody named shows its host name** (OxidANT aa3e13e) instead of "ObservANT", so
  two new cameras differ in the Stream page's list from the start; a name from the settings or
  the Camera page still wins.
- **The Dart coverage floor is 96 %** (97.2 % measured), up from 95.
- **A release carries the app for every platform** (2026-10-16, owner): the Linux packages for
  x64 and arm64, the Android APK, and the Windows x64 and arm64 apps as zips, beside the
  ObservANT packages, which were all 2.1.0 carried. `release.yml` downloads every lane's
  uploads and `scripts/linux/collect-release-assets.sh` picks and names them (a flatpak gets its
  arch, the APK comes out of its tarball); it fails on an upload it has no rule for and on a
  missing platform. Publishing moved to the hub's `publish-github-release.sh`, which OxidANT
  shares; `scripts/linux/publish-release.sh` and its test are gone.
- **The native lane's Dart tests run once**, coverage included (hub `flutter_checks.sh
  --coverage`): about 42 s less on every push to `develop`.

## 2.1.0+3 — 2026-10-15

The first release made by a merge into `main`, and the first the ObservANT cameras update
themselves from. Most of it is the cat cam, ObservANT since 2026-10-14, whose guide is
`docs/source/camera-streaming.md` § *The ObservANT package*.

### Added

- **Branches, CI rounds and releases** (2026-10-15, owner; the family's rule in
  ANTfrastructure's `docs/branch-and-release-strategy.md`). A push to `develop` runs Linux x64
  alone; the Linux arm64, Windows x64 and arm64, Android and web lanes run when a commit message
  asks with `[ci <lane>]` (`[ci windows]`, `[ci arm64]`, `[ci all]`), read by the new
  `on-request.yml`, or by hand, since every lane has *Run workflow* now. `main` moves only
  by the owner's fast-forward to a fully green `develop` commit.
- **Releases, and cameras that update themselves** (2026-10-15, owner). Every push to `main`
  runs the new `release.yml`: every lane once more, then the tag `v<version>` and a GitHub
  release with `web.yml`'s tested ObservANT packages, a `SHA256SUMS` and the version's
  CHANGELOG section as notes, only when every lane is green. A version that is released
  already, or has no CHANGELOG section, stops it within a minute
  (`scripts/linux/publish-release.sh --check`). The `.deb` brings `omni-observant-update.timer`: every night
  it installs a newer release's package for the camera's architecture once it matches the
  release's checksum, and leaves the camera alone otherwise; `systemctl disable --now
  omni-observant-update.timer` turns it off. Both are tested: the release script against a
  stand-in `gh` in the native lane, the updater against a local stand-in for GitHub in the
  package jobs (an update, no downgrade, a bad checksum, a missing architecture).

- **Visit statistics on the Stream page** (2026-10-15, owner). A *Visits* button opens the
  last two weeks: visits today and in all, the average stay, and bars per day and per hour of the
  day, counted in the viewer's own time zone. They come from ObservANT's new `/visits` (OxidANT),
  which keeps every visit of the last 30 days in `visits.json` and is read only while the panel
  is open, every minute; `/healthz`, which the page polls, stays as small as it was.
  `test/visit_stats_test.dart` covers the counting at the window's and midnight's edges, the
  average over the visits that left, and the panel opening, closing and a camera that does not
  answer.

- **The Camera page's requests to ObservANT are tested in Chrome** (2026-10-15).
  `observant_api_web.dart`, which reads `/healthz` and `/settings` and saves settings, had no
  test, since it loads only in a browser. `test/observant_api_web_test.dart` runs in the web
  lane's Chrome (`@TestOn('browser')`, so the VM lanes skip it), swaps the page's `fetch` for a
  fake and checks each request's URL, method, `content-type`, JSON body and timeout, and that an
  error status or a failed request reads as nothing. It fails against a `PUT` and against a
  page that ignores the status.

- **Benchmarks in the projects' own tooling, tracked in CI** (2026-10-14, owner). The Flutter side
  is `integration_test/performance_test.dart` under `flutter drive --profile` with
  `test_driver/perf_driver.dart`: `watchPerformance` times the start, three rounds through every
  tab and resizes across both breakpoints. The native lane runs it on x64 under Xvfb, and
  `scripts/linux/frontend-perf-report.py` compares it in the run's summary with the median of
  the default branch's last 20 runs (2026-10-15; first against the run before, which a slow
  creep never crossed): above +25 % it warns, and an average or 90th-percentile build time at
  double the median fails the lane once 3 earlier runs exist. The Rust side is OxidANT's
  Criterion benches under `cargo bench`, judged the same way. `bench/page-perf.mjs` also times
  the signalling socket now, and `scripts/linux/flutter-trace-summary.py` names what a slow
  frame builds (how the 0.94 s start-up block below was found).

- **A test audit, and tests that can fail** (2026-10-15, the owner asked whether the tests catch
  regressions). `docs/source/testing.md` says what each kind of test proves, the rules that
  keep a green run honest, and the gaps still open. Here:
  - `test/widget_test.dart` asserted only that `App` existed after pumping it;
    `test/bootstrap_settings_test.dart` reads the shipped settings files instead (locales
    against the translations, unique blog routes, every post's markdown present).
  - `test/app_layout_test.dart` also checks each route lands on its page, not `ErrorPage`; a
    planted `/noSuchPage` now fails it.
  - The plugin's Linux gtest has six tests of the texture beside `GetPlatformVersion`: pipeline
    errors as Dart sees them, a transparent test pattern shown opaque, `knt_push_frame`'s codes
    and registry. Each was run against a planted bug in `my_texture.cc`.
  - The perf scripts have a 23-assertion suite in the native lane, and the frame timings are
    kept in `out/perf/`, which the docs step's `flutter clean` no longer deletes.
  - In the submodules: OxidANT tests its webcam engine with its real features, property-tests
    ObservANT's network and config inputs, holds every crate to its own coverage floor, and
    caught 142 of 145 planted bugs in ObservANT's network code (mutation testing);
    AccelerANTgine fails its Linux lane on a skipped test or a UBSan report and keeps
    `main()` out of its library; ANThology tests its settings readers instead of `expect(1, 1)`.

- **Performance tools and a baseline** (2026-10-14, the owner's benchmark).
  `scripts/linux/observant/bench/model.sh` times models in the installed service on a board,
  `viewer.sh` measures a board idle and with one viewer plus the page's cold load
  (`page-perf.mjs`), and camera-performance.md § *Measuring performance* keeps the numbers: the
  model is 99 % of a detection, every viewer costs an encoder, and plain HTTP makes browsers
  load the 0.75 MB larger renderer.
- **"Too dark" on the Stream page** (2026-10-14). ObservANT's `/healthz` says `dark` while
  its picture is black, as a camera without IR is at night and the model idles; the status
  line says so instead of looking like a quiet camera.

- **"Recent detections" on the Camera page** (2026-10-14): the last five arrivals with their
  pictures, each with "Not a cat", which ignores the spot it was seen at. A false arrival is
  seldom on screen when it happens, so the live button alone rarely caught one.

- **An overview of the other cat cams, and a calmer Stream page** (2026-10-14). With
  `peers` in `catcam.toml`, the Stream page shows a card per other cat cam: its name,
  picture and cat. It also says since when a cat cam is unreachable, folds out the whole
  visit log, shows each earlier video with its arrival's picture, and closes the video of
  a tab hidden for a minute. `/healthz` names the build (`version`, also on the Camera
  page) and the tabs connected (`viewers`); more than `max_viewers` (8) get `503`.

- **"Not a cat", and a cat must move to arrive** (2026-10-14). Under the Camera page's
  preview, "Not a cat" marks the boxed spot, such as a drying rack, so the cat cam ignores
  it from then on; the marked spots show grey, and "Watch again" forgets them. And a
  detection now starts a visit only where something moved in the last 10 s, so a still
  object the model takes for a cat never counts, while a cat that sits down stays counted.

- **A Camera page for the cat cam's settings** (2026-10-13), in the bottom bar beside
  Stream. ⟲ and ⟳ turn the picture a quarter each way, for a board that gets moved about; a
  slider sets how sure detection must be before a cat counts, against false alarms; a field
  renames the camera. A live preview shows the result, the score of the last detection under
  the slider says where a false one sits, and a table shows what the camera runs.
  The cat cam applies each change at once and keeps it across restarts. It turns the
  picture itself, so detection, the arrival picture and the clips turn with the stream, and
  a quarter turn is bordered into the frame now, where it used to come out stretched.
- **An installable cat cam** (2026-10-05/06). The `cat_webrtc` producer, its GStreamer
  plugins, the chain ONNX Runtime, the model and the web build travel as one bundle:
  a .deb with a systemd service and a ufw profile, an AppImage that runs it or installs
  it as that service, and a flatpak. On Windows it is an MSI and a signed MSIX, each
  starting at logon with a firewall rule for the LAN. `web.yml` packages each one and
  install-tests it.
- **The cat cam on riscv64** (2026-10-13). `package-catcam.sh` builds its .deb and tarball
  natively on a riscv64 board, in that board's own `:latest`; no AppImage or flatpak, as
  flatpak has no riscv64 runtime. It runs on a SpacemiT board with a USB webcam, at about
  24 fps to a browser on the LAN. No CI lane builds it yet.
- **It reports the cat** (2026-10-11/12). `/healthz` says whether a cat is in view,
  when one last was, how many visits it counted, and when the latest 20 began and how
  long they lasted. `/snapshot.jpg` is the latest
  boxed frame and `/arrival.jpg` the frame each arrival was confirmed on. A cat counts
  after two detections in a row. Visits and the arrival frame outlive a restart.
- **It can notify** (2026-10-12): `notify_url` gets every arrival and departure as a
  JSON POST, which a Home Assistant webhook trigger takes as it is.
- **The Stream page shows the cat** (2026-10-12). Under the video: the cat cam's name,
  then "Cat in view", "Cat last seen: 14:32" or "No cat seen yet" in English or German,
  the latest visits with their stays, and the last arrival's picture. On a phone the video keeps its 4:3 and the line wraps.
- The web app boots without its Rust core, as Firefox and Safari need without
  cross-origin isolation; `serve.sh --http` serves the page with no certificate
  (2026-10-05).
- The integration test runs on Windows x64 and arm64, through `flutter drive` against
  the clang-cl app (2026-10-04/05).

### Fixed

- **The blog overview sorts the way its header arrow points** (2026-10-15, ANThology 1f1c56b).
  Its table, ANThology's `AnthologyTable`, sorted a header tap in the direction from before the
  tap, and since the overview sorts on load, a tap on another column only flipped the load
  column again. Two cells with the same text in one row also both took the first one's width.
  ANThology's first table tests found all three.

- **The native app's first frame no longer waits for libcamera** (2026-10-15). The Stream page
  probed the Rust core with `listCameras()`, a synchronous bridge call that starts the GStreamer
  device monitor, so the first frame's build took 963 ms of which `StreamPage` held 938 ms
  (profile build, Pi 5, `debugProfileBuildsEnabled`). The probe is now OxidANT's compile-time
  `webcamInferenceAvailable()`, and `listCameras()` is async, run only from the camera list.
  `integration_test/performance_test.dart` measured the start's worst frame at 1,895 ms before
  and 25.5 ms after; `test/stream_page_rust_test.dart` fails if the page enumerates again.

- **The app keeps its state, the Camera page recovers, and the Stream page names the animal**
  (2026-10-14, the deep review).
  - ANThology's app shell no longer rebuilds the app and its router on every resize or open
    keyboard, which closed panels and could close a phone's keyboard while typing a name.
  - The Camera page keeps a camera's last answer while it restarts, says "Camera unreachable
    since …", asks again every 3 s, and offers "Try again" when the first look fails; before,
    one failed load left it on "not reachable" until the tab was switched.
  - The Stream page says "Dog in view" for the open visit's class instead of the watch list,
    and names each visit's class once more than one is watched.

- **ObservANT is harder to misuse from the LAN** (2026-10-14, the deep review). Reads now
  need a local host name too, so a website using DNS rebinding cannot fetch the camera's
  pictures; 128 connections at most and a 10 s limit for a request head keep one device from
  exhausting the service; a model that keeps failing turns `/healthz` to `ok: false`; and
  with the privacy filter on, the classes are locked to `observant.toml`, since watching
  `person` from the page would have shown people unblurred. The Camera page then shows the
  classes without the editor. Detail: OxidANT's CHANGELOG and camera-streaming.md.

- **The app no longer calls itself "Blog von Jonas Heinle"** (2026-10-14, owner). The app
  bar showed `appNameDe`/`appNameEn` and the browser tab `appTitleDe`/`appTitleEn` from
  `assets/settings/app_settings.json`, which still held the old blog's name and slogan;
  `onGenerateTitle` even overrode `web/index.html`'s `<title>`. All four are
  `OmniAccelerANT` now, and `test/pinned_artefacts_test.dart` fails when they, the
  `<title>` and the manifest's `name` drift apart.

- **Coming back to an open cat cam tab plays again** (2026-10-14). After a sleep or a Wi-Fi
  change the page could keep a signalling socket that looked open and carried nothing, and
  stayed on "Der Videostream wird ausgehandelt" while a new tab played. The page now
  rebuilds that connection when it returns from a long absence, when a session gets no
  answer for 15 s, and when the picture stops moving for 10 s; its status requests give up
  after 8 s.

- **The cat cam review's fixes** (2026-10-13; OxidANT's changelog has the detail).
  - Each of the last five arrivals keeps its own picture (`/arrival.jpg?t=`), so a false
    visit no longer swaps the picture in the cat's phone notification.
  - A second arrival during a clip's recording gets its own clip.
  - A webhook delivery that fails is tried again for up to ten minutes, in order.
  - `/healthz` is `ok: false` with a `problem` when the camera delivers no frames or a
    test pattern stands in for it; the Stream and Camera pages show the problem.
  - Another site's page can no longer open the stream or change a setting (`403`); a
    reverse proxy's name goes into the new `allowed_hosts`.
  - `catcam.toml` is `640 root:omni-catcam`, since a `notify_url` can carry a webhook
    secret, and an upgrade takes the world's read off an older one.
  - The service comes back after any exit (`Restart=always`) and starts after
    `time-sync.target`.
  - The Camera page's slider note reads "Last detection: 34 %": it is every detection's
    score, not only an arrival's.

- **The Impressum no longer shows a commented-out phone number** (2026-10-13). The
  Markdown renderer printed `<!-- Telefon: … -->` as text, there and on two blog pages;
  ANThology strips HTML comments outside code blocks now, and a test fails any page that
  would show one.
- **Android's "Camera (ahc2src)" button opens the camera** (2026-10-13), not the
  bouncing test pattern its unknown source name fell back to. A pattern button that
  fails reports its own error rather than "No video source worked" over sources it
  never tried.
- **The footer shows all seven social icons** (2026-10-12). Icon tree shaking had kept
  GitHub's alone, because ANThology held the others in a map that was not `const`.
- **The loading screen and cookie notice fit a phone** (2026-10-12). The page had no
  viewport tag, so a phone laid both out 980 px wide, like a desktop, until Flutter
  started. The cookie notice now stacks its text above a full-width button there.
- **The About page's skills fit a phone**, a title above each list instead of words
  broken mid-word, and the footer's copyright runs to the current year (2026-10-12).
- **The video box speaks the page's language** (2026-10-12): its status lines were
  English on the German page.
- **The desktop footer shows all its page links** (2026-10-12). Held at 150 px, it cut
  off the fourth row; it now takes its content's height. A new test lays the whole app
  out at phone, tablet and desktop size with the real font, and caught it.
- **The camera stream survives a language or theme change** (2026-10-12). Either left
  the video box at "Connecting to the signalling server", because the remounted view
  waited for connection events that had fired long before. The stream now lives in one
  controller per page load: a remount keeps the playing session, and a view that
  comes back later opens one at once.

### Changed

- **The detection model is DEIM-D-FINE-N (Apache-2.0), fetched by checksum instead of
  tracked** (2026-10-14, owner). It replaces the AGPL-3.0 YOLO26n (ObservANT) and YOLOv10m
  (the Linux bundle), whose files sat in AccelerANTgine's and OxidANT's trees. The new
  repository [ModelANT](https://github.com/Kataglyphis/ModelANT) builds it from DEIM's
  pinned checkpoint and releases it; OxidANT's `resources/models/models.lock` pins its URL
  and SHA-256, and its `fetch-models.sh` / `Get-Models.ps1` put it, its license and notice
  where the native lane, the Linux bundle and the ObservANT `.deb`, AppImage, flatpak, MSI
  and MSIX expect them. The packages ship the license and notice in `share/doc`, and the
  MSI's license page names Apache-2.0 instead of AGPL-3.0. On 12 arrival pictures of the
  three boards it found the cats more often and more surely than YOLO26n, at about 260 ms a
  run instead of 190 ms on a Pi 5. Docs: camera-streaming.md § *The detection model*.
- **The cat cam is ObservANT** (2026-10-14, the owner's name): a general detector for which
  cats are the default (`classes`, the Camera page's "What it detects"). The package is
  `omni-observant` in `/opt/omni-observant`, the service and user `omni-observant`, the
  settings `/etc/omni-accelerant/observant.toml`, the state `/var/lib/omni-observant`, the
  firewall profile `OmniObservANT`, the flatpak `org.kataglyphis.omni-observant`, the Windows
  MSI and MSIX `ObservANT` (the MSI keeps its upgrade code). Scripts moved to
  `scripts/linux/observant/` (`package-observant.sh`, `test-observant-package.sh`,
  `package/`) and `scripts/windows/observant/`; `web.yml`'s jobs are `observant` and
  `observant-windows`. `/healthz`'s `cat` is `detection`; the page reads both.
  - **The upgrade is in place.** The .deb replaces and conflicts with
    `omni-accelerant-catcam`, so `dpkg -i` removes the old package, and its setup takes over
    `catcam.toml`, `/var/lib/omni-accelerant-catcam` (visits, photos, clips, page settings)
    and an allowed `OmniCatCam` firewall rule; the old copies stay. An AppImage install from
    before is stopped and removed. The package test plants such an install and checks it.
  - **The page speaks of what it watches:** "Katze / Hund im Bild", "Zuletzt gesehen",
    "Fehlalarm" instead of "Keine Katze", "Andere Kameras"; the class names in German on the
    German page.

- **The cat cam needs a fraction of the CPU** (2026-10-11/12, measured on a Pi 5).
  - ONNX Runtime runs on two threads that sleep between runs, not four that spin: 131 %
    to 70 % of a core on the live camera.
  - While nothing moves, the model runs every 5 s, and not at all on a black picture: a
    still, empty scene went from 74 % to 12 % of a core, a dark room at night to 2 %.
  - A cat in view that does not move is looked at half as often (2026-10-13): a drying
    rack counted as a cat went from 69 % to 36 % of a core.
  - Frames stay I420 from the camera to the encoder.
  - The web build goes out gzipped, and a revalidation answers 304 without reading a file.
- **92 kB less on every first visit** (2026-10-13): Roboto's Medium Italic face, which
  nothing draws, is no longer declared, so Flutter web no longer fetches it.
- **Every build is 7.6 MB lighter** (2026-10-12, ANThology 3e30917): the 404 page's
  animation is a 0.85 MB WebP instead of a 4.9 MB GIF, and the 3.6 MB GIF the landing
  page no longer shows is gone. The web, Linux, Windows and Android builds all bundle
  ANThology's images.
- **The cat cam's web build ships zopfli-compressed** (2026-10-12): a phone's first visit
  is 4.46 MB, 160 kB less, and the board compresses nothing at run time. The packages leave
  out two Flutter renderers this build never loads, and the debug maps.
- **The service runs sandboxed** (2026-10-12): `systemd-analyze security` rates the unit
  1.8, down from 8.7, and the package test holds it at 2.5 or less.
- **The web build's first load is 2.8 MB lighter** (2026-10-12). Flutter web fetches
  every font its manifest declares before the first frame, and two of the three
  families were never rendered: this repo's Noto Sans (4 faces) and ANThology's
  Montserrat (18). The cat cam page's cold load went from 7.36 MB in 71 requests to
  4.55 MB in 49, and on a 10 Mbit/s link its first video frame from 7.7 s to 5.6 s.
  Pages render pixel for pixel as before. The checkout is 48 MiB lighter too.
- **The checkout is 6.6 MiB, down from 99 MiB** (2026-10-12). Every tracked file nothing
  referenced went: `dummy_assets/` (79.7 MiB), an unlisted video (12.3 MiB),
  `assets/images/barbell.png`, gstwebrtc-api's demo page and the UMD build only it
  loaded (both published with every web build), and ANThology's `Untitled.md`.
- **The app icons are 8-bit PNGs** (2026-10-12). They were stored at 16 bits per
  channel, which no browser shows: Chrome decodes old and new to the same pixels. The
  192 px icon Chrome fetches with every cold load is 26 kB instead of 123 kB, and the
  ten web and Android icons together 0.3 MB instead of 1.7 MB.

## 2.0.0+2 — 2026-10-01

A major release over `1.1.0+1` (2026-03-09): installs of 1.x do not upgrade in
place, so the major number moves. No tag is cut with this entry.

### Breaking

- **The app is OmniAccelerANT** (2026-09-05). The package and executable are
  `omni_accelerant` (was `kataglyphis_inference_engine`), the Linux packages
  `omni-accelerant`, the Linux application id `org.kataglyphis.omniaccelerant`,
  the Android application id `org.kataglyphis.omniaccelerant`, and the MSIX
  identity `Kataglyphis.OmniAccelerANT` (was
  `Kataglyphis.KataglyphisInferenceEngine`). A 1.x install stays beside a 2.x
  one until it is removed. The web build keeps its IndexedDB name, so a
  browser's data survives.

### Added

- Rust-owned webcam inference on the Stream page — Windows first, Linux since
  2026-09-16 — with frames pushed through the plugin's `knt_push_frame` C ABI.
- A Windows arm64 app, cross-built natives plus a native Flutter build on
  `windows-11-arm`.
- The live cat-detection WebRTC stream on the web build, served by
  `scripts/linux/cat-stream/serve.sh`, with producers on a Pi 5, a Pi Zero 2 W
  and a RISC-V board.
- Relocatable Linux packages (tar, deb, AppImage, flatpak) that carry their
  GStreamer and ONNX Runtime closure and the detector model; the flatpak has
  camera access (`--device=all`).
- Only the image's chain-built ONNX Runtime ships, proved by ANTfrastructure's
  G6 census on every lane.
- Every test runs on every lane that can host it:
  AGENTS.md § *What each lane tests*.
