# The Linux lanes on your machine

The native, web and Android lanes run locally in the same image, with the same script and arguments as in CI. The
driver is `scripts/windows/Invoke-LinuxLane.ps1`; AGENTS.md § 5 holds its commands.

## How a lane runs

- **Same arguments as CI.** The driver runs what the lane's workflow file says. It reads `extra-args:` and `script:` of the
  first container step and starts them through the hub's
  [container runner](../../third_party/ANTfrastructure/docs/linux-containers-on-windows.md#the-powershell-runner). A
  parameter such as `-BuildMode` replaces one value.
- **It is no YAML parser.** Keep `extra-args:` on one line beside a folded `script: >-`, one matrix row, and a caller's
  `with:` right after its `uses:`, as flat `key: value` lines without expressions. The container step takes no input beside
  these two and the Android lane's `addon:`. The driver stops at anything else, and at a parameter that it does not know.
- **No blank and no deeper line in the script.** YAML keeps the line break there, so in CI the command would end.
- **Variables come from the job's `env:`,** then from the workflow's. Those of another step or job do not count.
- **One lane at a time.** The driver refuses to start beside another Linux lane or a Windows build, and
  `Build-Windows-Container.ps1` refuses beside a Linux lane. `-Force` overrides both.
- **Engine:** Rancher Desktop's `nerdctl` on Windows (`NERDCTL_EXE` overrides), `docker` in CI. A Linux host with a
  rootless engine runs the lane as root
  ([why](../../third_party/ANTfrastructure/docs/linux-build-basics.md#a-lane-under-a-rootless-engine-on-a-linux-host-runs-as-root)).
- **Inputs are flags,** never environment variables. A missing required flag ends with exit code 2.
- **The app's name** comes from `pubspec.yaml` through `resolve_app_name`. Never write it into a script.
- **Flutter comes from the image,** at `/opt/flutter`. No Linux lane installs it. To change its version, change the
  image. A `flutter/` folder in the repository is a leftover you can delete.
- **`--package-formats`** defaults to `tar`. Only `flatpak` downloads the 1.9 GB of Flathub runtimes.

For x64, CI runs this in the container:

```bash
bash /workspace/scripts/linux/ci/ci-container-run-native-linux.sh \
  --arch x64 --build-mode release --flutter-dir /opt/flutter --app-name omni-accelerant \
  --package-formats tar,deb,flatpak,appimage --install-packaging-deps true \
  --strict-checks true --run-codeql false --run-docs false
```

## What the native lane checks

Between the build and the packaging it runs the runtime closure, the `knt` ABI gate, the plugin's C++ tests
(`KATAGLYPHIS_PLUGIN_TESTS=1`), the launch check, the integration test and the webcam frame test.

Linux and Windows switch off optional JNI discovery before Flutter's plugin rules. Otherwise a JDK on the build host
adds an unused library whose JVM is missing from the package.

`KATAGLYPHIS_LINKER=lld` is an opt-in for this lane (`-Env KATAGLYPHIS_LINKER=lld`). It saves about a second when a
Debug build links again and nothing in a release build. `mold` works too. CI never sets it
([the hub's switch](../../third_party/ANTfrastructure/docs/shared-script-libraries.md#linker-selectsh--an-opt-in-linker)).

## Write-heavy folders stay off the mount

A mounted Windows drive refuses `utime`, `chmod`, `rename` and `remove` for the container's user. The driver puts these
folders on named volumes or in `/tmp`, and only finished packages go to `out/`.

| What | Where | The error without it |
| --- | --- | --- |
| CMake's build tree | Volume on `build/` | none seen |
| pub's cache | Volume on `.pub-cache/` | `Rename failed … Permission denied`, only on a run that downloads something |
| Cargo's target tree | Volume on `third_party/OxidANT/target` | `failed to build archive … failed to remove temporary directory` |
| Everything of flatpak, the bundle included | `/tmp/flatpak-work`, then copied out | `error: fchmod: Operation not permitted` |
| ccache | `/var/cache/ccache` in the image | `Failed to set permissions` |
| sccache's disk level | Volume on `/var/cache/sccache` | none, but every run compiles cold |

Always write a volume as `--mount type=volume,source=…,target=…`. Under Windows `nerdctl`, `-v name:/path` mounts a
folder instead.

## The compiler cache

The native lane starts with `flutter clean`, so its speed comes from sccache: the volume, then the S3 bucket that the
image builds share. With both, a lane with empty volumes took 5 min 48 s instead of 6 min 50 s.

- `New-LaneSccacheS3Secret` reads the key from the `KATAGLYPHIS_SCCACHE_S3_*` variables on Windows, or from
  `~/.config/kataglyphis/sccache-s3.env` on Linux, and mounts it as a secret file. The key reaches only the server.
- The lane waits for the uploads in an EXIT trap. A second `trap … EXIT` in the same shell would replace it, so the web
  lane sets its own in a subshell.
- CI cannot reach the bucket and uses `actions/cache`.

## arm64

Register QEMU once per boot of the Linux VM
([how](../../third_party/ANTfrastructure/docs/cross-build-verification.md#foreign-arch-execution-needs-qemu-binfmt--registered-without-sudo)).
An emulated run builds TAR and DEB only. Flatpak and AppImage fail under emulation
([why](../../third_party/ANTfrastructure/docs/linux-containers-on-windows.md#emulated-arm64-cannot-run-bubblewrap-or-static-pie)).
CI builds arm64 on a real arm64 runner.

## When a lane fails

| What you see | Cause | What to do |
| --- | --- | --- |
| `Failed to set file modification time, path = '/workspace/pubspec.lock'` | A package's `pubspec.yaml` is newer than the lock, often after a submodule pull | `(Get-Item pubspec.lock).LastWriteTime = Get-Date`, then run again |
| `stat /dev/kvm` | The Android emulator needs KVM in the VM, once per boot | [Set it up](../../third_party/ANTfrastructure/docs/consumer-image-contract.md#the-android-emulator-runs-on-amd64-with-kvm), or pass `-EmulatorSmoke false` |
| `error: fchmod` after `Pruning cache` | `flatpak build-bundle` wrote onto the mount, not the pruning | Keep the bundle in `/tmp/flatpak-work` |
| flatpak-builder ends with an error, but a bundle exists | A late stage failed after the export | Nothing: the lane asks `ostree refs` whether the app is committed |
| An empty `/workspace` | Drive `D:` is missing in containerd's namespace, or a WSL path was passed | [Use the Windows path](../../third_party/ANTfrastructure/docs/linux-containers-on-windows.md#an-empty-mount-is-not-a-missing-drive) |
| `Device or resource busy (errno 16)` from `flutter clean`, or `wsl: Failed to translate` | Noise | Nothing |

## The Dart gate without a lane

For the smallest loop, run only format, analyze and test. No host Flutter is needed.

```powershell
pwsh -File scripts/windows/Invoke-DartChecks.ps1            # -SkipFormat, -SkipAnalyze, -SkipTest, -Fix
pwsh -File scripts/windows/Invoke-DartChecks.ps1 -Engine wslc   # in WSL 3's own engine, faster when warm
```

The first command also works on a Linux host. Under a rootless engine the runner starts it as root by itself.

The tests take about half a minute once the cache is warm, `flutter analyze` two to six minutes. The first `wslc` run
pulls the image into its own store, about 30 GB. It runs `linux/amd64` only.

This is not a lane: no CMake gate, no build, no packaging, no C++ or Rust.
