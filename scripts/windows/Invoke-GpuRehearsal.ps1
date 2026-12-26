#requires -Version 7.0
<#
.SYNOPSIS
    Rehearse a run's GPU receipt on this machine: needs only this file, files nothing.
.DESCRIPTION
    Checks the tools, clones the repository at the run's commit into a new directory, picks the vendor's card with
    the most memory and runs that checkout's Invoke-GpuHandReceipt.ps1 with -NoSubmit. A log lands in the directory.
    On a host without a checkout, copy this file there and run it, for example over SSH.
.PARAMETER RunId
    The release.yml run, or a windows-gpu-candidates.yml run with verify-gpu.
.PARAMETER DirectMLIndex
    AMD only: the DXGI adapter index; default is the AMD card with the most memory.
.PARAMETER Selection
    The packages of a run that built only some: its gpu-tuple, for example amd-x64.
.PARAMETER Work
    A new directory. Default: %LOCALAPPDATA%\omni-gpu-rehearsals\RUN-VENDOR-TIME.
.PARAMETER CheckOnly
    Stop once the tools, the checkout and the card are found.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^[1-9][0-9]{0,19}$')][string]$RunId,
    [Parameter(Mandatory)][ValidateSet('nvidia', 'amd')][string]$Vendor,
    [ValidatePattern('^(|0|[1-9][0-9]{0,9})$')][string]$DirectMLIndex = '',
    [ValidatePattern('^[a-z0-9-]{1,32}$')][string]$Selection = 'all',
    [string]$Work = '',
    [ValidatePattern('^[A-Za-z0-9_-]+/[A-Za-z0-9_.-]+$')][string]$Repository = 'Kataglyphis/OmniAccelerANT',
    [switch]$CheckOnly
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

function Assert-RehearsalHost {
    $missing = @('git', 'gh', 'python', 'pwsh' | Where-Object { -not (Get-Command $_ -CommandType Application -ErrorAction Ignore) })
    if ($missing) { throw "Install first: $($missing -join ', ')" }
    try { $null = gh auth token 2>&1 } catch { throw 'Log in first: gh auth login' }
    $principal = [Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
    if (-not $CheckOnly -and -not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw 'Run this from an elevated pwsh: unpacking the MSI needs it.'
    }
}

function Initialize-RunCheckout([string]$Path) {
    $sha = [string](gh api "repos/$Repository/actions/runs/$RunId" --jq .head_sha)
    if ($sha -cnotmatch '^[0-9a-f]{40}$') { throw "Cannot read run $RunId" }
    git clone --quiet --no-checkout "https://github.com/$Repository.git" $Path
    # Long paths and LF, or a Windows checkout counts as changed and the receipt script refuses it.
    git -C $Path config core.longpaths true
    git -C $Path config core.autocrlf false
    git -C $Path checkout --quiet --detach $sha
    git -C $Path submodule --quiet update --init --checkout third_party/ANTfrastructure third_party/OxidANT
    Write-Host "Checkout: $sha"
}

function Select-DxgiAdapter([string]$Checkout) {
    # An AMD processor's own graphics is a second AMD adapter, so the first match can be the wrong one.
    $code = @'
import importlib.util, json, sys
spec = importlib.util.spec_from_file_location("dxgi", sys.argv[1])
dxgi = importlib.util.module_from_spec(spec)
spec.loader.exec_module(dxgi)
for index in range(16):
    try:
        desc = dxgi.describe_adapter(index)
    except OSError:
        break
    if desc.vendor == dxgi.VENDORS[sys.argv[2]] and not desc.flags & 2:
        print(json.dumps({"index": index, "name": desc.description, "vram": desc.vram}))
'@
    $probe = Join-Path $Checkout 'third_party/ANTfrastructure/windows/scripts/diagnostics/verify-dxgi-adapter.py'
    $cards = @($code | python -I - $probe $Vendor | ConvertFrom-Json)
    if (-not $cards) { throw "No $Vendor card found; is its driver installed?" }
    foreach ($card in $cards) { Write-Host ("Card {0}: {1}, {2:N1} GB" -f $card.index, $card.name, ($card.vram / 1GB)) }
    return [string]($cards | Sort-Object vram -Descending | Select-Object -First 1).index
}

Assert-RehearsalHost
$root = if ($Work) { $Work } else { Join-Path $env:LOCALAPPDATA "omni-gpu-rehearsals\$RunId-$Vendor-$(Get-Date -Format yyyyMMdd-HHmmss)" }
if (Test-Path -LiteralPath $root) { throw "$root exists; pass a new -Work" }
$root = (New-Item -ItemType Directory -Path $root).FullName
# The package check keeps 15.5 GB free and unpacks beside it; it reports a full disk only after minutes.
$free = ([IO.DriveInfo]::new([IO.Path]::GetPathRoot($root))).AvailableFreeSpace
if ($free -lt 20GB) { throw ("20 GB must be free on {0}, {1:N1} GB are" -f [IO.Path]::GetPathRoot($root), ($free / 1GB)) }
$checkout = Join-Path $root 'checkout'
Initialize-RunCheckout $checkout
$found = Select-DxgiAdapter $checkout
$index = if ($DirectMLIndex) { $DirectMLIndex } else { $found }
Write-Host "Using card $index"
if ($CheckOnly) {
    Write-Host "Ready: tools, checkout and card are fine. $root"
    exit 0
}
$log = Join-Path $root 'rehearsal.log'
$receipt = @('-RunId', $RunId, '-Vendor', $Vendor, '-Selection', $Selection, '-DirectMLIndex', $index, '-Repository', $Repository, '-Work', (Join-Path $root 'receipt'), '-NoSubmit')
$PSNativeCommandUseErrorActionPreference = $false
pwsh -NoProfile -File (Join-Path $checkout 'scripts/windows/Invoke-GpuHandReceipt.ps1') @receipt 2>&1 | Tee-Object -FilePath $log
$code = $LASTEXITCODE
Write-Host "$(if ($code) { "FAILED with exit code $code" } else { 'PASSED' }). Log: $log"
exit $code
