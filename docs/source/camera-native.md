# Rust-owned webcam inference (local, no WebRTC)

On Windows and Linux the **Live** page runs a fully local webcam → ONNX → texture pipeline
owned end-to-end by Rust: no signalling server, no browser. Video frames never cross the Dart
bridge; only detection metadata does.

> **Linux has the same design as of 2026-09-16; a frame has crossed it since 2026-10-05.**
> It is an *addition*: the WebRTC stream below stays.
>
> **The Rust core is in every build, with no feature switch** (owner, 2026-10-20; here since
> 2026-10-21). OxidANT gates by target alone, so the page sends Windows and Linux to
> `RustWebcamView` by target, and the Linux C++ GStreamer MethodChannel fallback is gone:
> there the plugin only creates the texture Rust pushes into. Android, where the Rust
> webcam cannot run, keeps the plugin's MethodChannel pipeline; macOS is no target. On Android the plugin runs every
> pipeline command on a thread of its own, since a state change waits up to 20 s for the camera,
> and Stop releases the pipeline, so the page sets it again on Play. `listCameras()` runs only when
> someone asks for the camera list: it starts libcamera's device monitor, which held the
> app's first frame 0.94 s on a Pi 5 while the page called it on start (2026-10-15).
>
> **Android detects on the plugin's frames (TP-W5.3).** Every Android pipeline tees its RGBA frames. One branch goes
> to the GL sink, the other goes unscaled into `appsink name=frames`, because the APK's GStreamer has no
> `videoscale`. `setPipeline` refuses a pipeline with a missing element. Before, such a pipeline played with that
> branch unlinked. Twice a second the Live page
> pulls the newest frame with the plugin's `latestFrame` and runs OxidANT's `detect_frame` on it, off the UI thread.
> The boxes are drawn over the rotated picture. Beneath it stand the frame rate, the time per frame and the engine, then
> the desktop's class picker and threshold (`DetectionStats`, `DetectionControls`). Both start as on the desktop, with
> class person at the core's threshold, and a change holds from the next frame on. Two frames a second is the ceiling, and
> the core drops every score under 0.25 (`DETECT_SCORE_FLOOR`). The first frame waits for the model, so it counts in
> neither figure. The device list is the desktop's too, and another choice
> holds from the next frame on. The APK carries the image's Android ORT, which has XNNPACK, and the detector with its LICENSE and NOTICE as assets. `detectorModel` copies them to the
> files directory, and `useAppModel` names the copy (`lib/src/inference/apk_detector.dart`), before the Photo page's first
> detection as well. The emulator check needs a `frame detection: <backend> on <EP>`
> line. When the APK carries `libonnxruntime.so`, that line must say ORT on xnnpack or cpu. On the lane's emulator
> it is XNNPACK.
>
> The packaged artifacts carry their GStreamer/ONNX Runtime/model closure (*Relocatable
> Linux bundles*), and `check-knt-abi.sh` runs in the lane.
>
> **A test-pattern frame reaches the texture on every native lane run.**
> `integration_test/webcam_frame_test.dart` starts `RustWebcamView` on `videotestsrc` under
> Xvfb and polls the plugin's `hasPushedFrame`, the flag `knt_push_frame` sets. A camera
> changes only the source, so the push path needs none. A green lane is still not a working
> *camera*: real V4L2 capture on Linux remains a manual check.
>
> **Classes, backend and provider.** `RustWebcamView` sends its class ids in
> `WebcamStreamConfig.classes` (default `[0]`, person; the picker offers OxidANT's
> `detectorLabels()`), labels each box with its class name, and shows the event's `backend`
> and `executionProvider` in a chip, for example `ort on directml`. Its *Device* picker sends
> `WebcamStreamConfig.device`: `auto` (the default) or a device OxidANT's `inferenceDevices()`
> probes as loading. The probe runs only on the picker's search button, never on the page's
> start: with a GPU stack it takes seconds. A device that does not load is not offered; its
> reason is the info icon's tooltip. A named device ignores `KATAGLYPHIS_ORT_DEVICE` and fails
> the start with `ProviderUnavailable` instead of running on the CPU; `auto` takes the
> variable when set, else the fastest device. OxidANT times each one once. It keeps the answer
> until the cards, the model or the version changes.
> `KATAGLYPHIS_ORT_DEVICE=xnnpack` selects OxidANT's CPU accelerator. `dnnl` (oneDNN) runs in the
> image, but no Linux package carries it. Both are slower than the plain CPU: on a Ryzen 9 5950X one picture takes
> 30 ms on the CPU, 76 ms on XNNPACK and 788 ms on oneDNN (2026-12-25). An ObservANT camera's line shows its
> `/healthz` `backend` and `execution_provider` in the same chip.
>
> **`omni_accelerant --detect-check IMAGE`** decodes the image with the engine's codecs, runs
> OxidANT's `detect_rgba` with classes `[15]`, and exits 0 only for at least two cats at score
> 0.4 or more. The release lane runs it on the packaged bundle with
> `third_party/OxidANT/crates/inference/tests/fixtures/two_cats.jpg` and with a flat-colour
> 64x64 PNG from the hub's `t_write_png`, which must exit 1 (`run_detect_check` in `scripts/linux/lib/container-steps.sh`).
> It checks CPU inference through the package; it does not check a GPU provider.

**Data flow:**

```
crates/media (gstreamer-rs)     src/webcam_engine.rs            src/api/webcam.rs (frb)
                                                              ┌ webcam_inference_available()
  mfvideosrc → ksvideosrc     ┌ pushes RGBA into the Flutter   │ list_cameras() (async)
  → videoconvert → videoscale │ texture via the native plugin's│ start_webcam_inference()
  → RGBA appsink  ───────────►│ knt_push_frame C ABI           │   → Stream<DetectionEvent>
  (latest-frame slot)         └ runs PersonDetector (ONNX/ort) ─┘ stop_webcam_inference()
```

- **Rust source selection:** `mfvideosrc` (Media Foundation) first, then `ksvideosrc`,
  then `autovideosrc`; `videotestsrc` for containers/CI (no camera). `mfvideosrc` needs the
  `mediafoundation` GStreamer plugin **and** a Windows *client* host (Server Core has no
  Media Foundation platform); without it the
  pipeline falls back to `ksvideosrc`.
- **Inference:** `ort` (ONNX Runtime) is loaded via `load-dynamic`
  (`ORT_DYLIB_PATH` → next-to-exe → `C:\runtime\lib\onnxruntime-source\bin`),
  refusing any file that is not the image's chain build (AGENTS.md § 4, the ONNX Runtime
  bullet); the stream's device as above (`Build-Windows.ps1 -OrtProvider` defaults to `auto`, the
  CPU package that names no device; `cpu` builds the core for the CPU alone), and
  tract when ORT cannot load the model. No crate features: the `rust_builder` CMake → Cargokit passes no
  `--features`, and the target decides what is compiled in.
- **Display:** the native plugin (`packages/kataglyphis_native_inference`) exports a
  C ABI (`knt_create_texture` implied via the `create` method, `knt_push_frame`,
  `knt_api_version`) that Rust resolves with `libloading`. The Flutter UI is a
  `Texture(textureId)` with a `CustomPaint` box overlay fed by the
  `DetectionEvent` stream (`lib/Pages/StreamPage/rust_webcam_view.dart`). The view shows a
  stream error as it comes, says when a session closed before its first frame (the core
  refused the start: no model, camera busy; its reason is in the log until the OxidANT pin
  carries the change that sends it through the stream), and reports "no frames" after 5 s
  without an event.

**Run it:** launch the app (`Start-Windows.ps1`), open the **Camera** tab and press **Start**. *Webcam* lists
the cameras first, and those that only a driver made up, such as AMD's *Privacy View*, come last.
The app carries the ten GStreamer plugins that `WindowsCapturePlugins.Common.psm1` lists, among them the
capture sources `gstmediafoundation.dll` and `gstwinks.dll`. Both Windows builds stop when one is missing.
`mfvideosrc` comes from the image's own GStreamer, which ANTfrastructure's
`third_party/ANTfrastructure/windows/scripts/build/Build-GstreamerFromSource.ps1` builds with
`-Dgst-plugins-bad:mediafoundation=enabled`.

## The NPU of a Snapdragon

The Windows arm64 packages of the app and of ObservANT carry Qualcomm's plugin for ONNX Runtime. The device is called `qnn`. It
needs a Snapdragon X or X2 and its NPU driver, which Windows Update installs.

- `auto` times the NPU against DirectML and the CPU, and takes the fastest.
- The first start compiles the detector for the NPU, about 9 s. The result stays in the user's cache folder, so later starts take
  a quarter of a second.
- The model is the same float32 file that every other device runs.
- `Copy-ChainQnnBeside` stages the files from the image. What they are, and the speed of each device:
  [the hub's page](../../third_party/ANTfrastructure/docs/qnn-windows.md).
- The files are Qualcomm's, not open source. Their licence ships in the folder `licenses/qairt/`.

## Linux GPU build selection

The default build uses the CPU ONNX Runtime. A GPU build sets `KATAGLYPHIS_ORT_PROVIDER` and
names the ONNX Runtime it loads into with `ORT_LIB_LOCATION` while configuring the app:

| `KATAGLYPHIS_ORT_PROVIDER` | Image | `ORT_LIB_LOCATION` | What the build stages beside ONNX Runtime |
| --- | --- | --- | --- |
| `cuda` | `:latest-nvidia` | `/usr/local/lib/onnxruntime-gpu/lib` | `libonnxruntime_providers_shared.so`, `libonnxruntime_providers_cuda.so` |
| `migraphx` (x64 only) | `:latest-rocm` | `/usr/local/lib/onnxruntime-cpu/lib` | AMD's plugin module `libmigraphx-ep.so`, from `$ORT_AMDGPU_EP_ROOT/lib` |

CUDA is an ONNX Runtime plugin as well: OxidANT registers `libonnxruntime_providers_cuda.so` by path, from beside the
runtime it loaded. The file keeps its old name but has no `GetProvider` entry any more.
The rocm image builds no GPU ONNX Runtime and no in-tree MIGraphX provider: AMD's plugin module
loads into the CPU build, and OxidANT registers it under the name `MIGraphX`
([hub contract](../../third_party/ANTfrastructure/docs/consumer-image-contract.md#amds-plugin-migraphx-ep)).
The AMD launcher preloads the bundle's `libgcc_s.so.1` (`bundle-loader.sh --gcc-unwinder`): the Flutter
engine exports its own `_Unwind_*`, which ends the exception ROCm throws and catches while MIGraphX
loads in `std::terminate`
([hub failure mode](../../third_party/ANTfrastructure/docs/linux-cross-failures.md#a-flutter-app-on-rocm-aborts-with-filesystem_error)).
`rust_builder/linux/ort-device.cmake` asks the pinned hub where the module is.
`rust_builder` hands the provider to Cargo as `KATAGLYPHIS_PACKAGE_ORT_DEVICE`, on Windows too. OxidANT then
takes that device by default, and an explicit `KATAGLYPHIS_ORT_DEVICE` still overrides it. A named GPU device never
falls back to tract. A GPU package accepts `cpu`, `auto` or its own device (`cuda`, `migraphx` or `directml`). With any
other value the app shows OxidANT's error in place of its pages.
The device name on the Live page stays `migraphx`.

**What an AMD package carries.** The chain CPU core (both sonames), the image's plugin module,
unpatched, and the image's plugin texts in `licenses/onnxruntime-ep-amdgpu/`: `licenses/` (the plugin's
`LICENSE` and `LICENSES`, the texts of the libraries its build takes in) and `provenance.txt`.
OxidANT looks for the module in `$ORT_AMDGPU_EP_ROOT/lib` when that variable is not empty and
the file exists, then beside the ONNX Runtime it loaded, which is `bundle/lib`. The module has
no run path and must stay the image's bytes, so:

- `bundle-runtime-closure.sh` gives it no `$ORIGIN`, compares it with the image's module after
  every other step (`ort_assert_plugin_module`) and stages the texts with the hub's
  `stage_plugin_ep_notices`;
- `check-bundle-closure.sh` hands the hub's census `--library-path lib/glibc:lib`, the path the
  GPU launcher gives the loader on both of its start paths (`verify_gpu_host_launchers` reads
  both lines first);
- `libmigraphx_c.so.3` and `libamdhip64.so.7` stay the host's: a ROCm library in the bundle
  fails the package, and so does an in-tree `libonnxruntime_providers_*` file.

The package scripts use `-nvidia` or `-amd` names and reject Flatpak for these host-runtime
variants.

**What the host brings.** A GPU package never carries the vendor runtime. NVIDIA needs the driver,
CUDA and cuDNN; AMD needs ROCm and MIGraphX. The versions are in the hub's
[§ *A GPU package's host runtime*](../../third_party/ANTfrastructure/docs/linux-accelerator-images.md#a-gpu-packages-host-runtime).
Without them, the package's own device fails. The error names the first library the loader cannot open.
The CPU device still runs.

The on-request workflow `Linux GPU candidates (unverified)` covers NVIDIA x64 and AMD x64. Linux
arm64 NVIDIA has no candidate, because no device is there to prove it. Before the workflow pulls an image, `preflight-gpu-candidate.py` wants an OxidANT pin that registers the plugin. In the
image, the hub's `check-gpu-image-runtime.sh` compares the core with one chain wheel. The NVIDIA core
has the wheel's exact bytes. The rocm image strips its CPU core, so there the check strips the wheel's
library first. For AMD it also wants the plugin module and its texts.

The lane builds tar, DEB and AppImage. `verify-gpu-candidate.sh` then proves each finished package
with the hub's `verify-gpu-packages.sh`: no host GPU library, the wheel's core and notices, and the
locked model. An AMD package also has the image's module and texts, and no in-tree provider.
Artifacts are named `unverified-omni-…`; nothing is published.

The clean-host job starts `--onnx-check` of each package through the hub's `check-packaged-ort.sh`
([hub: which ONNX Runtime loads](../../third_party/ANTfrastructure/docs/linux-gpu-package-checks.md#check-which-onnx-runtime-loads)).
The CPU run must load the package's own ONNX Runtime. A run that names the GPU must fail at the package's own
module, and name a library that the package does not ship. So must a run that names no device, because the package has
its GPU built in. Then `auto` must run. Windows asks the same of its CUDA packages. Every GPU package there must also
refuse `dnnl` and name its own provider (`Test-OnnxSelfCheck.ps1`).
A hosted runner has no card, CUDA or ROCm. So this proves the refusal and the CPU path, not the GPU. Every package check
unsets `ORT_AMDGPU_EP_ROOT`: a set root would hand the image's or a host's module to the
package under test. `--onnx-check` loads the packaged model and runs a blank frame through the
detector bridge; an explicit `KATAGLYPHIS_ONNX_MODEL` still overrides the packaged model.

**Proven on the card.** On 2026-12-26 the tar, the DEB and the AppImage of one candidate run passed on an RX 9070 XT
under WSL. Every detector operator, the webcam path and a text decode ran on MIGraphX. Native Linux with this plugin
has not run on a card.
The card check is `profile-gpu-packages.sh <dir> amd x64 migraphx`: CPU and GPU detector parity,
and the hub's `verify_ort_profile.py --device migraphx`, which wants the plugin's operators in
the profile under the provider name `MIGraphX`.

A GPU lane in the matching registry image selects formats that use the host runtime:

```bash
export KATAGLYPHIS_ORT_PROVIDER=cuda ORT_LIB_LOCATION=/usr/local/lib/onnxruntime-gpu/lib
# or, in :latest-rocm on x64:
export KATAGLYPHIS_ORT_PROVIDER=migraphx ORT_LIB_LOCATION=/usr/local/lib/onnxruntime-cpu/lib
bash scripts/linux/ci/lane-native-linux.sh --package-formats tar,appimage,deb
```

The lane runs its application smoke and integration checks with the CPU ORT device for
GPU builds, so they can run on hosted runners without a GPU. Those checks do not verify
GPU inference; that requires a separate profile on a machine with the matching GPU and
host runtime.

## Checking the knt ABI

`scripts/linux/check-knt-abi.sh` verifies the C ABI the Rust webcam engine depends on:
`knt_api_version` and `knt_push_frame` are exported from the built plugin, callable from
outside the library, and return their documented error codes (`-1` bad arguments, `-2`
unknown texture id). Bad arguments are a null buffer, a zero side, or a size whose RGBA byte
count does not fit `size_t`, such as 2^31 x 2^31; both plugins' gtests hold them to that
through `packages/kataglyphis_native_inference/shared/texture_abi_cases.inc`. The script's Windows twin, `scripts/windows/Test-KntAbi.ps1`, loads the plugin
DLL into `pwsh` on the device: `windows-x64.yml` runs it on the host after the container
build, `windows-arm64.yml` on `windows-11-arm`.

Rust resolves that ABI **by name at runtime** with `libloading`, so a rename, a dropped
export or a visibility change is no compile error on either side: the app builds, ships, and
silently never shows a frame. The script `dlopen`s the plugin exactly as Rust does, so a
failure here is one Rust would hit too.

It cannot check that a real frame reaches the screen: frames end in a GTK texture. The native
lane has a display since 2026-10-01 (it starts the bundle and drives the integration test
under the image's `xvfb-run`) and pushes a test-pattern frame through it since 2026-10-05
(above). A real camera's frame on screen is a manual check; on the Windows dev box through
the `usbipd attach --wsl` route in AGENTS.md § 4.

Run it after a native build. The artefact is an ELF `.so`, so on a Windows host it runs in a
container with the lane's build volume mounted:

```powershell
nerdctl run --rm --platform linux/amd64 `
  -v "C:\GitHub\OmniAccelerANT:/workspace" -w /workspace `
  --mount "type=volume,source=kataglyphis-lane-native-x64-workspace-build,target=/workspace/build" `
  ghcr.io/kataglyphis/kataglyphis_beschleuniger:latest `
  bash scripts/linux/check-knt-abi.sh
```

Expected output:

```
ok   knt_api_version   = 1
ok   knt_push_frame    bad args -> -1
ok   knt_push_frame    unknown texture -> -2
knt ABI OK
```

## Relocatable Linux bundles

The native lane packages four formats from one bundle tree. Until 2026-09-17 that tree
assumed the host had the image's GStreamer: the plugin DT_NEEDed seven `libgst*` sonames,
`bundle/lib` carried none of them, and the `.deb` declared only `libc6, libstdc++6,
libgtk-3-0`. No lane caught it, because the image's ld.so cache has everything.

What travels in the bundle now (`scripts/linux/bundle-runtime-closure.sh`, run by the lane for
release builds, before packaging). Since 2026-10-19 the walk is the hub's
[`elf-closure.sh`](../../third_party/ANTfrastructure/docs/linux-build-basics.md#the-elf-closure-walker)
with its Flutter-bundle options; the ObservANT packagers call it with `--ldd`:

- **the GStreamer closure**, resolved from DT_NEEDED against pkg-config's `libdir` (never
  `ldd`: the image also carries a distro GStreamer, and `ldd` may pick that one), plus the
  pipeline plugins listed in `scripts/linux/lib/bundle-runtime.sh`;
- **ONNX Runtime**, the image's chain build and nothing else (owner rule 2026-09-23).
  `libonnxruntime*` resolves only from `ORT_LIB_LOCATION`, else
  `/usr/local/lib/onnxruntime-cpu/lib`, and only once that directory's `libonnxruntime.so`
  proves to be the chain build: ORT embeds its source path through `__FILE__`, the chain's is
  `/opt/onnxruntime/onnxruntime/core/`, and the variable alone proves nothing
  ([hub proof](../../third_party/ANTfrastructure/docs/chain-onnxruntime-in-cmake.md)). Never from the
  ld.so cache, where `/opt/opencv5/lib` carries a second copy that sorts first.
  The Rust core dlopens `libonnxruntime.so`, so it is already there when the packer starts
  (`rust_builder/linux/CMakeLists.txt` stages that soname from the chain directory on every
  `flutter build linux`; `.so.1` went on 2026-11-21, as no bundled ELF needs it since the plugin
  left AccelerANTgine): the packer copies nothing for it and prints `Kept (already in
  bundle/lib, not copied)` with each file's sha256, so its `N file(s) copied` list never shows
  ORT;
- **ONNX Runtime GenAI**, the chain's `libonnxruntime-genai.so` with llguidance linked in, staged
  by the same CMake from `ONNX_GENAI_ROOT` (else `/usr/local/lib/onnxruntime-genai`) after the
  same proof for GenAI's checkout, `/opt/onnxruntime-genai/`. OxidANT loads the
  chain ORT by path first, so GenAI's own run path to the image's ORT is never used. The
  CUDA build also takes `libonnxruntime-genai-cuda.so`, which GenAI loads from beside itself. The
  `:latest-nvidia` GenAI has no `$ORIGIN` and keeps its bytes, so `check-bundle-closure.sh` gives
  the census of every GPU bundle the launcher's `--library-path lib/glibc:lib`, as for AMD;
- **the 15 MB detector model** as `deim_dfine_n_coco.onnx` in the bundle's `data/resources/models/`, with its
  license and notice, fetched and checked from OxidANT's `models.lock`
  ([The detection model](camera-streaming.md#the-detection-model)): the standard model, bundled by default
  (owner decision 2026-10-01). `KATAGLYPHIS_BUNDLE_MODEL=0` drops it for an artifact that then
  needs `KATAGLYPHIS_ONNX_MODEL` at run time;
- **an `$ORIGIN` rpath on every bundled ELF**, since RUNPATH is not transitive
  ([`linux-build-basics.md` § *What a package carries*](../../third_party/ANTfrastructure/docs/linux-build-basics.md#what-a-package-carries); this
  bundle is the measurement). The runner carries `$ORIGIN/lib:$ORIGIN/../lib` because the
  flatpak manifest installs the binary into `/app/bin` with the libraries in `/app/lib`;
- **GCC 16.2's `libstdc++` and `libgcc_s`** (2026-10-16), from the compiler's own runtime
  directory: the image has the distro's older copy too, and the code needs `GLIBCXX_3.4.36`,
  which no distro ships yet;
- **the image's loader and glibc** (2026-10-17): its ORT and orc need glibc 2.43. The hub's
  `bundle-loader.sh --beside` leaves the runner as `omni_accelerant.bin` with `ld-linux-*.so.1`
  beside it (so Flutter still finds `data/`), puts glibc in `bundle/lib/glibc` and makes
  `omni_accelerant` the launcher. The closure gate leaves glibc to `--library-path` and checks
  the `.bin` behind the launcher.

**The launcher takes the bundled glibc only when the host's is older**
([`linux-build-basics.md` § *glibc travels, and a newer host glibc wins*](../../third_party/ANTfrastructure/docs/linux-build-basics.md#glibc-travels-and-a-newer-host-glibc-wins);
this app's flatpak is the case that forced it). The native lane starts the bundle 20 s on both
paths (`KATAGLYPHIS_BUNDLED_GLIBC=1` forces the second) and the app flatpak 20 s on its runtime.
**On a real desktop under the bundled loader** (2026-10-17, the 2.2.0 dry run's arm64 tarball
unpacked on a Raspberry Pi 5: Debian 13, glibc 2.41, labwc on Wayland) the app drew its window and
pages with Impeller on OpenGL ES; the process mapped the bundled `libc.so.6` beside the host's
`libEGL_mesa` and `libgallium-26.2.2`, so the host's Mesa runs under the newer bundled glibc.

The closure gate runs inside the image, where every library is present anyway; the outside view
is the `clean-host` job after each Linux lane, the hub's `clean-host-package-check` on a bare
`ubuntu-26.04` (`-arm`) runner ([§ *The proof*](../../third_party/ANTfrastructure/docs/linux-build-basics.md#the-proof)).

At runtime OxidANT finds the plugins, ONNX Runtime and the model beside the program. A user's
`GST_PLUGIN_PATH`, `ORT_DYLIB_PATH` or `KATAGLYPHIS_ONNX_MODEL` always wins. For ONNX Runtime that override
must still be a chain build: OxidANT's loader (`ort_runtime.rs`) refuses any file without the
chain's source path.

Only the bundled GStreamer plugins load (owner, 2026-10-17), by the hub's four settings
([§ *GStreamer loads from the package alone*](../../third_party/ANTfrastructure/docs/linux-build-basics.md#gstreamer-loads-from-the-package-alone)):
OxidANT sets each of them as it starts GStreamer, unless it is set already. The lane's launch
smokes fail on GStreamer's `External plugin loader failed` warning.
This plugin's bundle has no scanner and no webrtcsink, and `check-bundle-gst-elements.sh` refuses
`libgstrswebrtc.so` there: an in-process scan of a fresh registry can leave webrtcsink without codecs.
The ObservANT and producer bundles carry webrtcsink, so they must ship the scanner.
`scripts/linux/check-bundle-gst-elements.sh` hands the hub's `gstreamer-bundle.sh check` every
element the pipelines name (`GST_PIPELINE_ELEMENTS` in `scripts/linux/lib/bundle-runtime.sh`).
`test/pinned_artefacts_test.dart` keeps that list in step with the Dart pipelines' Linux
sources; OxidANT's `capture.rs` adds `videoscale`. A new element goes into that list and its
plugin into `GST_BUNDLED_PLUGIN_NAMES`, or the lane fails.

The GStreamer-element and knt-ABI check CLIs share `scripts/linux/lib/bundle-options.sh`,
which uses the [shared flag loop](project-operations.md#entry-script-flags); `cli-common.sh` owns their architecture and
build-mode verdicts. The native lane tests help, invalid values and a mutated option target
with `scripts/linux/tests/test-bundle-options.sh` before it builds.

`scripts/linux/check-bundle-closure.sh` grades the result headlessly (one second, no display,
no container-in-container):
- every DT_NEEDED of the runner and of every bundle lib is bundled or in the documented system
  allowlist, and every bundled dependency is reachable through an `$ORIGIN`-relative RUNPATH;
- the pipeline plugins exist;
- ANTfrastructure's G6 census (`linux/scripts/06-packaging/check-ort-provenance.sh <bundle>`)
  finds every ONNX Runtime binary in the bundle byte-identical to the image's chain ORT, and
  every importer's ld.so lookup (RUNPATH, `$ORIGIN` expanded) landing on it. A dlopen-only
  user such as `liboxidant.so` gets an `$ORIGIN` RUNPATH from the packer for exactly that.

`liboxidant.so` also holds the chain directory `/opt/onnxruntime/onnxruntime/core/` as a
string, because OxidANT's loader checks the ORT it loads for it. That makes it an importer,
never an ORT build, but only to a census that takes a whole NUL-terminated `__FILE__` source
path as the ORT fingerprint. A hub whose census still counts the bare directory reads the text
rustc packs before it as a relative build root and fails the correct bundle with `UNPROVEN
/lib/liboxidant.so` (run 35928030957, both arches). This repo's hub pin has read whole paths
only since 502b9089; `test-check-bundle-closure.sh` carries the bytes around that
string in the real `liboxidant.so`. The census runs whenever a bundled file is ORT-named or
names the ORT ABI (`OrtGetApiBase` and G6's other markers), not only when a `libonnxruntime*`
file is present: an ORT user with nothing beside it, or an ORT under another name, is exactly
what G6's verdicts exist to refuse. Which copy a process loads at run time it does not decide;
OxidANT takes the bundled one first.

A missing GStreamer lib or a foreign ONNX Runtime fails the lane here instead of on the first
target machine. Both gates run in `lane-native-linux.sh` after `flutter build linux`;
`scripts/linux/tests/test-check-bundle-closure.sh`, which mutation-tests when the census runs
and that its verdict decides, runs in the same lane's code-quality batch before the build.
Its synthetic ELF records and the GStreamer element test's gst-inspect output now come from
ANTfrastructure's shared fixtures; the local tests still set DT_STRSZ and Name-field variants
that exercise their bundle-specific failure paths. Keep those variants, and keep the fixture import fatal.

The system allowlist is the GTK desktop stack the `.deb`'s `Depends` stand for; GStreamer, ONNX
Runtime and the camera stack are deliberately not in it, they are the bundle's job. So the
`.deb` declares only the desktop libraries, which assumes the target has a desktop stack. Not
covered by any of this: a frame from a real camera (the lane pushes a test pattern, *Rust-owned
webcam inference* above).

### The amd64 CPU floor

Every amd64 package needs an `x86-64-v3` CPU: AVX, AVX2, FMA, BMI1/2, LZCNT, MOVBE and F16C.
That holds for the tarball, `.deb`, AppImage and flatpak of the app and of the ObservANT. Intel
before Haswell (2013), AMD before Excavator (2015), and the Celeron, Pentium and Atom parts
without AVX2 cannot run them. arm64 and riscv64 keep their own levels.

The libraries the bundle takes from the image need that level already
([`amd64-x86-64-v3-baseline.md`](../../third_party/ANTfrastructure/docs/amd64-x86-64-v3-baseline.md)),
so the app's own clang and Rust code is built for it too (owner decision):
- `scripts/linux/lib/cpu-floor.sh` exports `-march=x86-64-v3` in `CFLAGS` and `CXXFLAGS`, and
  `-C target-cpu=x86-64-v3` in `CARGO_TARGET_X86_64_UNKNOWN_LINUX_GNU_RUSTFLAGS`. The native
  lane calls it before `flutter build linux`, and `package-observant.sh` before its `cargo build`.
- The Rust variable is target-scoped, so the wasm32 build keeps its flags. Cargo lets `RUSTFLAGS`
  or `CARGO_ENCODED_RUSTFLAGS` replace it, so the export refuses to run beside either.
- The lane's `cpu floor` gate fails unless `CMakeCache.txt` records the flag in both
  `CMAKE_C_FLAGS` and `CMAKE_CXX_FLAGS`. Nothing reads the Rust code generation back from
  `liboxidant.so`: that half rests on Cargokit, which passes `--target` and the environment
  through unchanged. `scripts/linux/tests/test-cpu-floor.sh` covers the export and the gate.
