#requires -Version 7.0
# Copyright (c) 2025 Kataglyphis
# SPDX-License-Identifier: MIT
<#
.SYNOPSIS
    The native half of the Windows arm64 app, cross-built in the family image's arm64 bundle.
.DESCRIPTION
    Under -OutDir: runtime\, everything the exe loads beside it (for CARGOKIT_PREBUILT_DIR).
    Flutter cannot cross-build windows-arm64 (flutter/flutter#62597).
#>
[CmdletBinding()]
param(
    [string]$WorkspaceDir = 'C:\ws',
    [string]$OutDir = 'dist\windows-arm64-natives'
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Resolve-BuildModule.ps1')
Import-BuildModule @('WindowsCrossBundle.Common', 'WindowsMsvcRuntimeNotice.Common', 'WindowsMediaRuntime.Common', 'WindowsCapturePlugins.Common')
# G6 and its stamp, as the x64 runner gets them; the app job re-proves the stamp on the device.
Import-BuildModule @('WindowsOrtProvenance.Common', 'WindowsOrtPayload.Common', 'WindowsOrtLicense.Common', 'WindowsOrtRunner.Common', 'WindowsThirdPartyLicense.Common')
Assert-ImageLicenseVersion -RepoRoot $WorkspaceDir

$out = Join-Path $WorkspaceDir $OutDir
$runtime = Join-Path $out 'runtime'
if (Test-Path -LiteralPath $out) { Remove-Item -LiteralPath $out -Recurse -Force }
$null = New-Item -ItemType Directory -Force -Path $runtime
& (Join-Path $PSScriptRoot 'Stage-DetectorModel.ps1') -WorkspaceDir $WorkspaceDir -RunnerDir $runtime

# Target tree off the bind mount (docs/source/linux-lanes.md); the cross opt-in lets pkg-config read arm64 .pc files.
$env:PKG_CONFIG_ALLOW_CROSS = '1'
# As cargokit's patch does: OxidANT's release profile aborts on a panic, and the app must get it as a Dart exception.
$env:CARGO_PROFILE_RELEASE_PANIC = 'unwind'
$cargoTarget = Join-Path $env:TEMP 'omni-arm64-cargo'
& cargo build --manifest-path (Join-Path $WorkspaceDir 'third_party\OxidANT\Cargo.toml') --release --lib `
    --target aarch64-pc-windows-msvc --target-dir $cargoTarget
if ($LASTEXITCODE) { throw "cargo build of oxidant.dll for aarch64-pc-windows-msvc failed (exit $LASTEXITCODE)." }
Copy-Item -LiteralPath (Join-Path $cargoTarget 'aarch64-pc-windows-msvc\release\oxidant.dll') -Destination $runtime

# The chain layout checks every PE against the target, so arm64 is named before the first copy and before G6 runs.
$env:WINDOWS_TARGET_ARCH = 'arm64'
# ORT and the plugins are loaded by name, never imported, so they seed the closure by copy.
$null = Copy-ChainOrtBeside -OnnxRoot "$env:ONNX_ROOT" -Destination $runtime
$null = Copy-ChainGenAiBeside -OnnxRoot "$env:ONNX_ROOT" -OnnxGenAiRoot "$env:ONNX_GENAI_ROOT" -Destination $runtime
$null = Copy-ChainQnnBeside -Destination $runtime
$null = Copy-CapturePlugin -Destination (Join-Path $runtime 'gstreamer-1.0') -Arch arm64

$seeds = @(Get-ChildItem -LiteralPath $runtime -Filter '*.dll' -File -Recurse | ForEach-Object FullName)
$added = @(Copy-PeImportClosure -Path $seeds -SearchDirectory @(Get-ProductDllSearchPath -Arch arm64) -Destination $runtime -Arch arm64)
Write-Host "arm64 natives in $out`: $($seeds.Count) seed(s), $($added.Count) closure DLL(s) in runtime\"

# G6 needs a host exe, and the app's is built later on the device: an arm64 stub sits where it will; the app job re-proves with the real one.
$proofDir = Join-Path $env:TEMP "omni-arm64-g6-$([guid]::NewGuid().ToString('N'))"
Copy-Item -LiteralPath $runtime -Destination $proofDir -Recurse
$hostCrate = Join-Path $env:TEMP "omni-arm64-g6-host-$([guid]::NewGuid().ToString('N'))"
$null = New-Item -ItemType Directory -Force -Path (Join-Path $hostCrate 'src')
Set-Content -LiteralPath (Join-Path $hostCrate 'Cargo.toml') -Value "[package]`nname = `"omni_accelerant`"`nversion = `"0.0.0`"`nedition = `"2021`"`n`n[workspace]`n"
Set-Content -LiteralPath (Join-Path $hostCrate 'src\main.rs') -Value 'fn main() {}'
& cargo build --manifest-path (Join-Path $hostCrate 'Cargo.toml') --release --target aarch64-pc-windows-msvc --target-dir (Join-Path $hostCrate 'target')
if ($LASTEXITCODE) { throw "cargo build of the G6 host stub for aarch64-pc-windows-msvc failed (exit $LASTEXITCODE)." }
Copy-Item -LiteralPath (Join-Path $hostCrate 'target\aarch64-pc-windows-msvc\release\omni_accelerant.exe') -Destination $proofDir
$proof = Invoke-RunnerOrtProof -RunnerDir $proofDir
Copy-Item -LiteralPath (Join-Path $proofDir 'ort-chain-stamp.json') -Destination $runtime
# The proof's folder holds the NPU's texts too; copied onto an existing licenses\ it would nest.
Remove-Item -LiteralPath (Join-Path $runtime 'licenses') -Recurse -Force
Copy-Item -LiteralPath (Join-Path $proofDir 'licenses') -Destination $runtime -Recurse
Remove-Item -LiteralPath $proofDir, $hostCrate -Recurse -Force
Write-Host "G6: the chain ONNX Runtime in runtime\ is proved and stamped: $(@($proof.Stamp.sha256.Keys) -join ', ')"
# After the proof's licenses\ copy, which would otherwise nest into an existing folder; x64 installs the same notice from CMake.
$null = Copy-MsvcRuntimeNotice -Root $runtime
