#requires -Version 7.0
[CmdletBinding()]
param()

. (Join-Path $PSScriptRoot 'Initialize-EntryScript.ps1')
$workspace = Get-EntryRepoRoot
Import-BuildModule @('WindowsOrtPayload.Common', 'WindowsOrtLicense.Common', 'WindowsOrtGpu.Common', 'WindowsPackageBinary.Common', 'WindowsGpuBuild.Common')
$null = Get-Command Assert-PackagePayload -ErrorAction Stop
foreach ($provider in 'cuda', 'directml') {
    Assert-WindowsGpuDependencies -Provider $provider -Workspace $workspace -OxidantDir (Join-Path $workspace 'third_party\OxidANT')
}
Write-Host 'Recorded dependencies support the Windows x64 GPU candidates.'
