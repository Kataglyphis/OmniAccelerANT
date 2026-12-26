#requires -Version 7.0
# Signs the app's and ObservANT's installers with the project's lasting certificate; the callers import WindowsScripts.Shared, WindowsMsix.Signing and WindowsAppFolder.Common.

Set-StrictMode -Version Latest

function Save-ReleaseSigningPfx {
    <#
    .SYNOPSIS
        Writes the lasting signing certificate from WINDOWS_SIGNING_PFX_BASE64 to -Path and returns whether there was one; throws unless it is the pinned release-certificate.cer.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '', Justification = 'the password comes from the environment')]
    param([Parameter(Mandatory)][string]$Path, [string]$Pinned = (Join-Path $PSScriptRoot '..\installer\release-certificate.cer'))
    if (-not $env:WINDOWS_SIGNING_PFX_BASE64) {
        # A release runs on main, and a throwaway certificate there would strand everyone who trusted the lasting one.
        if ($env:GITHUB_REF -eq 'refs/heads/main') { throw 'main must sign with the lasting certificate, but WINDOWS_SIGNING_PFX_BASE64 is empty' }
        return $false
    }
    [IO.File]::WriteAllBytes($Path, [Convert]::FromBase64String($env:WINDOWS_SIGNING_PFX_BASE64))
    $password = if ($env:MSIX_PFX_PASSWORD) { ConvertTo-SecureString $env:MSIX_PFX_PASSWORD -AsPlainText -Force } else { $null }
    $found = (Read-PfxCertificate -PfxPath $Path -SigningPassword $password).Thumbprint
    # Users trust the pinned file once; another signer would lock them out of the next update.
    $expected = (Get-PfxCertificate -FilePath $Pinned).Thumbprint
    if ($found -ne $expected) { throw "WINDOWS_SIGNING_PFX_BASE64 holds certificate $found, but release-certificate.cer is $expected" }
    return $true
}

function Add-ReleaseMsiSignature {
    <#
    .SYNOPSIS
        Signs the plan's MSI when WINDOWS_SIGNING_PFX_BASE64 holds the lasting certificate, and says so when it stays unsigned.
    #>
    param([Parameter(Mandatory)]$Context, [Parameter(Mandatory)]$Plan)
    $signing = Join-Path $Plan.WorkDir 'release-signing'
    Initialize-BuildDirectory -Path @($signing) -Empty
    try {
        $pfx = Join-Path $signing 'release.pfx'
        if (Save-ReleaseSigningPfx -Path $pfx) { $null = Invoke-AuthenticodeSign -Context $Context -Path $Plan.Msi -PfxPath $pfx -Verify Signer -Require }
        else { Write-Warning "$($Plan.Msi) is unsigned: this build has no WINDOWS_SIGNING_PFX_BASE64" }
    } finally {
        Remove-Item -LiteralPath $signing -Recurse -Force -ErrorAction SilentlyContinue
    }
}

function New-ReleaseMsix {
    <#
    .SYNOPSIS
        The hub's New-AppMsix, signed with -Pfx, or else the lasting certificate, whose .cer lands beside it, or else the hub's throwaway one.
    .PARAMETER Msix
        New-AppMsix's other arguments.
    #>
    param([Parameter(Mandatory)]$Context, [Parameter(Mandatory)]$Plan, [Parameter(Mandatory)][hashtable]$Msix, [string]$Pfx = '')
    $signing = Join-Path $Plan.WorkDir 'release-signing'
    Initialize-BuildDirectory -Path @($signing) -Empty
    try {
        $release = Join-Path $signing 'release.pfx'
        $lasting = -not $Pfx -and (Save-ReleaseSigningPfx -Path $release)
        New-AppMsix -Context $Context -Plan $Plan @Msix -Pfx ($lasting ? $release : $Pfx)
        if ($lasting) { Copy-Item -LiteralPath (Join-Path $PSScriptRoot '..\installer\release-certificate.cer') -Destination ($Plan.Msix -replace '\.msix$', '-testcert.cer') -Force }
    } finally {
        Remove-Item -LiteralPath $signing -Recurse -Force -ErrorAction SilentlyContinue
    }
}

Export-ModuleMember -Function Save-ReleaseSigningPfx, Add-ReleaseMsiSignature, New-ReleaseMsix
