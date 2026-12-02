#requires -Version 7.0
<#
.SYNOPSIS
    Installs the OmniAccelerANT MSI and MSIX the way a user does, starts each, and removes each; on the runner, as admin.
.DESCRIPTION
    Each check prints PASS or FAIL; the exit code is the number of failures. The MSI's app starts through
    Test-LaunchSmoke.ps1 from Program Files without any PATH help, as the Start menu shortcut starts it, so every DLL it
    loads at start must sit beside it or in Windows. The MSIX is read for its signature, identity and architecture,
    installed once its test certificate is trusted, started through its app entry and removed again.
.PARAMETER Msi
    The omni-accelerant-<version>-windows-<arch>.msi; a wildcard naming exactly one file works too.
.PARAMETER Msix
    The matching .msix; its -testcert.cer must sit beside it unless -Publisher's certificate is trusted already.
.PARAMETER Arch
    x64 or arm64: the machine every installed binary must be built for.
.PARAMETER OrtProvider
    The package's variant, as Package-OmniAccelerANT.ps1 took it: it names the product, folder and identities to expect.
.PARAMETER CheckOnnx
    Also run each installed executable's ONNX Runtime CPU model check directly. This is separate from MSIX app-entry
    activation and does not prove GPU execution.
.PARAMETER DetectImage
    With -CheckOnnx: a photo with two cats that each installed app's --detect-check must pass, while a blank image
    must fail it (Test-OnnxSelfCheck.ps1).
.PARAMETER TextModel
    With -CheckOnnx: the hub's tiny GenAI model, which each installed app's --text-check must decode.
#>
param(
    [Parameter(Mandatory)][string]$Msi,
    [Parameter(Mandatory)][string]$Msix,
    [Parameter(Mandatory)][ValidateSet('x64', 'arm64')][string]$Arch,
    [ValidateSet('cpu', 'cuda', 'directml')][string]$OrtProvider = 'cpu',
    [string]$Publisher = 'CN=Kataglyphis',
    [ValidateRange(1, 600)][int]$Seconds = 20,
    [switch]$CheckOnnx,
    [string]$DetectImage = '',
    [string]$TextModel = ''
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
. (Join-Path $PSScriptRoot 'Resolve-BuildModule.ps1')
Import-BuildModule @('WindowsTargetArch.Common', 'WindowsSmokeTest.Common')
Import-BuildModule @('WindowsInstallerCheck.Common', 'WindowsGpuBuild.Common')
Initialize-SmokeTestRun
$identity = Get-WindowsInstallerIdentity -Provider $OrtProvider -IdentityName (Get-PubspecMsixIdentityName -RepoRoot (Join-Path $PSScriptRoot '..\..'))
$product = $identity.ProductName
$exeName = 'omni_accelerant.exe'
$identityName = $identity.MsixName
$prefix = Join-Path $env:ProgramFiles $product
$machine = Get-PeMachineType -Arch $Arch
$modelFiles = @(& (Join-Path $PSScriptRoot 'Get-DetectorModelFile.ps1'))

$Msi = Resolve-OneFile $Msi 'Msi'
$Msix = Resolve-OneFile $Msix 'Msix'
$launch = Join-Path $PSScriptRoot 'Test-LaunchSmoke.ps1'
$selfCheck = Join-Path $PSScriptRoot 'Test-OnnxSelfCheck.ps1'

Write-Host "=== the MSI: $Msi ==="
Assert-Test -Name "it is $product with UpgradeCode $($identity.UpgradeCode)" {
    $read = { param($name) @(Get-MsiRow -Path $Msi -Query "SELECT ``Value`` FROM ``Property`` WHERE ``Property`` = '$name'" | ForEach-Object { $_ }) -join '|' }
    (& $read 'ProductName') -ceq $product -and (& $read 'UpgradeCode') -eq "{$($identity.UpgradeCode)}"
}
$log = Join-Path $env:TEMP "omni-accelerant-msi-$PID.log"
$p = Install-MsiSilently -Msi $Msi -LogPath $log
Assert-Test -Name "it installs into $prefix, oxidant.dll beside the exe and no bin\" {
    (Test-Path -LiteralPath (Join-Path $prefix $exeName)) -and (Test-Path -LiteralPath (Join-Path $prefix 'oxidant.dll')) -and
    -not (Test-Path -LiteralPath (Join-Path $prefix 'bin'))
}
Assert-Test -Name ('the exe, the plugin and oxidant.dll are {0} binaries (0x{1:X4})' -f $Arch, $machine) {
    @($exeName, 'kataglyphis_native_inference_plugin.dll', 'oxidant.dll' | Where-Object { (Get-PeFileMachine -Path (Join-Path $prefix $_)) -ne $machine }).Count -eq 0
}
Assert-Test -Name 'the Start menu shortcut exists' {
    Test-Path -LiteralPath (Join-Path $env:ProgramData "Microsoft\Windows\Start Menu\Programs\$product\$product.lnk")
}
Assert-Test -Name 'the installed MSI contains the model and its notices' {
    @($modelFiles | Where-Object { -not (Test-Path -LiteralPath (Join-Path $prefix "resources\models\$_") -PathType Leaf) }).Count -eq 0
}
Assert-Test -Name "the installed app starts from Program Files without PATH help and is alive after $Seconds s" {
    & $launch -AppDir $prefix -Seconds $Seconds -OrtStamp | ForEach-Object { Write-Host "      $_" }
    $true
}
if ($CheckOnnx) {
    Assert-Test -Name 'the installed MSI runs the bundled model on ONNX Runtime CPU' {
        & $selfCheck -AppDir $prefix -DetectImage $DetectImage -TextModel $TextModel
        $true
    }
}
$u = Uninstall-MsiSilently -Msi $Msi
Assert-Test -Name 'msiexec removes it silently, and the exe with it' { $u.ExitCode -eq 0 -and -not (Test-Path -LiteralPath (Join-Path $prefix $exeName)) }
if ($p.ExitCode -ne 0 -and (Test-Path -LiteralPath $log)) { Get-Content -LiteralPath $log -Tail 40 | ForEach-Object { Write-Host "      $_" } }

Write-Host "=== the MSIX: $Msix ==="
$view = Get-CheckedMsixView -Path $Msix -Publisher $Publisher
$entries = $view.Entries
Assert-MsixIdentity -Identity $view.Identity -Label "its identity is $identityName for $Arch, published by $Publisher" `
    -Expected @{ Name = $identityName; ProcessorArchitecture = $Arch; Publisher = $Publisher }
Assert-Test -Name 'it carries the exe and oxidant.dll side by side' { $entries -contains $exeName -and $entries -contains 'oxidant.dll' }
Assert-Test -Name 'the MSIX contains the model and its notices' {
    @($modelFiles | Where-Object { $entries -cnotcontains "resources/models/$_" }).Count -eq 0
}

$cer = $Msix -replace '\.msix$', '-testcert.cer'
$trusted = $null
if (Test-Path -LiteralPath $cer) { $trusted = Import-Certificate -FilePath $cer -CertStoreLocation 'Cert:\LocalMachine\TrustedPeople' }
try {
    Assert-Test -Name 'Add-AppxPackage installs it' { Add-AppxPackage -Path $Msix; [bool](Get-AppxPackage -Name $identityName) }
    $installed = Get-AppxPackage -Name $identityName
    if ($installed) {
        Assert-Test -Name "it starts through its app entry and is alive after $Seconds s" {
            Get-Process -Name ([IO.Path]::GetFileNameWithoutExtension($exeName)) -ErrorAction SilentlyContinue | Stop-Process -Force
            Start-Process "shell:AppsFolder\$($installed.PackageFamilyName)!OmniAccelerANT"
            Start-Sleep -Seconds $Seconds
            $running = @(Get-Process -Name ([IO.Path]::GetFileNameWithoutExtension($exeName)) -ErrorAction SilentlyContinue |
                    Where-Object { $_.Path -and $_.Path.StartsWith($installed.InstallLocation, [StringComparison]::OrdinalIgnoreCase) })
            $running | Stop-Process -Force
            $running.Count -ge 1
        }
        if ($CheckOnnx) {
            Assert-Test -Name 'the installed MSIX runs the bundled model on ONNX Runtime CPU' {
                & $selfCheck -AppDir $installed.InstallLocation -DetectImage $DetectImage -TextModel $TextModel
                $true
            }
        }
        Remove-AppxPackage -Package $installed.PackageFullName
        Assert-Test -Name 'Remove-AppxPackage removes it' { -not (Get-AppxPackage -Name $identityName) }
    }
} finally {
    if ($trusted) { Remove-Item -LiteralPath "Cert:\LocalMachine\TrustedPeople\$($trusted.Thumbprint)" -ErrorAction SilentlyContinue }
}

$failed = (Get-SmokeTestSummary).Failed
Write-Host "$failed check(s) failed"
exit $failed
