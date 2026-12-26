# Windows builds

Windows builds run in a container with the image CI uses. Rules for agents: AGENTS.md § 4 and § 5.

## Build in the container

Needs [Stevedore](https://github.com/slonopotamus/stevedore) (`winget install stevedore`) and the hub's
[host setup](../../third_party/ANTfrastructure/docs/windows-host-setup.md).

```powershell
git submodule update --init --recursive third_party/ANTfrastructure
pwsh -File scripts/windows/Build-Windows-Container.ps1 -Configurations clangcl-release   # sources are copied in
pwsh -File scripts/windows/Start-Windows.ps1                                             # run the result on the host
```

`Build-Windows-Container.ps1` copies the sources into a container it keeps, so caches survive and the traps of a mounted
drive do not arise. To run exactly what CI runs, mount the checkout instead:

```powershell
& "$env:ProgramFiles\Stevedore\bin\docker.exe" run --rm --isolation process `
  --mount "type=bind,source=$PWD,target=C:\ws-mnt" -w C:\ws-mnt `
  ghcr.io/kataglyphis/kataglyphis_beschleuniger:winamd64 `
  pwsh -NoProfile -ExecutionPolicy Bypass -File C:\ws-mnt\scripts\windows\Build-Windows.ps1 -SkipMsixPackaging
```

- Use Stevedore's `docker.exe` by its full path. Rancher Desktop's comes first on `PATH` and knows only Linux containers.
- `--isolation process` gives the container all CPUs. Never pass it to `docker build`
  ([why](../../third_party/ANTfrastructure/docs/windows-build-lanes.md)).
- Mount at a path the image does not have, such as `C:\ws-mnt`.
- Never build on the host: its CMake is often too old. Use `pwsh`, never `powershell`.

### When the checkout is mounted

On some hosts Dart's and CMake's renames fail on a mounted drive
([symptoms](../../third_party/ANTfrastructure/docs/windows-build-lanes.md#run-side-wcifs-symptoms-process-isolation)).
Move the four folders below aside, then create junctions from inside the container. Remove them with `rmdir` before it
stops, or the host keeps dead ones.

```powershell
docker exec <name> cmd /c "mkdir C:\dtool & mkdir C:\fbuild\native_assets\windows & mkdir C:\pdtool & mkdir C:\pbuild & mklink /J C:\ws-mnt\.dart_tool C:\dtool & mklink /J C:\ws-mnt\build C:\fbuild & mklink /J C:\ws-mnt\packages\kataglyphis_native_inference\.dart_tool C:\pdtool & mklink /J C:\ws-mnt\packages\kataglyphis_native_inference\build C:\pbuild"
```

A Dev Drive refuses the mount until its filters are allowed
([how](../../third_party/ANTfrastructure/docs/windows-container-build-performance.md#transport-b--bind-mount-dev-drive-needs-setup)).
Without admin rights, copy the checkout to a folder on `C:` and mount that.

## Options

| Switch | Effect |
| --- | --- |
| `-Configurations` | `clangcl-debug`, `clangcl-profile`, `clangcl-release`, `msvc-debug`, `msvc-release`, with commas |
| `-SkipFormat`, `-SkipTests`, `-SkipDocs`, `-SkipMsixPackaging` | Leave out that part |
| `-CleanBuild` | Start from nothing |
| `-StopOnError` | Stop at the first failed step |
| `-CodeQL` | Scan instead of checking ([CodeQL](project-operations.md#codeql-only-on-request)) |

**Trust the exit code and `failedSteps` in `logs/build-summary-*.json`, never the end of the log.** A failed step does not stop
the run, and the log still ends with `=== Build Complete ===`.

### Tar-pipe inbound exclusions

`Build-Windows-Container.ps1` sends the checkout through `tar`, which stops at the first entry it cannot read. Flutter's plugin
junctions and OxidANT's `target` are therefore left out. A pattern matches at every depth: to leave out a folder at the root
only, such as `build`, use `-ExcludeRootEntries`. `.git` keeps its index, because the format gate lists files with it.

## Troubleshooting containerized Windows builds

| Symptom | Cause and fix |
| --- | --- |
| `Could NOT find PkgConfig`, or `rustup not found in PATH` | An old image: pull `:winamd64` again |
| `PathNotFoundException … sqlite3.dll.tmp` | A rename on the mounted drive: make the junctions above |
| `mismatch detected for 'RuntimeLibrary'` in Debug | Something sets `/MT`. Remove it; Flutter needs `/MD` |
| `STATUS_ENTRYPOINT_NOT_FOUND`, or `bad-free` at the start of a Debug app | The wrong ASan library. Use Microsoft's, as `Start-Windows.ps1` stages it |
| `STATUS_DLL_NOT_FOUND` | A library is missing beside the exe. Start through `Start-Windows.ps1`, and rebuild a runner that has a `bin\` folder |
| `mfvideosrc` does not exist | The container has no Media Foundation. Test the camera on the host |
| `hcs::CreateComputeSystem` fails at a mount | The target exists in the image. Mount at `C:\ws-mnt` |
| `docker commit` ends with `0x20` | The container ran with `--isolation process`. Use `hyperv` for one you want to commit |
| git cannot write its files in the container | Work in a fresh folder on `C:\`, outside the image's folders |
| `.plugin_symlinks … is not an existing directory` | Delete `windows\flutter\ephemeral` and `.dart_tool`, then build again |
| `dartjni.dll` needs `jvm.dll` | CMake found a JDK. Configure from scratch; `windows/CMakeLists.txt` switches JNI off |
| `windows/cmake/FixRecordWindows.cmake` warns that it is no longer needed | A plugin release fixed the line. Delete the file, its `include` and its test |

## ONNX Runtime in the Windows runner

The runner ships the image's ONNX Runtime and proves it. Never copy one in by hand.

1. The build copies it beside the exe, with its providers and GenAI.
2. The hub's check compares every file with the image and writes `ort-chain-stamp.json`.
3. `Start-Windows.ps1` checks again at each start and refuses a runner whose runtime is missing, changed or foreign. Windows
   has an ONNX Runtime of its own in System32 that would otherwise load.

`runner\Release` is the copy MSIX packs and `Start-Windows.ps1` starts. Every build makes it new from the first preset.

## The app's Windows installers

Every release carries an MSI and a signed MSIX for x64 and arm64. `Package-OmniAccelerANT.ps1` makes both from the runner folder
on the CI host with the hub's `WindowsAppFolder.Common`, as ObservANT's packager does
([its page](https://github.com/Kataglyphis/ANTfrastructure/blob/develop/docs/msi-packages.md)). The hub's `Install-Wix.ps1`
first installs the WiX version that the hub pins for its image.

- **MSI:** installs per machine into `Program Files\OmniAccelerANT` and upgrades in place. The version is `pubspec.yaml`'s.
- **MSIX:** trust the `-testcert.cer` beside it under `LocalMachine\TrustedPeople` before installing.
- **Signature:** the project's lasting self-signed certificate signs the MSI and the MSIX (`WindowsReleaseSigning.Common`). It comes from the secrets
  `WINDOWS_SIGNING_PFX_BASE64` and `WINDOWS_SIGNING_PFX_PASSWORD` and must be `scripts/windows/installer/release-certificate.cer`.
  A build without the secrets, such as a fork's, leaves the MSI unsigned and signs the MSIX with a throwaway certificate;
  on `main` it fails instead. The programs inside the packages carry no signature of their own.
- `Test-OmniAccelerANTInstallers.ps1` installs both, checks architecture, shortcut, signature and licences, starts the app as a
  double-click would, and removes it.

A local `Build-Windows.ps1` without `-SkipMsixPackaging` also packs an MSIX. `msix_config.build_windows` stays `false`:
otherwise msix builds the app a second time with another generator.

### winget

After a release, `New-WingetManifest.ps1` writes the manifests of `Kataglyphis.OmniAccelerANT` and `Kataglyphis.ObservANT`. It
takes both MSIs of each program from the release, checks them against `SHA256SUMS` and lets winget validate the result:

```powershell
pwsh -File scripts/windows/New-WingetManifest.ps1 -Version 2.3.0 -Destination C:\temp\winget
```

Each program needs a pull request of its own to [winget-pkgs](https://github.com/microsoft/winget-pkgs), with its folder under
`manifests/k/Kataglyphis/`. `-MsiDirectory` reads MSIs from a folder, to try it before a release. The GPU packages stay out,
because each needs its vendor's card.

**A release sends both requests itself.** `release.yml` calls [`winget.yml`](../../.github/workflows/winget.yml) after it has
published. Microsoft's moderators then approve each request, which can take days. The requests are sent only when both of
these are set in this repository:

- the variable `WINGET_SUBMIT` is `true`;
- the environment `winget`, limited to `main`, has the secret `WINGET_TOKEN`: a classic token with the scope `public_repo`
  and an expiry date. The scope covers every public repository of the owner, so keep the token in this environment only.

After a failure, start `winget.yml` by hand on `main`. It never sends the same version twice. On any other branch it only
writes and validates the manifests of the newest release.

## The CI lanes

**x64** ([`windows-x64.yml`](../../.github/workflows/windows-x64.yml)):

- `build-clang` runs the quality gates and the Release build in the container. The host then tests the result: the C ABI, the
  plugin's C++ tests, the import walk and a start of the app. The container cannot load Flutter's library.
- `build-clang-debug` builds the app and the integration test with ASan and UBSan in one container.
- `ort-runner-suite` runs the PowerShell tests.

**arm64** ([`windows-arm64.yml`](../../.github/workflows/windows-arm64.yml)) is a hybrid, because Flutter cannot cross-build it:

- `natives` cross-builds `oxidant.dll` in the hub's container.
- `app` builds the Flutter part on a real arm64 runner and runs the same tests as x64. `app-debug` proves that a Debug app starts.
- Never run a plain `flutter build windows` there: it picks MSVC, which cannot compile the plugins. `Build-WindowsArm64App.ps1`
  uses clang-cl and fails if another compiler was used.

### The `$GIT_DIR` limit

Git stops with `'$GIT_DIR' too big` when nested submodules make its path too long. It is git's own limit, so a shorter clone
folder does not help. The lane therefore removes `third_party/DocumANTation` from the checkout, which no Windows build needs.

- Leave `mount-source` and `mount-target` unset; the action uses the short clone.
- Paths of uploads are absolute under `steps.prep.outputs.workspace`. A relative one finds nothing.

## Rules that look like mistakes

- **`-ftime-trace` stays on,** though nothing reads it. It keeps C++ units out of sccache, which would hand back an old object
  after a C++ module changed
  ([why](../../third_party/ANTfrastructure/docs/windows-container-build-performance.md)).
- **Docs use `pub global activate dartdoc`,** not the SDK's `dart doc`, which crashed on Flutter apps.
- **Never `dart format .`:** it walks into `.git`, whose paths are too long for Windows.

### Windows pieces deliberately not reused

- `WindowsAppRunner.Common` starts the first exe it finds. This tree holds four, so `-Configuration` would do nothing.
- `Invoke-CmakeConfigureAndBuild` joins configure and build, but a step must run between them. It also knows no source folder
  and no `install` target.

## The agentic loop

`scripts/agentic-loop/` holds its config and prompts. It runs opencode v2 on the host and builds in the container
([the hub's page](../../third_party/ANTfrastructure/docs/windows-agentic-loop.md)).

```powershell
pwsh -File scripts/agentic-loop/Invoke-AgenticLoop.ps1            # -DryRun checks the wiring, -PlannerOnly, -ExecutorOnly
```

It commits with `git add -A`. Check that it is not running before you work in the same tree. Edit the overlays, never
`.opencode/agents/`, which is generated.
