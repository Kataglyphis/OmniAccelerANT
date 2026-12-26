#Requires -Version 7.0
Set-StrictMode -Version Latest

$script:Schema = '1.12.0'

function Get-WingetProgram {
    <#
    .SYNOPSIS
        The programs winget installs, with the texts its catalogue shows; the CPU packages only, since each GPU package needs its vendor's card.
    #>
    [pscustomobject]@{
        Name = 'OmniAccelerANT'; File = 'omni-accelerant'; Moniker = 'omniaccelerant'
        Short = 'Detect objects in a camera picture and run AI models on your own computer'
        ShortDe = 'Objekte im Kamerabild erkennen und KI-Modelle auf dem eigenen Rechner ausführen'
        Long = 'OmniAccelerANT draws a labelled box around every person, animal and thing its detection model finds in your camera picture or in a photo. It also chats with a language model on this computer and sets up ObservANT cameras. No picture leaves your computer.'
        Tags = 'ai', 'camera', 'llm', 'object-detection', 'onnx', 'webrtc'
    }
    [pscustomobject]@{
        Name = 'ObservANT'; File = 'omni-observant'; Moniker = 'observant'
        Short = 'A camera service that finds cats, people and things and shows the live picture in the browser'
        ShortDe = 'Ein Kameradienst, der Katzen, Menschen und Dinge findet und das Livebild im Browser zeigt'
        Long = 'ObservANT watches a webcam or a network camera, draws a box around what it finds and keeps a list of the visits. Its page opens in any browser on the home network. The detection runs on this computer, without a cloud service.'
        Tags = 'ai', 'camera', 'cat', 'object-detection', 'surveillance', 'webrtc'
    }
}

function Get-ReleaseChecksum {
    <#
    .SYNOPSIS
        The SHA-256 that a release's SHA256SUMS lists for exactly one -Name.
    #>
    param([Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][string]$Name)
    $rows = @(Get-Content -LiteralPath $Path | Where-Object { $_ -match '^([0-9a-fA-F]{64}) [ *](.+)$' -and $Matches[2] -ceq $Name })
    if ($rows.Count -ne 1) { throw "SHA256SUMS lists $Name $($rows.Count) times" }
    return $rows[0].Substring(0, 64)
}

function ConvertTo-WingetManifest {
    <#
    .SYNOPSIS
        The manifest files of one program as a map from file name to text.
    .PARAMETER Installers
        One object per architecture: Arch, Url, Sha256, ProductCode, UpgradeCode, ProductName.
    #>
    param([Parameter(Mandatory)]$Program, [Parameter(Mandatory)][string]$Version, [Parameter(Mandatory)][object[]]$Installers)
    $id = "Kataglyphis.$($Program.Name)"
    $repository = 'https://github.com/Kataglyphis/OmniAccelerANT'
    $head = { param($Kind) "# yaml-language-server: `$schema=https://aka.ms/winget-manifest.$Kind.$($script:Schema).schema.json`n`nPackageIdentifier: $id`nPackageVersion: $Version" }
    $tail = { param($Kind) "ManifestType: $Kind`nManifestVersion: $($script:Schema)`n" }
    $rows = foreach ($installer in $Installers) {
        @(
            "- Architecture: $($installer.Arch)", "  InstallerUrl: $($installer.Url)", "  InstallerSha256: $($installer.Sha256.ToUpperInvariant())"
            "  ProductCode: '$($installer.ProductCode)'", '  AppsAndFeaturesEntries:', "  - DisplayName: $($installer.ProductName)"
            "    UpgradeCode: '$($installer.UpgradeCode)'"
        ) -join "`n"
    }
    return [ordered]@{
        "$id.yaml" = (& $head 'version'), 'DefaultLocale: en-US', (& $tail 'version') -join "`n"
        "$id.installer.yaml" = (& $head 'installer'), "Platform:`n- Windows.Desktop", 'InstallerType: wix', 'Scope: machine', 'UpgradeBehavior: install', "Installers:`n$($rows -join "`n")", (& $tail 'installer') -join "`n"
        "$id.locale.en-US.yaml" = @(
            (& $head 'defaultLocale'), 'PackageLocale: en-US', 'Publisher: Kataglyphis', 'PublisherUrl: https://github.com/Kataglyphis'
            "PublisherSupportUrl: $repository/issues", "PackageName: $($Program.Name)", "PackageUrl: $repository", 'License: MIT'
            "LicenseUrl: $repository/blob/v$Version/LICENSE", "ShortDescription: $($Program.Short)", "Description: $($Program.Long)"
            "Moniker: $($Program.Moniker)", "Tags:`n$(($Program.Tags | ForEach-Object { "- $_" }) -join "`n")"
            "ReleaseNotesUrl: $repository/releases/tag/v$Version", (& $tail 'defaultLocale')
        ) -join "`n"
        "$id.locale.de-DE.yaml" = (& $head 'locale'), 'PackageLocale: de-DE', "ShortDescription: $($Program.ShortDe)", (& $tail 'locale') -join "`n"
    }
}

Export-ModuleMember -Function Get-WingetProgram, Get-ReleaseChecksum, ConvertTo-WingetManifest
