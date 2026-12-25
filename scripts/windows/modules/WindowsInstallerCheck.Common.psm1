#requires -Version 7.0
# What the app and ObservANT installer checks share; callers import WindowsSmokeTest.Common and the hub's MSIX reader first.

Set-StrictMode -Version Latest

function Resolve-OneFile {
    # A wildcard argument must select exactly one file, because the check would otherwise grade an arbitrary build.
    param([Parameter(Mandatory)][string] $Pattern, [Parameter(Mandatory)][string] $What, [string] $Noun = 'file')
    $found = @(Get-ChildItem -Path $Pattern -File)
    if ($found.Count -ne 1) { throw "-$What must name exactly one $Noun; $Pattern matches $($found.Count)" }
    return $found[0].FullName
}

function Get-CheckedMsixView {
    <#
    .SYNOPSIS
        Asserts the MSIX's signer and the -testcert.cer beside it, then returns its manifest, entries, foundation namespace table and Identity node.
    #>
    param([Parameter(Mandatory)][string] $Path, [Parameter(Mandatory)][string] $Publisher)
    $signer = (Get-AuthenticodeSignature -LiteralPath $Path).SignerCertificate
    Assert-Test -Name "it is signed by $Publisher" { $signer.Subject -eq $Publisher }
    $cer = $Path -replace '\.msix$', '-testcert.cer'
    if (Test-Path -LiteralPath $cer) {
        # A user trusts this file to install the package, so it must be the signer's.
        Assert-Test -Name 'the -testcert.cer beside it is its signer' { (Get-PfxCertificate -FilePath $cer).Thumbprint -eq $signer.Thumbprint }
    }
    $facts = Get-MsixArchiveInfo -Path $Path
    $ns = [System.Xml.XmlNamespaceManager]::new($facts.Manifest.NameTable)
    $ns.AddNamespace('m', 'http://schemas.microsoft.com/appx/manifest/foundation/windows10')
    return [pscustomobject]@{
        Manifest = $facts.Manifest
        Entries  = $facts.Entries
        Ns       = $ns
        Identity = $facts.Manifest.SelectSingleNode('/m:Package/m:Identity', $ns)
    }
}

function Assert-MsiSigner {
    <#
    .SYNOPSIS
        Asserts that the MSI carries the lasting certificate's intact signature when the -testcert.cer beside it is that certificate; another build's MSI is unsigned.
    #>
    param([Parameter(Mandatory)][string] $Path, [string] $Pinned = (Join-Path $PSScriptRoot '..\installer\release-certificate.cer'))
    $cer = $Path -replace '\.msi$', '-testcert.cer'
    $expected = (Get-PfxCertificate -FilePath $Pinned).Thumbprint
    if (-not (Test-Path -LiteralPath $cer) -or (Get-PfxCertificate -FilePath $cer).Thumbprint -ne $expected) {
        Write-Host '      a build without the lasting certificate: its MSI has no signature to check'
        return
    }
    $signature = Get-AuthenticodeSignature -LiteralPath $Path
    # A root nobody has trusted yet reads as UnknownError; a changed file reads as HashMismatch.
    Assert-Test -Name 'the MSI carries the lasting certificate and is unchanged' {
        $signature.SignerCertificate.Thumbprint -eq $expected -and [string]$signature.Status -in 'Valid', 'UnknownError', 'NotTrusted'
    }
}

function Assert-MsixIdentity {
    # GetAttribute: unambiguous where an attribute shares its name with an XmlNode property.
    param([Parameter(Mandatory)] $Identity, [Parameter(Mandatory)][string] $Label, [Parameter(Mandatory)][hashtable] $Expected)
    Assert-Test -Name $Label { @($Expected.Keys | Where-Object { $Identity.GetAttribute($_) -ne $Expected[$_] }).Count -eq 0 }
}

function Assert-Healthz {
    # Prints the body so a failing run shows what the service answered; returns it for further checks.
    param([Parameter(Mandatory)][string] $Label)
    $health = Wait-Healthz
    Write-Host "      healthz: $health"
    Assert-Test -Name $Label { $health -match '"ok":true' }
    return $health
}

# Microsoft's own Store packages (its publisher ID 8wekyb3d8bbwe): a desktop's Media Foundation codecs, such as HEVC and VP9.
$microsoftStore = '^' + [regex]::Escape("$env:ProgramFiles\WindowsApps\") + 'Microsoft\.[^\\]+_8wekyb3d8bbwe\\'

function Select-ForeignModule {
    # Loaded files outside every given root and outside Microsoft's Store packages.
    param([Parameter(Mandatory)] $Process, [Parameter(Mandatory)][string[]] $Root)
    @($Process.Modules | ForEach-Object FileName | Where-Object {
            $file = $_
            @($Root | Where-Object { $file.StartsWith($_, [StringComparison]::OrdinalIgnoreCase) }).Count -eq 0 -and
            $file -notmatch $microsoftStore
        })
}

function Wait-Healthz {
    <#
    .SYNOPSIS
        The service's /healthz body on :8080 once it says ok, else its last answer after 40 s, or $null without one.
    #>
    $body = $null
    $deadline = (Get-Date).AddSeconds(40)
    do {
        $answer = try { (Invoke-WebRequest -UseBasicParsing -TimeoutSec 2 http://127.0.0.1:8080/healthz).Content } catch { $null }
        if ($answer) { $body = $answer }
        # The page answers a moment before the camera's first frame, with ok false.
        if ($answer -match '"ok":true') { return $answer }
        Start-Sleep -Milliseconds 500
    } until ((Get-Date) -gt $deadline)
    return $body
}

Export-ModuleMember -Function Select-ForeignModule, Resolve-OneFile, Get-CheckedMsixView, Assert-MsiSigner, Assert-MsixIdentity, Assert-Healthz, Wait-Healthz
