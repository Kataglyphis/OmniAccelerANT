#Requires -Version 7.0
<#
.SYNOPSIS
    Writes the winget manifests of a published release for both programs, one folder per program, and checks them with winget.
.DESCRIPTION
    Downloads each program's x64 and arm64 MSI and compares it with the release's SHA256SUMS. The product and upgrade codes
    come from the MSI itself. winget-pkgs takes one program per pull request: docs/source/windows-builds.md § winget.
.PARAMETER Version
    The release without its v, such as 2.3.0.
.PARAMETER Destination
    A new folder: manifests/k/Kataglyphis/<program>/<version> as in winget-pkgs, and the downloads beside it.
.PARAMETER MsiDirectory
    Reads the MSIs from here instead of downloading them, to try the script before a release.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^\d+\.\d+\.\d+$')][string]$Version,
    [Parameter(Mandatory)][string]$Destination,
    [string]$MsiDirectory
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Resolve-BuildModule.ps1')
Import-BuildModule @('WindowsScripts.Shared', 'WindowsMsiLicense.Common', 'WindowsMsiUpgrade.Common', 'WindowsWinget.Common')

if (Test-Path -LiteralPath $Destination) { throw "$Destination exists; name a new folder" }
$release = "https://github.com/Kataglyphis/OmniAccelerANT/releases/download/v$Version"
$downloads = (New-Item -ItemType Directory -Force -Path (Join-Path $Destination 'downloads')).FullName
if (-not $MsiDirectory) { Invoke-DownloadWithRetry -Url "$release/SHA256SUMS" -DestinationPath (Join-Path $downloads 'SHA256SUMS') }

foreach ($program in Get-WingetProgram) {
    $installers = foreach ($arch in 'x64', 'arm64') {
        $name = "$($program.File)-$Version-windows-$arch.msi"
        if ($MsiDirectory) { $msi = (Get-ChildItem -LiteralPath $MsiDirectory -Recurse -Filter $name | Select-Object -First 1).FullName }
        else {
            $msi = Join-Path $downloads $name
            $sum = Get-ReleaseChecksum -Path (Join-Path $downloads 'SHA256SUMS') -Name $name
            Invoke-DownloadWithRetry -Url "$release/$name" -DestinationPath $msi -ExpectedSha256 $sum
        }
        if (-not $msi) { throw "$name is not in $MsiDirectory" }
        $found = Get-MsiProperty -Path $msi -Name ProductVersion
        if ($found -ne $Version) { throw "$name holds version $found" }
        [pscustomobject]@{
            Arch = $arch; Url = "$release/$name"; Sha256 = (Get-FileHash -LiteralPath $msi -Algorithm SHA256).Hash
            ProductCode = Get-MsiProperty -Path $msi -Name ProductCode; UpgradeCode = Get-MsiProperty -Path $msi -Name UpgradeCode
            ProductName = Get-MsiProperty -Path $msi -Name ProductName
        }
    }
    $folder = Join-Path $Destination "manifests/k/Kataglyphis/$($program.Name)/$Version"
    $null = New-Item -ItemType Directory -Force -Path $folder
    $texts = ConvertTo-WingetManifest -Program $program -Version $Version -Installers $installers
    foreach ($file in $texts.Keys) { [IO.File]::WriteAllText((Join-Path $folder $file), $texts[$file]) }
    & winget validate --manifest $folder --disable-interactivity
    if ($LASTEXITCODE) { throw "winget refuses the manifests in $folder" }
}
