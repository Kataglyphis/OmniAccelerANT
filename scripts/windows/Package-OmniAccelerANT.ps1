#requires -Version 7.0
<#
.SYNOPSIS
    Packages the OmniAccelerANT runner as an MSI and a signed MSIX, for x64 or arm64.
.DESCRIPTION
    The runner folder is the app as it ships: omni_accelerant.exe with oxidant.dll, the VC++ runtime, the
    chain ONNX Runtime, the GStreamer subset and data\ beside it. The MSI installs it per machine under Program Files
    with a Start menu shortcut; the MSIX carries msix_config's identity_name and msix_version. A GPU variant gets its own
    MSI UpgradeCode, product name and MSIX identity (Get-WindowsInstallerIdentity), so it installs beside the CPU one.
    WINDOWS_SIGNING_PFX_BASE64 (password in MSIX_PFX_PASSWORD) signs both; without it the MSI stays unsigned and a
    throwaway certificate signs the MSIX. Needs WiX 7 (in $env:WIX or on PATH), CMake and the Windows SDK's makeappx and
    signtool; Test-OmniAccelerANTInstallers.ps1 checks both.
.PARAMETER AppDir
    The runner folder: x64's runner\<preset>, arm64's build\windows\arm64\runner\Release.
.PARAMETER Arch
    x64 or arm64, the architecture of the runner's binaries.
.PARAMETER OutDir
    Where omni-accelerant-<version>-windows-<arch>.msi, .msix and -testcert.cer land; default: out\.
    GPU candidates require -OrtProvider and are written under an unverified candidate directory.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$AppDir,
    [Parameter(Mandatory)][ValidateSet('x64', 'arm64')][string]$Arch,
    [string]$OutDir = '',
    [string]$MsixPfx = '',
    [string]$MsixPublisher = 'CN=Kataglyphis',
    [ValidateSet('cpu', 'cuda', 'directml')][string]$OrtProvider = 'cpu'
)
. (Join-Path $PSScriptRoot 'Initialize-EntryScript.ps1')
$repoRoot = Get-EntryRepoRoot
Import-BuildModule @('WindowsBuild.Common', 'WindowsMsix.Common', 'WindowsMsix.Signing', 'WindowsCrossBundle.Common',
    'WindowsMsiLicense.Common', 'WindowsMsvcRuntimeNotice.Common', 'WindowsAppFolder.Common', 'WindowsOrtProvenance.Common',
    'WindowsOrtPayload.Common', 'WindowsOrtLicense.Common', 'WindowsOrtRunner.Common', 'WindowsGpuBuild.Common', 'WindowsThirdPartyLicense.Common',
    'WindowsPeHardening.Common', 'WindowsReleaseSigning.Common')

# The GPU runtime and app bytes both installers must carry unchanged from the proven runner.
function Get-GpuPackageFile {
    param([Parameter(Mandatory)][string]$RunnerDir, [Parameter(Mandatory)][string]$Provider)
    $files = @('omni_accelerant.exe', 'oxidant.dll', 'kataglyphis_native_inference_plugin.dll', 'onnxruntime.dll', 'onnxruntime_providers_shared.dll', 'ort-chain-stamp.json')
    $files += @(& (Join-Path $PSScriptRoot 'Get-DetectorModelFile.ps1') | ForEach-Object { "resources/models/$_" })
    if ($Provider -eq 'cuda') { $files += 'onnxruntime_providers_cuda.dll', 'onnxruntime-genai-cuda.dll' }
    # The amd64 chain's DNNL provider, its oneDNN runtime and the OpenMP runtime that imports.
    foreach ($optional in 'DirectML.dll', 'onnxruntime-genai.dll', 'onnxruntime_providers_dnnl.dll', 'dnnl.dll', 'vcomp140.dll') {
        if (Test-Path -LiteralPath (Join-Path $RunnerDir $optional) -PathType Leaf) { $files += $optional }
    }
    return $files
}

$AppDir = (Resolve-Path -LiteralPath $AppDir).Path
if (-not (Test-Path -LiteralPath (Join-Path $AppDir 'omni_accelerant.exe') -PathType Leaf)) { throw "no omni_accelerant.exe in $AppDir" }
& (Join-Path $PSScriptRoot 'Stage-DetectorModel.ps1') -WorkspaceDir $repoRoot -RunnerDir $AppDir -VerifyOnly
Assert-WindowsInstallerCandidate -RunnerDir $AppDir -Provider $OrtProvider -Arch $Arch
Assert-PeHardening -Path (Join-Path $AppDir 'omni_accelerant.exe'), (Join-Path $AppDir 'kataglyphis_native_inference_plugin.dll')
# A runner from before 9f4438e kept a native DLL in bin\, where the loader never looks.
if (Test-Path -LiteralPath (Join-Path $AppDir 'bin') -PathType Container) { throw "$AppDir has a bin\ folder; rebuild it, no installer may ship that layout" }
$version = Get-PackageVersion -WorkspacePath $repoRoot -VersionFile 'pubspec.yaml' -Components 3 -Required
$pubspec = Get-Content -LiteralPath (Join-Path $repoRoot 'pubspec.yaml') -Raw
if ($pubspec -notmatch '(?m)^\s+msix_version:\s*(\d+\.\d+\.\d+\.\d+)') { throw 'pubspec.yaml names no msix_config.msix_version' }
$msixVersion = $Matches[1]
$identity = Get-WindowsInstallerIdentity -Provider $OrtProvider -IdentityName (Get-PubspecMsixIdentityName -RepoRoot $repoRoot)

if (-not $OutDir) { $OutDir = Join-Path $repoRoot 'out' }
$null = New-Item -ItemType Directory -Force -Path $OutDir
$outRoot = (Resolve-Path -LiteralPath $OutDir).Path
$gpuDestination = ''
if ($OrtProvider -ne 'cpu') {
    try { Import-Module (Resolve-BuildModule -Name 'WindowsPackageBinary.Common') -Global -DisableNameChecking -ErrorAction Stop }
    catch { throw "A GPU package needs ANTfrastructure's finished-package binary verifier. $($_.Exception.Message)" }
    & (Join-Path $PSScriptRoot 'Test-WindowsGpuCandidate.ps1') -RunnerDir $AppDir -Provider $OrtProvider
    $vendor = $identity.Vendor
    $gpuDestination = Join-Path $outRoot "unverified-omni-windows-x64-$vendor-installers"
    if (Test-Path -LiteralPath $gpuDestination) { throw "Refusing to overwrite $gpuDestination" }
    $outRoot = Join-Path $outRoot ".pending-omni-$vendor-$([guid]::NewGuid().ToString('N'))"
    $null = New-Item -ItemType Directory -Path $outRoot
}
$base = Join-Path $outRoot "omni-accelerant-$version-windows-$Arch"
$work = Join-Path ([IO.Path]::GetTempPath()) "omni-accelerant-installers-$Arch"
if ($OrtProvider -ne 'cpu') { $work = "$work-$OrtProvider-$([guid]::NewGuid().ToString('N'))" }
$null = New-Item -ItemType Directory -Force -Path $work
$context = New-BuildContext -Workspace $repoRoot -LogDir (Join-Path $OutDir 'logs')
$installer = Join-Path $PSScriptRoot 'installer'
# The host has no wheel store: the build matched the texts in the image and stamped them with the DLL.
$null = Resolve-RunnerOrtLicense -RunnerDir $AppDir
$gpuFiles = @{}
if ($OrtProvider -ne 'cpu') {
    foreach ($file in Get-GpuPackageFile -RunnerDir $AppDir -Provider $OrtProvider) { $gpuFiles[$file] = Join-Path $AppDir $file }
    $base = "$base-$vendor"
}
Assert-NativeLicenseCoverage -Path $AppDir -RepoRoot $repoRoot
Assert-AppFolderLicense -Path $AppDir -RepoRoot $repoRoot -Notice 'data/flutter_assets/NOTICES.Z'
$plan = New-AppInstallerPlan -AppDir $AppDir -Manufacturer 'Kataglyphis' -Arch $Arch -OutBase $base -WorkDir $work `
    -LicenseFile (Join-Path $repoRoot 'LICENSE')

# The ids are those of the first release: an upgrade carries the features its user chose over by them.
New-AppMsi -Context $context -Plan $plan -ExeName 'omni_accelerant.exe' -ProductName $identity.ProductName -Version $version -WixVariables @{
    UpgradeCode = $identity.UpgradeCode; FeatureId = 'OmniAccelerANT'; ShortcutId = 'StartMenuOmniAccelerANT'
    HelpLink    = 'https://github.com/Kataglyphis/OmniAccelerANT'
    Description = 'OmniAccelerANT: camera inference on this machine, and the stream of an ObservANT camera on the network'
}
Add-ReleaseMsiSignature -Context $context -Plan $plan
Assert-AppInstallerLicense -Plan $plan -Path $plan.Msi
if ($gpuFiles.Count -gt 0) {
    Assert-PackagePayload -Path "$base.msi" -File $gpuFiles -MsiRoot APPLICATIONFOLDER -MsiRootName $identity.ProductName
    & (Join-Path $PSScriptRoot 'Stage-DetectorModel.ps1') -WorkspaceDir $repoRoot -RunnerDir $AppDir -VerifyOnly
    Assert-WindowsInstallerCandidate -RunnerDir $AppDir -Provider $OrtProvider -Arch $Arch
}
New-ReleaseMsix -Context $context -Plan $plan -Pfx $MsixPfx -Msix @{
    ManifestTemplate = Join-Path $installer 'AppxManifest.xml'; LogoPath = Join-Path $repoRoot 'web\icons\Icon-512.png'
    Version          = $msixVersion; Publisher = $MsixPublisher
    TokenMap         = @{ '__IDENTITY_NAME__' = $identity.MsixName; '__DISPLAY_NAME__' = $identity.ProductName }
}
Assert-AppInstallerLicense -Plan $plan -Path $plan.Msix
if ($gpuFiles.Count -gt 0) {
    Assert-PackagePayload -Path "$base.msix" -File $gpuFiles
    & (Join-Path $PSScriptRoot 'Stage-DetectorModel.ps1') -WorkspaceDir $repoRoot -RunnerDir $AppDir -VerifyOnly
    Assert-WindowsInstallerCandidate -RunnerDir $AppDir -Provider $OrtProvider -Arch $Arch
    Move-Item -LiteralPath $outRoot -Destination $gpuDestination
    Write-Host "Unverified GPU installer candidate: $gpuDestination"
}
