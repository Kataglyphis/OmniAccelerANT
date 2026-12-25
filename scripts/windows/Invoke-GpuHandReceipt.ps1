#requires -Version 7.0
<#
.SYNOPSIS
    One hand GPU run on this machine: fetch a run's Windows GPU installers, profile them on the GPU and file the
    gpu-model-inference receipt release.yml's promotion needs.
.DESCRIPTION
    Run from a checkout at the run's commit, on the machine with that vendor's GPU. Downloads the installer
    artifact by ID and checks its digest, then the hub's windows_clean_gpu_receipt.py checks the producer
    receipt, runs Test-GpuPackageProfile.ps1 (MSI and MSIX payloads, CPU and GPU, detector parity and provider
    profiles, the webcam test pattern and a GenAI decode on the GPU), re-checks the bytes and writes the receipt
    and evidence\results.json. Unless -NoSubmit it files both through gpu-receipt.yml. The MSI is expanded with msiexec /a, which may run its custom actions: only trusted runs.
.PARAMETER RunId
    The release.yml (or windows-gpu-candidates.yml with verify-gpu) run whose installers to check.
.PARAMETER DirectMLIndex
    AMD only: the DXGI adapter index of the card.
.PARAMETER Selection
    The candidate upload's selection (release.yml: all).
.PARAMETER Scope
    The candidate upload's caller scope (release.yml: default).
.PARAMETER Work
    A new directory; its evidence\ keeps the profiles. Default: %LOCALAPPDATA%\omni-gpu-receipts\RUN-ATTEMPT-windows-VENDOR.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^[1-9][0-9]{0,19}$')][string]$RunId,
    [Parameter(Mandatory)][ValidateSet('nvidia', 'amd')][string]$Vendor,
    [ValidatePattern('^(0|[1-9][0-9]{0,9})$')][string]$DirectMLIndex = '0',
    [ValidatePattern('^[a-z0-9-]{1,32}$')][string]$Selection = 'all',
    [ValidatePattern('^[a-z][a-z0-9-]{0,31}$')][string]$Scope = 'default',
    [string]$Work = '',
    [ValidatePattern('^[A-Za-z0-9_-]+/[A-Za-z0-9_.-]+$')][string]$Repository = 'Kataglyphis/OmniAccelerANT',
    [switch]$NoSubmit
)

. (Join-Path $PSScriptRoot 'Initialize-EntryScript.ps1')
$PSNativeCommandUseErrorActionPreference = $true
$repo = Get-EntryRepoRoot
$shared = Join-Path $repo 'third_party/ANTfrastructure/shared/python'

function Get-RunIdentity {
    $run = gh api "repos/$Repository/actions/runs/$RunId" | ConvertFrom-Json
    $sha = [string]$run.head_sha
    if ($sha -cnotmatch '^[0-9a-f]{40}$') { throw "Cannot read run $RunId" }
    $head = git -C $repo rev-parse HEAD
    $dirty = git -C $repo status --porcelain
    if ($head -cne $sha -or $dirty) {
        throw "Check out $sha first: git checkout --detach $sha; git submodule update --init --checkout third_party/ANTfrastructure third_party/OxidANT"
    }
    return [pscustomobject]@{ Sha = $sha; Attempt = [string]$run.run_attempt }
}

function Resolve-ProducerFiles([string]$Receipt, $Artifact, $Run) {
    $output = Join-Path ([IO.Path]::GetDirectoryName($Receipt)) 'resolved.out'
    $saved = @{}
    $vars = @{ GITHUB_REPOSITORY = $Repository; GITHUB_SHA = $Run.Sha; GITHUB_RUN_ID = $RunId; GITHUB_RUN_ATTEMPT = $Run.Attempt; GITHUB_OUTPUT = $output }
    foreach ($name in $vars.Keys) { $saved[$name] = [Environment]::GetEnvironmentVariable($name); [Environment]::SetEnvironmentVariable($name, $vars[$name]) }
    try {
        python -I (Join-Path $shared 'resolve_gpu_producer_receipt.py') $Receipt --platform windows --vendor $Vendor --arch x64 `
            --artifact-id $Artifact.Id --artifact-digest $Artifact.Digest --package-layout installers
    } finally {
        # An unset variable is $null here, which SetEnvironmentVariable would turn into an empty one for the next python.
        foreach ($name in $saved.Keys) { [Environment]::SetEnvironmentVariable($name, $(if ($null -eq $saved[$name]) { [NullString]::Value } else { $saved[$name] })) }
    }
    $lines = @(Get-Content -LiteralPath $output)
    $start = [array]::IndexOf($lines, 'files<<GPU_PACKAGE_FILES')
    $end = [array]::IndexOf($lines, 'GPU_PACKAGE_FILES')
    if ($start -lt 0 -or $end -le $start + 1) { throw 'The producer receipt names no packages' }
    return @($lines[($start + 1)..($end - 1)])
}

function Save-Archive($Artifact, [string]$Path) {
    $token = gh auth token
    # Invoke-WebRequest drops the token on the redirect to the signed blob URL.
    Invoke-WebRequest -Uri "https://api.github.com/repos/$Repository/actions/artifacts/$($Artifact.Id)/zip" -OutFile $Path `
        -Headers @{ Authorization = "Bearer $token"; Accept = 'application/vnd.github+json' }
    $hash = (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
    if ("sha256:$hash" -cne $Artifact.Digest) { throw 'The downloaded archive does not match the artifact digest' }
}

function Invoke-ProfileReceipt([string]$Root, [string]$Archive, [string[]]$Files, $Artifact, $Run) {
    $null = New-Item -ItemType Directory -Path (Join-Path $Root 'work'), (Join-Path $Root 'evidence')
    $env:OMNI_DIRECTML_INDEX = $DirectMLIndex
    $fileArgs = @($Files | ForEach-Object { '--file'; $_ })
    python -I (Join-Path $shared 'windows_clean_gpu_receipt.py') --archive $Archive --work (Join-Path $Root 'work') `
        --receipt (Join-Path $Root 'receipt.json') --producer-receipt (Join-Path $Root 'producer/producer-receipt.json') `
        --script (Join-Path $PSScriptRoot 'Test-GpuPackageProfile.ps1') --pwsh (Get-Command pwsh).Source `
        --check gpu-model-inference --evidence-dir (Join-Path $Root 'evidence') `
        --max-uncompressed-bytes 4294967296 --max-compression-ratio 1000 --floor 2147483648 --cushion 2147483648 --timeout 3600 `
        --repository $Repository --revision $Run.Sha --run-id $RunId --run-attempt $Run.Attempt --artifact-id $Artifact.Id `
        --artifact-digest $Artifact.Digest --platform windows --arch x64 --vendor $Vendor @fileArgs
}

$run = Get-RunIdentity
$id = "$Selection-$Scope-attempt-$($run.Attempt)"
$root = if ($Work) { $Work } else { Join-Path $env:LOCALAPPDATA "omni-gpu-receipts\$RunId-$($run.Attempt)-windows-$Vendor" }
if (Test-Path -LiteralPath $root) { throw "$root exists; pass a new -Work" }
$root = (New-Item -ItemType Directory -Path $root).FullName
$artifact = & (Join-Path $PSScriptRoot 'Get-GpuRunArtifact.ps1') -Repository $Repository -RunId $RunId -Sha $run.Sha `
    -Name "unverified-omni-windows-x64-$Vendor-installers-$id" -Token (gh auth token)
gh run download $RunId -R $Repository -n "unverified-omni-producer-$Vendor-windows-x64-$id" -D (Join-Path $root 'producer')
$files = Resolve-ProducerFiles (Join-Path $root 'producer/producer-receipt.json') $artifact $run
$archive = Join-Path $root 'candidate.zip'
Save-Archive $artifact $archive
Invoke-ProfileReceipt $root $archive $files $artifact $run
$receipt = Join-Path $root 'receipt.json'
$results = Join-Path $root 'evidence/results.json'
python -I (Join-Path $repo 'scripts/linux/check-gpu-hand-receipt.py') $receipt --tuple "windows-$Vendor-x64" --run-id $RunId --repository $Repository `
    --results $results
if ($NoSubmit) {
    Write-Host "Receipt (not filed): $receipt; evidence in $root\evidence"
    exit 0
}
gh workflow run gpu-receipt.yml -R $Repository --ref develop -f "run-id=$RunId" -f "tuple=windows-$Vendor-x64" -f "receipt=$(Get-Content -Raw -LiteralPath $receipt)" `
    -f "results=$(Get-Content -Raw -LiteralPath $results)"
Write-Host "Filed $receipt for run $RunId; evidence stays in $root\evidence"
