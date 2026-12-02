#requires -Version 7.0
<#
.SYNOPSIS
    The clean-host check windows-clean-gpu-check runs on a GPU candidate: install both installers in
    GPU_PACKAGE_DIR, run the bundled model with ONNX Runtime CPU, remove them.
.DESCRIPTION
    Called by the hub's windows_clean_gpu_receipt.py, which binds the result to the package bytes; it proves
    nothing about a GPU.
#>
[CmdletBinding()]
param()

. (Join-Path $PSScriptRoot 'Initialize-EntryScript.ps1')
$dir = $env:GPU_PACKAGE_DIR
if (-not $dir -or -not (Test-Path -LiteralPath $dir -PathType Container)) { throw 'GPU_PACKAGE_DIR names no directory' }
Import-BuildModule 'WindowsGpuBuild.Common'
$provider = (Get-WindowsInstallerIdentity -Vendor $env:GPU_VENDOR -IdentityName (Get-PubspecMsixIdentityName -RepoRoot (Get-EntryRepoRoot))).Provider
$env:KATAGLYPHIS_ORT_DEVICE = 'cpu'
& (Join-Path $PSScriptRoot 'Test-OmniAccelerANTInstallers.ps1') -Msi (Join-Path $dir '*.msi') -Msix (Join-Path $dir '*.msix') -Arch x64 -OrtProvider $provider -CheckOnnx
exit $LASTEXITCODE
