# GPU packages

The Linux packages for NVIDIA and AMD and the Windows packages for CUDA and DirectML. All are x64. CI builds them as
unverified candidates, and a release takes one only with a receipt from real hardware.

## The candidates

| | Linux (`[ci gpu-lin]`) | Windows (`[ci gpu-win]`) |
| --- | --- | --- |
| NVIDIA | CUDA image | `-OrtProvider cuda` |
| AMD | ROCm image, MIGraphX | `-OrtProvider directml` |
| Formats | TAR, DEB, AppImage | MSI, MSIX |
| Pick one | `gpu-tuple`: `nvidia-x64` or `amd-x64` | `gpu-vendor`: `nvidia` or `amd` |

Both workflows also start by hand and from `release.yml`. A caller passes `GHCR_PAT` or inherits secrets. No device
proves Linux arm64 NVIDIA, so it has no candidate, and Windows on ARM has no GPU image.

**What a green candidate proves:** the packages carry the locked model with its licence, start on a clean host and run
the model on the CPU with the packaged ONNX Runtime. An AMD package must also refuse `migraphx` by name at its own
plugin and run with `auto` ([Linux GPU build selection](camera-native.md#linux-gpu-build-selection)). It does not prove
that a GPU ran anything.

**On Windows**

- `-OrtProvider` defaults to `auto`: the CPU package, which streams through DirectML when that loads. `cpu` pins the CPU.
- `cuda` and `directml` need `-SkipMsixPackaging` in the container build. The host script takes a GPU runner only with
  the matching `-OrtProvider`.
- The runner proof can require a provider (`-RequiredProvider`). Packaging rejects a runner stamp without that proof.
- CPU, NVIDIA and AMD installers have their own identities, so they install side by side.
  `Get-WindowsInstallerIdentity` in `WindowsGpuBuild.Common.psm1` is the one table. Never change an UpgradeCode or
  an MSIX name: the next release would no longer replace an installed one.

**Reruns and repeated calls**

- Upload names include the run attempt. If only a later job is rerun, its upload is missing: rerun the build too.
- Give two calls with the same selection in one run different `caller-scope` values (1 to 32 lowercase letters, digits
  and hyphens, a letter first). Equal ones cancel each other.

## GPU receipts

A receipt is a run by hand on the owner's machine; there are no self-hosted runners. `release.yml` builds the
candidates with `verify-gpu`, which adds a producer receipt and a clean-host CPU receipt. It then holds `gpu-promote`
in the `gpu-receipts` environment, where the owner is the required reviewer.

1. Check out the release run's commit on each machine, with `gh auth login` done:
   `git checkout --detach <sha>; git submodule update --init --checkout third_party/ANTfrastructure third_party/OxidANT`.
2. Run the four commands, with `RUN` as the release run's id:

   | Machine | System | Command |
   | --- | --- | --- |
   | RTX 2080 | Linux, native or WSL | `bash scripts/linux/gpu-hand-receipt.sh RUN nvidia` |
   | RTX 2080 | Windows, admin pwsh | `pwsh -File scripts/windows/Invoke-GpuHandReceipt.ps1 -RunId RUN -Vendor nvidia` |
   | RX 9070 XT | Linux, native or WSL | `bash scripts/linux/gpu-hand-receipt.sh RUN amd` |
   | RX 9070 XT | Windows, admin pwsh | `pwsh -File scripts/windows/Invoke-GpuHandReceipt.ps1 -RunId RUN -Vendor amd -DirectMLIndex N` |

   `N` is the card's DXGI adapter index, from the hub's `verify-dxgi-adapter.py`.
3. Approve `gpu-promote` once all four receipts are filed.

**Rehearse first.** One file does steps 1 and 2 on any host and files nothing: it checks the tools, clones the run's
commit into a new folder, picks the card and writes a log. It needs no checkout, so it also runs on a new host over SSH.

- Linux: `ssh USER@HOST 'bash -s -- RUN amd' < scripts/linux/gpu-rehearsal.sh`
- WSL on a Windows host, with this machine's GitHub login passed through the pipe, never on a command line:
  `{ echo "export GH_TOKEN=$(gh auth token)"; cat scripts/linux/gpu-rehearsal.sh; } | ssh USER@HOST 'wsl -- bash -ls -- RUN amd'`
- Windows, admin pwsh: copy `scripts/windows/Invoke-GpuRehearsal.ps1` there, then
  `pwsh -File Invoke-GpuRehearsal.ps1 -RunId RUN -Vendor amd`. It takes the vendor's card with the most memory.

A run that built only some packages needs its `gpu-tuple` too: `--selection amd-x64` (`-Selection amd-x64`).
`--check-only` (`-CheckOnly`) stops before the test.

**What a command does.** It downloads the candidate and checks its digest and the clean-host receipt. It runs the
packaged detector on CPU and GPU in every format and requires equal results and a provider profile. A test frame goes
through the plugin's texture, and the small GenAI model decodes a text. Then it files the receipt through
`gpu-receipt.yml`; `--no-submit` (`-NoSubmit`) keeps it local. The text must run on the
GPU too. Only Linux AMD may fall back to the CPU, with the reason recorded; on
2026-12-26 it decoded on an RX 9070 XT.

**What a Linux host needs:** the vendor's driver and runtime, `gh`, `python3`, `dpkg-deb`, `unsquashfs`, `xvfb-run`
and, for AMD, the `render` and `video` groups. It also needs at least
15.5 GiB of free disk; `PROFILE_DISK_FLOOR_BYTES` raises that. A cold AMD compile takes six to
nine minutes on an idle machine and longer on a busy one; a step may take 45 minutes.

**Under WSL** the command starts the packages in a container, so no groups or `xvfb-run` are needed.

- NVIDIA runs in `:latest`. `GPU_CUDA_LIBS` names a folder with the libraries of CUDA and cuDNN out of `:latest-nvidia`
  ([hub: on Linux](../../third_party/ANTfrastructure/docs/gpu-artifact-receipts.md#on-linux)).
- AMD runs in `:latest-rocm`, on the first card that is no processor graphics. An image older than the hub's rebuilt
  `librocdxg` hangs there. `GPU_ROCDXG_LIB` then names a copy that the hub's
  [`build-rocdxg.sh`](../../third_party/ANTfrastructure/docs/linux-amd-wsl.md#an-image-without-the-fix)
  builds; over SSH add `export GPU_ROCDXG_LIB=...` to the `echo`.
- WSL hides an AMD card's PCI entry, where ONNX Runtime looks for devices. The command mounts one with the ids ROCm
  reads from the card, so the receipt proves the package on the card, not that the app finds it under WSL.

**What a Windows host needs:** the driver, `gh`, `python` and an elevated `pwsh`. NVIDIA also needs CUDA and cuDNN in the
versions of the hub's
[§ *A GPU package's host runtime*](../../third_party/ANTfrastructure/docs/linux-accelerator-images.md#a-gpu-packages-host-runtime),
with their `bin` folders on `PATH`. Without them the check stops at its first CUDA run, after the CPU run has passed.

**What `gpu-promote` accepts**

- Only receipts whose `actor` and `triggering_actor` are the repository's owner count. It takes the newest one per
  package and names every other run in the log.
- `stage_gpu_artifact.py` refuses bytes that a receipt does not name
  ([hub: checked bytes](../../third_party/ANTfrastructure/docs/gpu-artifact-receipts.md#stage-checked-bytes-for-a-release)).
- A missing receipt fails the release. A rerun changes the attempt that every receipt names, so start a new release run
  and repeat the four commands.

`scripts/linux/tests/test-gpu-receipt-promotion.py` plays all of this through with fake packages.

**Limits.** The MSI is unpacked with `msiexec /a`, which is not an installed package. A check that times out can leave
Windows Installer processes behind. The disk checks are no sandbox for hostile archives. The origin of the GPU images'
DirectML DLL is not established yet.
