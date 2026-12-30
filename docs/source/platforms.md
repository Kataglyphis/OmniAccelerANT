# Platform Guides

Build and run by target platform. Windows has [its own page](windows-builds.md).

## Container Setup (Linux/WSL)

Run any command in the family's Linux image:

```bash
bash third_party/ANTfrastructure/linux/scripts/run-in-ci-image.sh . -- flutter --version
```

The Stream demo needs a terminal, open ports and a camera, so it calls the engine itself:

```bash
IMAGE="$(bash third_party/ANTfrastructure/linux/scripts/ci-image-ref.sh)"
docker run -it --rm -v "$(pwd)":/workspace -w /workspace \
  -p 9090:9090 -p 8443:8443 -p 8444:8444 -p 5173:5173 --device=/dev/video0 "${IMAGE}"
```

Under WSL2, attach the USB camera before you start the container.

## Android

The APK is for arm64-v8a only. `scripts/linux/check-apk-abi.sh` fails the lane on any other slice. The emulator in the
image runs it through ARM translation.

When builds act strangely, stop old Gradle daemons first: `cd android && ./gradlew --stop`.

### Android and cross-toolchain constraints

Each of these holds the Android build together. Change one only with a green Android lane.

| Rule | What happens otherwise |
| --- | --- |
| Keep `org.jetbrains.kotlin.android` declared with `apply false` in `settings.gradle.kts` | Flutter stops: the Kotlin that the Android plugin brings is older than its minimum |
| Never lower Kotlin for CodeQL's Java scan | The app no longer builds. The scan leaves Java out instead |
| `android.newDsl=false` stays | Flutter's Gradle plugin needs the old types |
| Keep the patches in `rust_builder/cargokit/gradle/plugin.gradle` | Android API 37 breaks upstream's version, and Gradle deprecates its `project.buildDir` |
| `minSdk` is 34, Android 14, the level the image builds ONNX Runtime and GenAI for (`ANDROID_API_LEVEL`) | The app installs on Android 12 and older, which cannot load ONNX Runtime: they have no `backtrace()` |
| The app clears Flutter's ABI list for `kataglyphisAbi` | The APK ships extra slices without the native plugin |

### Android SDK components pinned to the image

The image's SDK is read-only, so Gradle cannot install a missing component and stops with
`The SDK directory is not writable`. `android/build.gradle.kts` therefore applies the hub's
[`image-sdk.gradle`](../../third_party/ANTfrastructure/docs/addon-images.md#an-app-builds-on-the-images-sdk-parts).
It puts our modules and the plugins' on the compile SDK, build tools, NDK and CMake the image ships, and gives
`kataglyphisAbi` and `kataglyphisCmake` their values. The line must stand above the `evaluationDependsOn(":app")` block.

### The Android GStreamer SDK comes from the image

`GSTREAMER_ROOT_ANDROID must be set` means that the image lost its variable. Fix the image; never set it here.

### The APK's signing key

Android installs an update only when the same key signed it. `android/app/release-certificate.sha256` pins the
release key's certificate. The owner keeps the keystore, and nobody can make it again. Without it, every phone must
uninstall the app before an update.

| Who builds | What signs |
| --- | --- |
| CI in this repository | The release key, from the secrets `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` and `ANDROID_KEY_PASSWORD` |
| A fork, or a build on a developer's machine | A debug key, so the build works and no phone takes it as an update |
| A release (`require-release-key` in `android.yml`) | The pinned key, or the lane fails |

`android-signing-files.sh` writes the secrets into files for the container. No command line and no log holds one.
`check-apk-identity.sh` then checks the finished APK. Its signer must be the pinned one. Its name must match
`pubspec.yaml`, and its permissions `android/app/apk-permissions.txt`.

## Raspberry Pi

The camera service: [ObservANT](observant.md). The producer by hand:
[the native cat detection stream](camera-webrtc.md#cat-detection-stream-rust-native). Below the app, with plain GStreamer:
[the hub's pipelines](../../third_party/ANTfrastructure/docs/runtime-services.md#raw-gst-launch-10-pipelines-debugging-below-the-app).

## Hailo

Experimental: nothing in the app has run on a Hailo device yet. What is decided:

- x64 packages may offer it as "Hailo (experimental, unverified)", only when a device is found, and never through `auto`.
- A failing device ends with an error, never with a silent change to the CPU.
- The proof is a Raspberry Pi 5 with the AI HAT+ 2, where ObservANT names Hailo in `/healthz` and finds the same cats as
  the CPU.
- It waits for OxidANT's Hailo backend, the compiled detector, and the hub's rules for its runtime files and licences.

## Web Build (WASM)

The Rust core first, then Flutter. Without `web/pkg/` the app waits 20 s and starts without the core, which only the About
page's demo needs.

```bash
nightly="$(sed -n 's/^RUST_NIGHTLY_TOOLCHAIN=//p' third_party/ANTfrastructure/linux/scripts/01-core/versions.env)"
rustup toolchain install "$nightly" --component rust-src --target wasm32-unknown-unknown
flutter_rust_bridge_codegen build-web --release --rust-root third_party/OxidANT \
  --wasm-pack-rustup-toolchain "$nightly"
flutter run --web-header=Cross-Origin-Opener-Policy=same-origin \
  --web-header=Cross-Origin-Embedder-Policy=require-corp
```

This build has no detection, no Chat, no agent and no ESP32 link. They need OxidANT's modules in `web/vision/`,
`web/text/` and `web/esp32/`. `omni_web_app_build` (`scripts/linux/lib/web-app-build.sh`) builds those too. The web lane
runs it.

Why the dated nightly and the headers: [The web build](web-build.md).

## When the image is at fault

These look like broken code, but the image lost something. Fix the image, never work around it here.

| Symptom | What the image lost |
| --- | --- |
| `package_config.json … Permission denied` from `flutter pub get` | Write access to Flutter's own tool folder |
| `No Android SDK found` | `ANDROID_HOME` |
| `Can't initialize ccache use` | A cache folder outside the checkout |
| `could not create temp file` from rustup | The container user's right to the Rust folders |
| `rustc: 1: ELF: not found` | The tag holds one architecture only |

A `Failed to pull` line in a CI log is usually GitHub printing the retry script, not a failed pull.

In the native lane about 63 compiles always miss the cache. They are CMake's own probes in folders with random names, and a
larger cache does not change that.

## Build pitfalls in detail

### The Rust manifest path

`rust_builder/linux/CMakeLists.txt` resolves its own folder with `REALPATH`, and `rust_builder/windows/CMakeLists.txt` must
not. Linux follows the plugin's symlink before it applies `..`, Windows shortens the path as text. With the wrong one the
build ends in `PathNotFoundException: … OxidANT/Cargo.toml`.

### Cargokit's Rust toolchain

`rust_builder/cargokit/` is a copy of [fzyzcjy/cargokit](https://github.com/fzyzcjy/cargokit). flutter_rust_bridge
takes it from there. Its `README` names the commit. Re-sync from upstream, then re-apply each local patch:

- It builds with the toolchain that rustup resolves for OxidANT, never with a floating `stable`, and accepts a version such
  as `1.98.1` as installed (`builder.dart`, `rustup.dart`).
- A profile build takes OxidANT's `profile` profile, which keeps the Profiling page's probes. Upstream takes `release`.
- Release and profile builds unwind a Rust panic (`CARGO_PROFILE_<NAME>_PANIC=unwind`), so Dart gets an exception
  instead of a dead process.
- `CARGOKIT_PREBUILT_DIR` takes a finished library and skips Cargo. The Windows arm64 lane uses it.
- `CARGOKIT_EXTRA_ENV` hands more variables to Cargo. `rust_builder` names a GPU package's device with it.
- `rust_builder/cargokit/gradle/plugin.gradle` reads the build directory through `project.layout`.
- It keeps only the major of a compile SDK such as `android-37.0`.
- `rust_builder/cargokit/build_pod.sh` is POSIX `sh`. The podspecs run it with `sh`.
- `rust_builder/cargokit/cmake/resolve_symlinks.ps1` has a `process` block for the PowerShell checks.
- The `build_tool` pubspec and its lock take Renovate's versions.

Upstream has the Gradle 9 `ExecOperations` port and the `windows-arm64` target. Neither is a patch now.

`scripts/linux/check-rust-toolchain.sh` reads the version out of the finished library and fails on another one.

### Two unwinders

**Symptom:** the Linux app dies with SIGABRT at the first C++ exception, even one its library catches, and nothing is logged.

**Cause:** Flutter's engine library exports `_Unwind_*` functions of its own. If it loads first, half of the exception code
comes from Flutter and half from libgcc.

**Fix:** `linux/CMakeLists.txt` links `gcc_s` before `flutter`. The hub's `check-flutter-unwinder-order.sh` fails a bundle
with the wrong order.
