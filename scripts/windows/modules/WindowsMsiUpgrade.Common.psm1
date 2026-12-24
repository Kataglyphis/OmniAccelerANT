#requires -Version 7.0
# What Test-MsiUpgrade.ps1 needs beside the hub's modules: the latest release's MSI, stand-ins for other builds, and an install's traces; callers import WindowsMsiLicense.Common first.

Set-StrictMode -Version Latest

function Assert-ListedHash {
    <#
    .SYNOPSIS
        Throws unless the SHA256SUMS file -Sums lists -Path's name with -Path's own SHA-256.
    #>
    param([Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][string]$Sums)
    $name = Split-Path -Leaf $Path
    $listed = @(Get-Content -LiteralPath $Sums | Where-Object { $_ -match '^([0-9a-fA-F]{64}) [ *](.+)$' -and $Matches[2] -ceq $name })
    if ($listed.Count -ne 1) { throw "SHA256SUMS lists $name $($listed.Count) times" }
    $actual = (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
    if ($actual -ne $listed[0].Substring(0, 64)) { throw "$name has SHA-256 $actual, not the one SHA256SUMS lists" }
}

function Get-ReleasedAsset {
    <#
    .SYNOPSIS
        Downloads one file of the latest release, checked against its SHA256SUMS; returns the file's Path and the release's Version.
    .PARAMETER Name
        The asset's name with {version} in place of the version.
    .PARAMETER Fetch
        Test seam: called with a URL, and the file to write unless only the final URL is wanted, which it returns.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][string]$Destination,
        [string]$Repository = 'Kataglyphis/OmniAccelerANT',
        [scriptblock]$Fetch = {
            param($url, $outFile)
            $retry = @{ UseBasicParsing = $true; MaximumRetryCount = 4; RetryIntervalSec = 15 }
            if ($outFile) { Invoke-WebRequest @retry -Uri $url -OutFile $outFile }
            else { (Invoke-WebRequest @retry -Uri $url -Method Head).BaseResponse.RequestMessage.RequestUri.AbsoluteUri }
        }
    )
    $base = "https://github.com/$Repository/releases"
    # The redirect names the tag without the API and its rate limit, as omni-observant-update reads it.
    $latest = & $Fetch "$base/latest" ''
    if ($latest -notmatch '/tag/v(\d+\.\d+\.\d+)$') { throw "$base/latest leads to no release: $latest" }
    $version = $Matches[1]
    $null = New-Item -ItemType Directory -Force -Path $Destination
    $file = Join-Path $Destination $Name.Replace('{version}', $version)
    $sums = Join-Path $Destination 'SHA256SUMS'
    foreach ($target in $file, $sums) { $null = & $Fetch "$base/download/v$version/$(Split-Path -Leaf $target)" $target }
    Assert-ListedHash -Path $file -Sums $sums
    return [pscustomobject]@{ Path = $file; Version = $version }
}

function Get-MsiProperty {
    param([Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][string]$Name)
    $rows = @(Get-MsiRow -Path $Path -Query "SELECT ``Value`` FROM ``Property`` WHERE ``Property`` = '$Name'")
    if ($rows.Count -ne 1) { throw "$(Split-Path -Leaf $Path) has $($rows.Count) properties $Name" }
    return $rows[0][0]
}

# The statements that turn one build's tables into another's; the upgrade rows' versions are key columns, which no UPDATE may touch.
function Get-MsiStandInStatement([string]$Path, [string]$Version) {
    "UPDATE ``Property`` SET ``Value`` = '$([guid]::NewGuid().ToString('B').ToUpperInvariant())' WHERE ``Property`` = 'ProductCode'"
    if (-not $Version) { return }
    $current = Get-MsiProperty -Path $Path -Name ProductVersion
    "UPDATE ``Property`` SET ``Value`` = '$Version' WHERE ``Property`` = 'ProductVersion'"
    'DELETE FROM `Upgrade`'
    foreach ($row in Get-MsiRow -Path $Path -Query 'SELECT `UpgradeCode`, `VersionMin`, `VersionMax`, `Attributes`, `ActionProperty` FROM `Upgrade`') {
        $values = @($row | ForEach-Object { $_ -eq $current ? $Version : $_ })
        'INSERT INTO `Upgrade` (`UpgradeCode`, `VersionMin`, `VersionMax`, `Attributes`, `ActionProperty`) VALUES (''{0}'', ''{1}'', ''{2}'', {3}, ''{4}'')' -f $values
    }
}

function New-MsiStandIn {
    <#
    .SYNOPSIS
        Copies -Path to -Destination as another build of the same product: its own product and package code, and -Version when given.
    #>
    param([Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][string]$Destination, [string]$Version = '')
    $statements = @(Get-MsiStandInStatement -Path $Path -Version $Version)
    Copy-Item -LiteralPath $Path -Destination $Destination -Force
    $installer = New-Object -ComObject WindowsInstaller.Installer
    $database = $summary = $null
    try {
        $database = $installer.OpenDatabase($Destination, 1)
        foreach ($sql in $statements) {
            $view = $database.OpenView($sql)
            try { $null = $view.Execute(); $null = $view.Close() }
            finally { $null = [Runtime.InteropServices.Marshal]::FinalReleaseComObject($view) }
        }
        # Property 9 is the package code: Windows Installer takes a second MSI with a known one for the installed package.
        $summary = $database.SummaryInformation(1)
        $null = $summary.GetType().InvokeMember('Property', [Reflection.BindingFlags]::SetProperty, $null, $summary, @(9, [guid]::NewGuid().ToString('B').ToUpperInvariant()))
        $null = $summary.Persist()
        $null = $database.Commit()
    } finally {
        foreach ($com in $summary, $database, $installer) { if ($null -ne $com) { $null = [Runtime.InteropServices.Marshal]::FinalReleaseComObject($com) } }
    }
}

function Get-InstalledProduct {
    <#
    .SYNOPSIS
        The entries Apps and features shows under exactly -Name, each with Version and Code.
    #>
    param([Parameter(Mandatory)][string]$Name)
    $uninstall = 'Microsoft\Windows\CurrentVersion\Uninstall\*'
    Get-ItemProperty -Path "HKLM:\SOFTWARE\$uninstall", "HKLM:\SOFTWARE\WOW6432Node\$uninstall" -ErrorAction SilentlyContinue |
        Where-Object { $_.PSObject.Properties['DisplayName'] -and $_.DisplayName -ceq $Name } |
        ForEach-Object { [pscustomobject]@{ Version = $_.DisplayVersion; Code = $_.PSChildName } }
}

function Get-InstallTrace {
    <#
    .SYNOPSIS
        What an install of -Product has put on this machine: its folder, Start menu folder, Startup shortcut, registry key and firewall rules.
    #>
    param([Parameter(Mandatory)][string]$Product)
    $programs = Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs'
    foreach ($path in (Join-Path $env:ProgramFiles $Product), (Join-Path $programs $Product), (Join-Path $programs "StartUp\$Product.lnk"), "HKLM:\Software\Kataglyphis\$Product") {
        if (Test-Path -LiteralPath $path) { $path }
    }
    # A container has no firewall service, and the MSI then adds no rule.
    if ((Get-Service MpsSvc -ErrorAction SilentlyContinue)?.Status -eq 'Running') {
        # Windows writes a "TCP Query User{...}" rule itself when a program first listens on a public network, and no uninstaller owns it.
        Get-NetFirewallRule -DisplayName $Product, "$Product (*" -ErrorAction SilentlyContinue | Where-Object { $_.Name -notmatch '^(TCP|UDP) Query User\{' } |
            ForEach-Object { "firewall rule $($_.DisplayName) [$($_.Name), $($_.Direction) $($_.Action), $($_.Profile)]" }
    }
}

Export-ModuleMember -Function Assert-ListedHash, Get-ReleasedAsset, Get-MsiProperty, New-MsiStandIn, Get-InstalledProduct, Get-InstallTrace
