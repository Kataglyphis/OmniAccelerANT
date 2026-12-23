#requires -Version 7.0
# An MSI and a signed MSIX from an app folder and their licence checks, for Package-OmniAccelerANT.ps1 and Package-ObservANT.ps1; the callers import WindowsMsix.Common, WindowsMsix.Signing, WindowsCrossBundle.Common and the licence modules.

Set-StrictMode -Version Latest

function New-AppInstallerPlan {
    <#
    .SYNOPSIS
        What one app's packages share: the folder they pack, their arch, output and scratch paths, and the folder's licence texts. Fails when the folder lacks the project's or a third party's.
    .PARAMETER OutBase
        The installers' path without extension: the MSI lands at OutBase.msi, the MSIX at OutBase.msix.
    .PARAMETER Notice
        Flutter's NOTICES as a path in the app folder, such as 'data/flutter_assets/NOTICES.Z'.
    #>
    param(
        [Parameter(Mandatory)][string]$AppDir,
        [Parameter(Mandatory)][ValidateSet('x64', 'arm64')][string]$Arch,
        [Parameter(Mandatory)][string]$OutBase,
        [Parameter(Mandatory)][string]$WorkDir,
        [Parameter(Mandatory)][string]$RepoRoot,
        [Parameter(Mandatory)][string]$Notice
    )
    # Out-Host: the verifier's PASS line must not join the plan.
    Assert-AppFolderLicense -Path $AppDir -RepoRoot $RepoRoot -Notice $Notice | Out-Host
    return [pscustomobject]@{
        AppDir = $AppDir; Arch = $Arch; WorkDir = $WorkDir; Msi = "$OutBase.msi"; Msix = "$OutBase.msix"
        Fragment = Join-Path $WorkDir 'msi-payload-files.wxs'; Text = Get-LicenseTextTable -Root $AppDir
    }
}

function New-AppMsi {
    <#
    .SYNOPSIS
        The plan's MSI through the hub's Invoke-MsiPackage: -ExeName is the .wxs's own file, every other file of the app folder a payload component.
    .PARAMETER WixVariables
        Further preprocessor values the .wxs reads, such as the variant's UpgradeCode.
    #>
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)]$Plan,
        [Parameter(Mandatory)][string]$ExeName,
        [Parameter(Mandatory)][string]$WxsFile,
        [Parameter(Mandatory)][string]$ProductName,
        [Parameter(Mandatory)][string]$Version,
        [string[]]$Extensions = @('WixToolset.UI.wixext'),
        [string]$LicenseFile = (Join-Path $PSScriptRoot '..\installer\License.rtf'),
        [hashtable]$WixVariables = @{}
    )
    $appDir = $Plan.AppDir
    $exe = Join-Path $appDir $ExeName
    if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { throw "no $ExeName in $appDir" }
    $payloadFiles = @(Get-ChildItem -LiteralPath $appDir -Recurse -File | Where-Object FullName -ne $exe | ForEach-Object {
            $sub = [IO.Path]::GetRelativePath($appDir, $_.DirectoryName)
            [pscustomobject]@{ Source = $_.FullName; Subdirectory = $(if ($sub -eq '.') { '' } else { $sub }) }
        })
    Invoke-MsiPackage -Context $Context -WxsFile $WxsFile -LicenseFile $LicenseFile -ProductName $ProductName -Manufacturer 'Kataglyphis' `
        -ExeSource $exe -Version $Version -OutFile $Plan.Msi -Arch $Plan.Arch -PayloadFiles $payloadFiles -FragmentPath $Plan.Fragment `
        -Extensions $Extensions -WixVariables $WixVariables | Out-Null
    Write-Host "wrote $($Plan.Msi) ($([math]::Round((Get-Item -LiteralPath $Plan.Msi).Length / 1MB)) MB, $($payloadFiles.Count + 1) files)"
}

function New-AppMsix {
    <#
    .SYNOPSIS
        The plan's MSIX, signed with -Pfx or else a throwaway test certificate whose .cer lands beside it; throws unless -Publisher signed it.
    .PARAMETER Version
        Four fields, as an MSIX version must have.
    .PARAMETER TokenMap
        Further __TOKEN__ values the manifest template reads, such as the variant's identity name.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '', Justification = 'a throwaway password for the per-build test certificate')]
    param(
        [Parameter(Mandatory)]$Context,
        [Parameter(Mandatory)]$Plan,
        [Parameter(Mandatory)][string]$ManifestTemplate,
        [Parameter(Mandatory)][string]$LogoPath,
        [Parameter(Mandatory)][ValidatePattern('^\d+\.\d+\.\d+\.\d+$')][string]$Version,
        [string]$Publisher = 'CN=Kataglyphis',
        [string]$Pfx = '',
        [hashtable]$TokenMap = @{}
    )
    $outFile = $Plan.Msix
    $signing = Join-Path $Plan.WorkDir 'msix-signing'
    $stage = Join-Path $Plan.WorkDir 'msix-stage'
    Initialize-BuildDirectory -Path @($signing, $stage) -Empty
    $passwordBefore = $env:MSIX_PFX_PASSWORD
    try {
        if ($Pfx) {
            Copy-Item -LiteralPath $Pfx -Destination $signing
        } else {
            $env:MSIX_PFX_PASSWORD = [Guid]::NewGuid().ToString('N')
            $null = New-TestSigningCertificate -Subject $Publisher -PfxPath (Join-Path $signing 'test.pfx') `
                -CerPath ($outFile -replace '\.msix$', '-testcert.cer') -Password (ConvertTo-SecureString $env:MSIX_PFX_PASSWORD -AsPlainText -Force)
        }
        Invoke-MsixPackage -Context $Context -StagingDir $stage -ManifestTemplatePath $ManifestTemplate `
            -TokenMap ($TokenMap + @{ '__PUBLISHER__' = $Publisher; '__VERSION__' = $Version; '__ARCH__' = $Plan.Arch }) `
            -ResourcesDir $Plan.AppDir -LogoPath $LogoPath -OutputPath $outFile -SigningRoot $signing `
            -RequireSignature -SignerSubject $Publisher | Out-Null
    } finally {
        $env:MSIX_PFX_PASSWORD = $passwordBefore
        Remove-Item -LiteralPath $signing -Recurse -Force -ErrorAction SilentlyContinue
    }
    Write-Host "wrote $outFile ($([math]::Round((Get-Item -LiteralPath $outFile).Length / 1MB)) MB), signed by $Publisher"
}

function Assert-AppInstallerLicense {
    <#
    .SYNOPSIS
        Fails unless a finished MSI, MSIX or ZIP carries every licence text of the app folder, and the Visual C++ runtime's when it ships that.
    .PARAMETER Prefix
        The folder a ZIP holds the app in, such as 'omni-observant/'.
    #>
    param([Parameter(Mandatory)]$Plan, [Parameter(Mandatory)][string]$Path, [string]$Prefix = '')
    Assert-PackageMsvcRuntimeNotice -Path $Path -RedistText (Join-Path $Plan.AppDir 'licenses/msvc-runtime/Redist.txt')
    Assert-PackageLicenses -Path $Path -Text $Plan.Text -Prefix $Prefix -MsiRoot 'APPLICATIONFOLDER'
}

Export-ModuleMember -Function New-AppInstallerPlan, New-AppMsi, New-AppMsix, Assert-AppInstallerLicense
