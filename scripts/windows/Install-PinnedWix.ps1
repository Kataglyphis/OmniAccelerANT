#requires -Version 7.0
<#
.SYNOPSIS
    Installs the WiX that the hub pins for its image on a Windows runner, and names it in WIX for the job's next steps.
.PARAMETER Destination
    The folder for the tool, which holds no WiX yet.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Destination
)

. (Join-Path $PSScriptRoot 'Initialize-EntryScript.ps1')
Import-BuildModule 'WindowsScripts.Shared'
$PSNativeCommandUseErrorActionPreference = $true

$version = Get-ANTfrastructurePin -Name 'WIX_VERSION'
$uiVersion = Get-ANTfrastructurePin -Name 'WIX_UI_EXT_VERSION'
# Each major has an EULA of its own, and accepting one is the owner's decision (third_party/ANTfrastructure/docs/decisions.md).
if ($version -notmatch '^7\.') { throw "WiX $version needs the owner's decision on its EULA; only wix7's was accepted." }

dotnet tool install --tool-path $Destination wix --version $version
$wix = Join-Path $Destination 'wix'
& $wix eula accept wix7
& $wix extension add --global "WixToolset.UI.wixext/$uiVersion"
if ($env:GITHUB_ENV) { Add-Content -LiteralPath $env:GITHUB_ENV -Value "WIX=$Destination" }
