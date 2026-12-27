#requires -Version 7.0
<#
.SYNOPSIS
    Installs the OmniAccelerANT MSI and MSIX the way a user does, starts each, and removes each; on the runner, as admin.
.DESCRIPTION
    Each check prints PASS or FAIL; the exit code is the number of failures. The MSI's app starts through
    Test-LaunchSmoke.ps1 from Program Files without any PATH help, as the Start menu shortcut starts it, so every DLL it
    loads at start must sit beside it or in Windows. The MSIX is read for its signature, identity and architecture,
    installed, started through its app entry and removed again; Assert-MsixInstall allows that on a hosted runner only.
.PARAMETER Msi
    The omni-accelerant-<version>-windows-<arch>.msi; a wildcard naming exactly one file works too.
.PARAMETER Msix
    The matching .msix; a -testcert.cer beside it must be its signer's.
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
Import-BuildModule @('WindowsMsiLicense.Common', 'WindowsPackageInstall.Common', 'WindowsInstallerCheck.Common', 'WindowsGpuBuild.Common')
Initialize-SmokeTestRun
$identity = Get-WindowsInstallerIdentity -Provider $OrtProvider -IdentityName (Get-PubspecMsixIdentityName -RepoRoot (Join-Path $PSScriptRoot '..\..'))
$product = $identity.ProductName
$exeName = 'omni_accelerant.exe'
$identityName = $identity.MsixName
$prefix = Join-Path $env:ProgramFiles $product
$machine = Get-PeMachineType -Arch $Arch
$modelFiles = @(& (Join-Path $PSScriptRoot 'Get-DetectorModelFile.ps1'))
# What a Snapdragon needs beside ONNX Runtime for its NPU, and Qualcomm's own licence.
$npuFiles = @(if ($Arch -eq 'arm64') { 'onnxruntime_providers_qnn.dll', 'QnnHtp.dll', 'QnnHtpV73Stub.dll', 'libQnnHtpV73Skel.so', 'libqnnhtpv73.cat', 'DirectML.dll', 'licenses/qairt/LICENSE.pdf' })

$Msi = Resolve-OneFile $Msi 'Msi'
$Msix = Resolve-OneFile $Msix 'Msix'
$launch = Join-Path $PSScriptRoot 'Test-LaunchSmoke.ps1'
$selfCheck = Join-Path $PSScriptRoot 'Test-OnnxSelfCheck.ps1'

Write-Host "=== the MSI: $Msi ==="
Assert-Test -Name "it is $product with UpgradeCode $($identity.UpgradeCode)" {
    $read = { param($name) @(Get-MsiRow -Path $Msi -Query "SELECT ``Value`` FROM ``Property`` WHERE ``Property`` = '$name'" | ForEach-Object { $_ }) -join '|' }
    (& $read 'ProductName') -ceq $product -and (& $read 'UpgradeCode') -eq "{$($identity.UpgradeCode)}"
}
Assert-MsiSigner -Path $Msi
$log = Join-Path $env:TEMP "omni-accelerant-msi-$PID.log"
Assert-Test -Name 'msiexec installs it silently' { Invoke-Msiexec -ArgumentList '/i', "`"$Msi`"" -Log $log; $true }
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
if ($npuFiles) {
    Assert-Test -Name 'the installed MSI contains what a Snapdragon needs' {
        @($npuFiles | Where-Object { -not (Test-Path -LiteralPath (Join-Path $prefix $_) -PathType Leaf) }).Count -eq 0
    }
}
Assert-Test -Name "the installed app starts from Program Files without PATH help and is alive after $Seconds s" {
    & $launch -AppDir $prefix -Seconds $Seconds -OrtStamp | ForEach-Object { Write-Host "      $_" }
    $true
}
if ($CheckOnnx) {
    Assert-Test -Name 'the installed MSI runs the bundled model on ONNX Runtime CPU' {
        & $selfCheck -AppDir $prefix -OrtProvider $OrtProvider -DetectImage $DetectImage -TextModel $TextModel
        $true
    }
}
Assert-Test -Name 'msiexec removes it silently, and the exe with it' {
    Invoke-Msiexec -ArgumentList '/x', "`"$Msi`"" -Log $log
    -not (Test-Path -LiteralPath (Join-Path $prefix $exeName))
}

Write-Host "=== the MSIX: $Msix ==="
$view = Get-CheckedMsixView -Path $Msix -Publisher $Publisher
$entries = $view.Entries
Assert-MsixIdentity -Identity $view.Identity -Label "its identity is $identityName for $Arch, published by $Publisher" `
    -Expected @{ Name = $identityName; ProcessorArchitecture = $Arch; Publisher = $Publisher }
Assert-Test -Name 'it carries the exe and oxidant.dll side by side' { $entries -contains $exeName -and $entries -contains 'oxidant.dll' }
Assert-Test -Name 'the MSIX contains the model and its notices' {
    @($modelFiles | Where-Object { $entries -cnotcontains "resources/models/$_" }).Count -eq 0
}
if ($npuFiles) {
    Assert-Test -Name 'the MSIX contains what a Snapdragon needs' { @($npuFiles | Where-Object { $entries -cnotcontains $_ }).Count -eq 0 }
}

Assert-Test -Name 'Windows installs it, and removes it again' {
    Assert-MsixInstall -Msix $Msix -Check {
        param($installed)
        Assert-Test -Name "it starts through its app entry and is alive after $Seconds s" {
            Get-Process -Name ([IO.Path]::GetFileNameWithoutExtension($exeName)) -ErrorAction SilentlyContinue | Stop-Process -Force
            Start-Process "shell:AppsFolder\$((Get-AppxPackage -Name $identityName).PackageFamilyName)!OmniAccelerANT"
            Start-Sleep -Seconds $Seconds
            $running = @(Get-Process -Name ([IO.Path]::GetFileNameWithoutExtension($exeName)) -ErrorAction SilentlyContinue |
                    Where-Object { $_.Path -and $_.Path.StartsWith($installed, [StringComparison]::OrdinalIgnoreCase) })
            $running | Stop-Process -Force
            $running.Count -ge 1
        }
        if ($CheckOnnx) {
            Assert-Test -Name 'the installed MSIX runs the bundled model on ONNX Runtime CPU' {
                & $selfCheck -AppDir $installed -OrtProvider $OrtProvider -DetectImage $DetectImage -TextModel $TextModel
                $true
            }
        }
    }
    $true
}

$failed = (Get-SmokeTestSummary).Failed
Write-Host "$failed check(s) failed"
exit $failed
