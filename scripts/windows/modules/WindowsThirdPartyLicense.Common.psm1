#requires -Version 7.0

# Wraps scripts/licenses for the Windows packagers; the package verdicts are the hub's WindowsMsiLicense.Common.

Set-StrictMode -Version Latest

function Get-ThirdPartyLicenseAsset {
    <#
    .SYNOPSIS
        The shipped inventory files, repo-relative with forward slashes.
    #>
    param([Parameter(Mandatory)][string] $RepoRoot, [string] $PythonPath = 'python')
    $assets = @(& $PythonPath (Join-Path $RepoRoot 'scripts/licenses/generate-third-party-licenses.py') --list-assets)
    if ($LASTEXITCODE -ne 0 -or $assets.Count -eq 0) { throw 'the third-party license inventory lists no assets' }
    return $assets
}

function Assert-ImageLicenseVersion {
    <#
    .SYNOPSIS
        Fails unless the license list names the source of the versions that this image holds; only for the image that builds the package.
    #>
    param([Parameter(Mandatory)][string] $RepoRoot, [string] $PythonPath = 'python')
    $said = @(& $PythonPath (Join-Path $RepoRoot 'scripts/licenses/generate-third-party-licenses.py') --check-image 2>&1 | ForEach-Object { "$_" })
    if ($LASTEXITCODE -ne 0) { throw "the third-party license list does not fit this image: $($said -join '; ')" }
    return $said
}

function Assert-NativeLicenseCoverage {
    <#
    .SYNOPSIS
        Fails when a native file under Path has no component in scripts/licenses/native-components.json.
    #>
    param([Parameter(Mandatory)][string] $Path, [Parameter(Mandatory)][string] $RepoRoot, [string] $PythonPath = 'python')
    & $PythonPath (Join-Path $RepoRoot 'scripts/licenses/check-native-coverage.py') --platform windows $Path
    if ($LASTEXITCODE -ne 0) { throw "a native file in $Path has no third-party license entry" }
}

function Assert-AppFolderLicense {
    <#
    .SYNOPSIS
        Fails unless an app folder has the project LICENSE in Flutter's NOTICES and every inventory file beside it.
    .PARAMETER Notice
        NOTICES as a path in the app folder.
    #>
    param([Parameter(Mandatory)][string] $Path, [Parameter(Mandatory)][string] $RepoRoot, [Parameter(Mandatory)][string] $Notice)
    $texts = [ordered]@{ $Notice = Join-Path $RepoRoot 'LICENSE' }
    $folder = $Notice.Substring(0, $Notice.LastIndexOf('/') + 1)
    foreach ($asset in Get-ThirdPartyLicenseAsset -RepoRoot $RepoRoot) { $texts["$folder$asset"] = Join-Path $RepoRoot $asset }
    Assert-PackageLicenses -Path $Path -Text $texts
}

Export-ModuleMember -Function Get-ThirdPartyLicenseAsset, Assert-ImageLicenseVersion, Assert-NativeLicenseCoverage, Assert-AppFolderLicense
