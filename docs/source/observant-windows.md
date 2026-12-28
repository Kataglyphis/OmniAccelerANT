# The Windows ObservANT

`scripts/windows/observant/`, built and tested in `:winamd64` (2026-10-06), is the Windows twin
of the package above. `scripts/windows/observant/Package-ObservANT.ps1` builds one install
folder and the zip and the MSI around it. The MSI comes from the hub's WiX source, and
`observant-extras.wxi` adds what only ObservANT has. Like `package-observant.sh`, the script stamps the build into the exe as
`OBSERVANT_VERSION` (the version and the short commit), which `/healthz` and the Settings page
show. Run it inside `:winamd64` with the web lane's build:

```powershell
pwsh -File scripts\windows\observant\Package-ObservANT.ps1 -WebRoot <build\web>
# out\omni-observant-<version>-windows-x64.msi   (one click: double-click it)
# out\omni-observant-<version>-windows-x64.zip   (the same folder, portable)
# with -Msix also:
# out\omni-observant-<version>-windows-x64.msix           (signed; see "The MSIX" below)
# out\omni-observant-<version>-windows-x64-testcert.cer   (only without -MsixPfx)
```

**Windows arm64 (since 2026-10-16).** `-Arch arm64` cross-builds the producer for
`aarch64-pc-windows-msvc` inside the image's arm64 bundle (`:winarm64`), takes its DLLs from
the arm64 runtime and the VC++ runtime from Visual Studio's arm64 redist, never the x64
container's `System32`, and names the files `…-windows-arm64.*`. An x64 host cannot run them,
so `web.yml`'s `observant-windows-arm64-test` installs the MSI on `windows-11-arm`: first the
hub's arch gate over the unzipped package (67 binaries, all arm64, every import resolved),
then the same `Test-ObservANTWindows.ps1`, which there also checks the real firewall rule.
That host has no GStreamer of its own, so the viewer checks say SKIP; the x64 run plays one.
Media Foundation on a desktop loads Microsoft's own Store codecs (HEVC, VP9), which the module
check counts as Windows. ONNX Runtime's own imports are part of the DLL closure: its
`msvcp140_1.dll` was missing from the first arm64 package, and from the x64 one on a PC
without the VC++ redist.

**One folder.** `C:\Program Files\ObservANT` holds:
- `kataglyphis_observant.exe`;
- the DLLs it and its plugins import (the hub's `Copy-PeImportClosure`), plus the
  [VC++ runtime](../../third_party/ANTfrastructure/docs/windows-package-runtime.md#the-vc-runtime), which a clean Windows
  lacks;
- the GStreamer plugin subset in `lib\gstreamer-1.0`, with Media Foundation and kernel
  streaming for the camera, and `openh264` as the stream's codec. **openh264 is a required
  plugin on Windows**, because the image builds no `vpx`;
- the plugin scanner;
- the chain ONNX Runtime from `Copy-ChainOrtBeside`, proved by the hub's G6 census
  (`New-OrtProvenPayload`) before packaging;
- `models\deim_dfine_n_coco.onnx` (its license and notice in `share\omni-observant\`) and the
  web build.

**The web build is cut and compressed as on Linux** (2026-10-17; § *The web build ships compressed*).
`Package-ObservANT.ps1` leaves out the `wimp` and `webparagraph` renderers and the `*.symbols`
maps, about 18 of the build's 55 MB, and stops if `flutter_bootstrap.js` ever asks for those
renderers. On x64 it runs the producer's `--precompress` over its copy, so the service sends
zopfli `.gz` files. The arm64 package has none: its producer cannot run on the amd64 host that
packages it, so that service gzips at run time, as every Windows one did before.
`Test-ObservANTWindows.ps1` checks the cut, that `main.dart.wasm` goes out gzipped and unzips
to the installed file, and on x64 that it is the packaged `.gz` byte for byte and every file
the server gzips has one.

The exe points GStreamer, ONNX Runtime and the model at that folder itself (OxidANT's
`install.rs`), so it needs no launcher and nothing on PATH.

**The MSI** installs per machine. It adds:
- a Start menu folder, **ObservANT**, with **ObservANT** and **ObservANT page**;
- an entry (shortcut) in the all-users Startup folder, so ObservANT starts minimized at every
  logon. A logon task, by owner decision on 2026-10-06: a boot-time service would run in
  Session 0, and nobody has yet shown that a service can open a webcam there.

Both entries are features: deselect them in the installer, or switch autostart off later in
Task Manager under *Startup apps*. Settings go in `%ProgramData%\omni-accelerant\observant.toml`;
the template ships in `share\omni-observant`.

**The MSI opens Windows Firewall to the local subnet**, so Windows does not ask. The rule is
bound to the exe, not to ports, so a changed `http_port` or ICE range in `observant.toml` stays
covered. It carries `IgnoreFailure`: a Windows without the firewall service, such as the
image's process-isolated container, still installs. Packaging needs WiX's firewall extension,
which the hub's final stage installs (`WIX_FIREWALL_EXT_VERSION`).

**`Test-ObservANTWindows.ps1` checks the MSI** inside `:winamd64` as admin. It and
`Test-ObservANTMsix.ps1` use ANTfrastructure's `WindowsSmokeTest.Common` assertions and exit
with the failed check count. In the image, 14 checks passed on 2026-10-06:
- the MSI's firewall rule: LAN-only, bound to the exe, installing where it cannot apply;
- the silent install, its files, the Startup entry and the shortcuts;
- the installed exe run with a scrubbed environment, only System32 on PATH: `/healthz` and the
  page answer, and every loaded module comes from the install folder or Windows, idle and with
  a viewer;
- a `webrtcsrc` viewer decoding 60 frames: its EOS, which only `identity eos-after=60` sends,
  is the proof. After it the signaller can lose its peer before `gst-launch` tears down and
  exit 1 with `send failed because receiver is gone` (once in the 2.2.0 dry run, 2026-10-18);
  that error alone after the EOS still passes, any other fails;
- the bundled model on the bundled ORT finding the cat;
- a silent uninstall that leaves nothing.

The container has no firewall service, so the test prints `SKIP` for the rule itself; on a host
whose firewall runs, two more checks run: the rule exists after the install and is gone after
the uninstall. `web.yml`'s `observant-windows` job packages and tests the MSI around each run's
web build.

**On a real Windows 11 host** (the dev box, no camera, 2026-10-06), the MSI installed and
uninstalled cleanly through UAC:
- its firewall rule was an inbound allow for the exe, limited to `LocalSubnet`;
- started from the Startup shortcut, the exe served the page and a test pattern
  (`no camera found`), with all 128 modules from its folder or Windows;
- a browser on another device on the LAN played the stream through that rule.

**The MSIX** (`-Msix`) packs the same folder, which G6 has already proved, with
`AppxManifest.xml`. It installs per user, needs no admin, and adds three things:
- a `desktop:StartupTask` for the logon start, which *Startup apps* turns off;
- the `omni-observant` alias, the Linux packages' command name;
- two firewall rules, TCP 8080 and UDP 40000-40099, on private and domain networks. MSIX rules
  take ports and profiles but no remote scope, so unlike the MSI's rule they are not limited
  to the local subnet, and a changed `http_port` or ICE range is not covered.

An MSIX installs only when Windows trusts its signer:
- `-MsixPfx` signs with your certificate; its password goes in `MSIX_PFX_PASSWORD`, and
  `-MsixPublisher` must equal its subject.
- Without it, the [project's own certificate](windows-builds.md#the-apps-windows-installers) signs, or in a build without
  it one made for that build. Its `.cer` lands beside the package. Import it into `LocalMachine\TrustedPeople` (admin), then double-click the `.msix`.
- `Package-ObservANT.ps1` refuses an unsigned result, because the hub's signing step only
  warns when it fails.

**`Test-ObservANTMsix.ps1` checks the MSIX.**
- Everywhere: the signature against the publisher and the certificate file, the manifest's
  startup task, alias and firewall rules, and the payload.
- With `-Install`, on a hosted runner: it installs for the current user, finds the rules in
  Windows Firewall, starts the alias, reads `/healthz`, checks that every module comes from
  the package or Windows, and removes the package again.

CI runs both halves on x64 and arm64 runners, not in the container: Server Core cannot deploy an
MSIX (`0x80073D19`). The test Pi reached the dev box's page through the MSIX's rules.

**Not verified yet:** a camera on Windows, the start at a real sign-in (the MSI's Startup
entry and the MSIX's startup task), and arm64.
