#requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateSet('cuda', 'directml')][string] $Provider,
    [Parameter(Mandatory)][string] $RunnerDir
)

. (Join-Path $PSScriptRoot 'Initialize-EntryScript.ps1')
$workspace = Get-EntryRepoRoot
$runner = (Resolve-Path -LiteralPath $RunnerDir).Path
& (Join-Path $PSScriptRoot 'Stage-DetectorModel.ps1') -WorkspaceDir $workspace -RunnerDir $runner -VerifyOnly
Import-BuildModule @('WindowsTargetArch.Common', 'WindowsOrtProvenance.Common', 'WindowsOrtPayload.Common',
    'WindowsMsiLicense.Common', 'WindowsOrtRunner.Common', 'WindowsGpuBuild.Common', 'WindowsThirdPartyLicense.Common')
Assert-WindowsGpuDelivery -SourceDir $runner -DestinationDir $runner -Provider $Provider
$null = Assert-DirectoryTargetArch -Path $runner -Arch 'amd64' -MinCount 50 -Context 'Windows GPU candidate'
Assert-NativeLicenseCoverage -Path $runner -RepoRoot $workspace
Assert-AppFolderLicense -Path $runner -RepoRoot $workspace -Notice 'data/flutter_assets/NOTICES.Z'
Write-Host "Windows $Provider runner passed architecture, license and stamped ORT checks."
