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
        Long = 'ObservANT watches a webcam, draws a box around what it finds and keeps a list of the visits. Its page opens in any browser on the home network. The detection runs on this computer, without a cloud service.'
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
    # winget-pkgs refuses a program with a camera without it (policy 1.5.1).
    $privacy = "PrivacyUrl: $repository/blob/develop/PRIVACY"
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
            "PublisherSupportUrl: $repository/issues", "$privacy.md", "PackageName: $($Program.Name)", "PackageUrl: $repository", 'License: MIT'
            "LicenseUrl: $repository/blob/v$Version/LICENSE", "ShortDescription: $($Program.Short)", "Description: $($Program.Long)"
            "Moniker: $($Program.Moniker)", "Tags:`n$(($Program.Tags | ForEach-Object { "- $_" }) -join "`n")"
            "ReleaseNotesUrl: $repository/releases/tag/v$Version", (& $tail 'defaultLocale')
        ) -join "`n"
        "$id.locale.de-DE.yaml" = (& $head 'locale'), 'PackageLocale: de-DE', "$privacy.de.md", "ShortDescription: $($Program.ShortDe)", (& $tail 'locale') -join "`n"
    }
}

function Assert-WingetManifest {
    <#
    .SYNOPSIS
        Lets winget validate a manifest folder and throws on an error or on a warning about its content.
    #>
    param([Parameter(Mandatory)][string]$Folder)
    $said = @(& winget validate --manifest $Folder --disable-interactivity)
    $code = $LASTEXITCODE
    $said | Write-Host
    # An older winget, as on GitHub's runners, warns about the header line of a newer schema.
    $known = 'The schema header URL does not match the expected pattern'
    $other = @($said | Where-Object { $_ -match '^Manifest Warning: ' -and $_ -notlike "*$known*" })
    $onlyHeader = $code -eq -1978335192 -and "$said" -like "*$known*" -and -not $other.Count
    if ($code -and -not $onlyHeader) { throw "winget refuses the manifests in $Folder (code $code)" }
    # GitHub ends a pwsh step with the last program's code, so an accepted warning must not stay behind.
    $global:LASTEXITCODE = 0
}

$script:Upstream = 'repos/microsoft/winget-pkgs'
$script:Fork = 'repos/Kataglyphis/winget-pkgs'

function Invoke-GithubApi {
    <#
    .SYNOPSIS
        One call of GitHub's API with the login in GH_TOKEN; -AllowMissing turns a 404 into nothing.
    #>
    param([Parameter(Mandatory)][string]$Path, [string]$Method = 'GET', $Body, [switch]$AllowMissing)
    $call = @('api', '--method', $Method, $Path)
    if ($Body) { $answer = ConvertTo-Json $Body -Depth 8 | & gh @call --input - 2>&1 } else { $answer = & gh @call 2>&1 }
    $failed = $LASTEXITCODE -ne 0
    $text = @($answer | Where-Object { $_ -isnot [Management.Automation.ErrorRecord] }) -join "`n"
    if (-not $failed) { return ConvertFrom-Json $text }
    $reason = @($answer | Where-Object { $_ -is [Management.Automation.ErrorRecord] }) -join ' '
    if ($AllowMissing -and $reason -match 'HTTP 404') { return }
    throw "GitHub refuses $Method ${Path}: $reason $text"
}

function Get-WingetSubmission {
    <#
    .SYNOPSIS
        What one program's pull request to winget-pkgs holds: branch, title, text and files.
    .PARAMETER ManifestRoot
        The folder New-WingetManifest.ps1 wrote, with manifests/ in it.
    #>
    param([Parameter(Mandatory)][string]$ManifestRoot, [Parameter(Mandatory)][string]$Name, [Parameter(Mandatory)][string]$Version, [switch]$NewPackage)
    $id = "Kataglyphis.$Name"
    $folder = "manifests/k/Kataglyphis/$Name/$Version"
    $files = @(Get-ChildItem -LiteralPath (Join-Path $ManifestRoot $folder) -File | Sort-Object Name | ForEach-Object {
            @{ path = "$folder/$($_.Name)"; contents = [Convert]::ToBase64String([IO.File]::ReadAllBytes($_.FullName)) }
        })
    if ($files.Count -ne 4) { throw "$folder holds $($files.Count) files instead of 4" }
    $release = "https://github.com/Kataglyphis/OmniAccelerANT/releases/tag/v$Version"
    return [pscustomobject]@{
        Branch = "$id-$Version"; Files = $files
        Title = $NewPackage ? "New package: $id version $Version" : "Update: $id to $Version"
        Text = "$id $Version, from the project's own [release]($release). The release job sent this request. It compared both MSIs with the release's ``SHA256SUMS`` and ran ``winget validate`` on the manifests. The MSIs are signed with the project's self-signed certificate."
    }
}

function Get-WingetForkBranch {
    <#
    .SYNOPSIS
        The commit at the tip of a branch of the fork; a new branch starts at the fork's master.
    #>
    param([Parameter(Mandatory)][string]$Branch)
    $found = Invoke-GithubApi -Path "$script:Fork/git/ref/heads/$Branch" -AllowMissing
    if ($found) { return $found.object.sha }
    # An old master is fine, and syncing it would need a token that may change workflows.
    $base = (Invoke-GithubApi -Path "$script:Fork/git/ref/heads/master").object.sha
    $null = Invoke-GithubApi -Method POST -Path "$script:Fork/git/refs" -Body @{ ref = "refs/heads/$Branch"; sha = $base }
    return $base
}

function Send-WingetManifest {
    <#
    .SYNOPSIS
        Opens one program's pull request to winget-pkgs and returns its address; a request sent before is only named.
    #>
    param([Parameter(Mandatory)][string]$ManifestRoot, [Parameter(Mandatory)][string]$Name, [Parameter(Mandatory)][string]$Version)
    $known = Invoke-GithubApi -Path "$script:Upstream/contents/manifests/k/Kataglyphis/$Name" -AllowMissing
    $request = Get-WingetSubmission -ManifestRoot $ManifestRoot -Name $Name -Version $Version -NewPackage:(-not $known)
    $sent = @(Invoke-GithubApi -Path "$script:Upstream/pulls?state=all&head=Kataglyphis:$($request.Branch)")
    if ($sent.Count) { return $sent[0].html_url }
    $tip = Get-WingetForkBranch -Branch $request.Branch
    $null = Invoke-GithubApi -Method POST -Path 'graphql' -Body @{
        query = 'mutation($input: CreateCommitOnBranchInput!) { createCommitOnBranch(input: $input) { commit { oid } } }'
        variables = @{ input = @{
                branch = @{ repositoryNameWithOwner = 'Kataglyphis/winget-pkgs'; branchName = $request.Branch }
                expectedHeadOid = $tip; message = @{ headline = $request.Title }; fileChanges = @{ additions = $request.Files }
            } }
    }
    return (Invoke-GithubApi -Method POST -Path "$script:Upstream/pulls" -Body @{
            title = $request.Title; body = $request.Text; head = "Kataglyphis:$($request.Branch)"; base = 'master'
        }).html_url
}

Export-ModuleMember -Function Get-WingetProgram, Get-ReleaseChecksum, ConvertTo-WingetManifest, Assert-WingetManifest, Get-WingetSubmission, Send-WingetManifest
