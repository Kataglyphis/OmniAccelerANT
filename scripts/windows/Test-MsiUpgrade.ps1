#requires -Version 7.0
<#
.SYNOPSIS
    Upgrades an installed release to -Msi, refuses the way back, and checks that one entry stays and then nothing; as admin, on a throwaway Windows.
.DESCRIPTION
    Works for every MSI of this repo, since both .wxs name their folder, shortcuts and registry key after the product.
    Each check prints PASS or FAIL; the exit code is the number of failures. Copies of -Msi with other product codes stand
    in for a second build of its version and for the next version, so the checks also mean something while -Msi still has
    the released version. It starts no program: Test-OmniAccelerANTInstallers.ps1 and Test-ObservANTWindows.ps1 do that.
.PARAMETER Msi
    The MSI to test; a wildcard naming exactly one file works too.
.PARAMETER PreviousMsi
    A released MSI of the same product; without it the latest release's is downloaded and checked against SHA256SUMS.
#>
param(
    [Parameter(Mandatory)][string]$Msi,
    [string]$PreviousMsi = ''
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
. (Join-Path $PSScriptRoot 'Resolve-BuildModule.ps1')
Import-BuildModule 'WindowsSmokeTest.Common'
Import-BuildModule @('WindowsMsiLicense.Common', 'WindowsPackageInstall.Common', 'WindowsInstallerCheck.Common', 'WindowsMsiUpgrade.Common')
if (-not (Test-ThrowawaySystem)) { throw 'This check installs and removes software: run it elevated, in a container or on a hosted runner' }
Initialize-SmokeTestRun

$Msi = Resolve-OneFile $Msi 'Msi' 'MSI'
$product = Get-MsiProperty -Path $Msi -Name ProductName
$version = Get-MsiProperty -Path $Msi -Name ProductVersion
$work = Join-Path $env:TEMP "msi-upgrade-$PID"
$null = New-Item -ItemType Directory -Force -Path $work
$log = Join-Path $work 'msiexec.log'

if ($PreviousMsi) { $PreviousMsi = Resolve-OneFile $PreviousMsi 'PreviousMsi' 'MSI' }
else { $PreviousMsi = (Get-ReleasedAsset -Name (Split-Path -Leaf $Msi).Replace($version, '{version}') -Destination (Join-Path $work 'released')).Path }
$released = [version](Get-MsiProperty -Path $PreviousMsi -Name ProductVersion)
if ($released -gt $version) { throw "the released $product $released is newer than $version, so nothing here is an upgrade" }

$rebuilt = Join-Path $work 'rebuilt.msi'
$next = Join-Path $work 'next.msi'
$nextVersion = '{0}.{1}.{2}' -f ([version]$version).Major, ([version]$version).Minor, (([version]$version).Build + 1)
New-MsiStandIn -Path $Msi -Destination $rebuilt
New-MsiStandIn -Path $Msi -Destination $next -Version $nextVersion

# The one entry must be the MSI's own: its version and its product code.
function Assert-OnlyEntry([string]$Name, [string]$Path) {
    $want = '{0} {1}' -f (Get-MsiProperty -Path $Path -Name ProductVersion), (Get-MsiProperty -Path $Path -Name ProductCode)
    $entries = @(Get-InstalledProduct -Name $product | ForEach-Object { "$($_.Version) $($_.Code)" })
    Write-Host "      installed: $($entries -join ', ')"
    Assert-Test -Name $Name { $entries.Count -eq 1 -and $entries[0] -eq $want }
}

function Assert-Upgrade([string]$Name, [string]$Path) {
    Assert-Test -Name "msiexec installs $Name" { Invoke-Msiexec -ArgumentList '/i', "`"$Path`"" -Log $log; $true }
    Assert-OnlyEntry "$Name is the only $product in Apps and features" $Path
}

function Assert-Refused([string]$Name, [string]$Path) {
    Assert-Test -Name "$Name is refused with the downgrade message" {
        $exit = (Start-Process "$env:SystemRoot\System32\msiexec.exe" -ArgumentList '/i', "`"$Path`"", '/qn', '/norestart', '/l*v', "`"$log`"" -Wait -PassThru).ExitCode
        Write-Host "      msiexec exited $exit"
        $exit -eq 1603 -and (Select-String -LiteralPath $log -SimpleMatch "A newer version of $product is already installed." -Quiet)
    }
}

Write-Host "=== $product $released -> $version -> $nextVersion ==="
$before = @(Get-InstallTrace -Product $product)
if ($before) { Write-Host "      there already: $($before -join ', ')" }
Assert-Test -Name "this Windows has no $product yet" { $before.Count -eq 0 -and @(Get-InstalledProduct -Name $product).Count -eq 0 }
Assert-Upgrade "the released $released" $PreviousMsi
Assert-Upgrade "this build's $version over it" $Msi
Assert-Upgrade "another build of $version" $rebuilt
Assert-Upgrade "the next version $nextVersion" $next
Assert-Refused "this build's $version" $Msi
Assert-Refused "the released $released" $PreviousMsi
Assert-OnlyEntry "$nextVersion stays the only $product" $next
$trace = @(Get-InstallTrace -Product $product)
Assert-Test -Name 'its folder, Start menu folder and registry key are there' { $trace.Count -ge 3 }

# By product code, as Apps and features removes it, when the MSI file is long gone.
Assert-Test -Name 'msiexec removes it' { Invoke-Msiexec -ArgumentList '/x', (Get-MsiProperty -Path $next -Name ProductCode) -Log $log; $true }
$left = @(Get-InstallTrace -Product $product) + @(Get-InstalledProduct -Name $product | ForEach-Object { "entry $($_.Version)" })
if ($left) { Write-Host "      left: $($left -join ', ')" }
Assert-Test -Name 'no folder, shortcut, registry key, firewall rule or entry is left' { $left.Count -eq 0 }

$failed = (Get-SmokeTestSummary).Failed
Write-Host "$failed check(s) failed"
if ($failed -gt 0 -and (Test-Path -LiteralPath $log)) { Get-Content -LiteralPath $log -Tail 30 | ForEach-Object { Write-Host $_ } }
Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
exit $failed
