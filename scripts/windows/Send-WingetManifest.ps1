#Requires -Version 7.0
<#
.SYNOPSIS
    Sends the manifests that New-WingetManifest.ps1 wrote to winget-pkgs, one pull request per program.
.DESCRIPTION
    Needs GH_TOKEN with the public_repo scope: docs/source/windows-builds.md § winget. Running it again sends nothing twice.
.PARAMETER ManifestRoot
    The -Destination of New-WingetManifest.ps1.
.PARAMETER DryRun
    Reads the files and prints what would be sent, without a login.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^\d+\.\d+\.\d+$')][string]$Version,
    [Parameter(Mandatory)][string]$ManifestRoot,
    [switch]$DryRun
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Resolve-BuildModule.ps1')
Import-BuildModule @('WindowsWinget.Common')

if (-not $DryRun -and -not $env:GH_TOKEN) { throw 'GH_TOKEN is empty: the winget environment has no WINGET_TOKEN, or this branch may not use it' }
foreach ($program in Get-WingetProgram) {
    if ($DryRun) {
        $request = Get-WingetSubmission -ManifestRoot $ManifestRoot -Name $program.Name -Version $Version
        Write-Host "Would send '$($request.Title)' with $($request.Files.path -join ', ')"
    } else {
        Write-Host "$($program.Name): $(Send-WingetManifest -ManifestRoot $ManifestRoot -Name $program.Name -Version $Version)"
    }
}
