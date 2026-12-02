#requires -Version 7.0

<#
.SYNOPSIS
  Drives integration_test/desktop_test.dart against the clang-cl app the container built with -FlutterTarget.

.DESCRIPTION
  `flutter test -d windows` would build the app itself with Flutter's MSVC default; every Windows build
  here is clang-cl. The container therefore builds the app with Build-Windows.ps1 -FlutterTarget
  integration_test/desktop_test.dart, and this script only drives it through `flutter drive
  --use-application-binary`, which builds nothing. Needs a host with a desktop (never the container)
  and the Flutter SDK at the image's version.

.PARAMETER AppDir
  The runner directory the integration build installed into, e.g.
  build/windows/x64/runner/x64-ClangCL-Windows-Debug, relative to the repository root or absolute.
.PARAMETER FlutterExe
  The Flutter launcher; defaults to `flutter` on PATH (the CI step clones the image's version).
.PARAMETER TextModels
  A directory for the text test's models: the hub's tiny GenAI model, written with the standard-library Python on
  PATH, and the root the app downloads SmolLM2-135M into from OxidANT's llm.lock; both named through its environment.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$AppDir,
    [string]$Target = 'integration_test/desktop_test.dart',
    [string]$Driver = 'test_driver/integration_test.dart',
    [string]$FlutterExe = 'flutter',
    [string]$TextModels = ''
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# The app's test log, not the driver's exit code: a failed setUpAll runs no test, yet `flutter drive` exits 0.
function Get-FlutterTestFailure {
    param([AllowEmptyCollection()][string[]]$Line)
    $text = @($Line) -join "`n"
    $failed = [regex]::Matches($text, '(?m)^\d+:\d+ \+\d+ -(\d+):')
    if ($failed.Count -gt 0) { return "the app's test log counts $($failed[$failed.Count - 1].Groups[1].Value) failure(s)" }
    if ($text -match '(?m)^\d+:\d+ \+\d+(?: ~\d+)?: Some tests failed\.') { return "the app's test log says some tests failed" }
    if ($text -notmatch '(?m)^\d+:\d+ \+[1-9]\d*(?: ~\d+)?: All tests passed!') { return "the app's test log passed no test" }
    return ''
}

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$appDirFull = (Resolve-Path -LiteralPath (Join-Path $repoRoot $AppDir)).Path
$exe = Join-Path $appDirFull 'omni_accelerant.exe'
if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) {
    throw "Integration app not found: $exe (build it with Build-Windows.ps1 -FlutterTarget $Target)"
}

Push-Location $repoRoot
try {
    if ($TextModels) {
        $null = New-Item -ItemType Directory -Force -Path $TextModels
        & python third_party/ANTfrastructure/linux/scripts/lib/tiny-genai-model.py --out (Join-Path $TextModels 'tiny')
        if ($LASTEXITCODE) { throw "tiny GenAI model generation exited $LASTEXITCODE" }
        # The app reads these at run time: it is built in the container, where the host's paths do not exist.
        $env:KATAGLYPHIS_TINY_MODEL_DIR = Join-Path $TextModels 'tiny'
        $env:KATAGLYPHIS_LLM_MODEL_ROOT = Join-Path $TextModels 'downloaded'
    }
    # The Images test's photo, by its host path for the same reason.
    $env:KATAGLYPHIS_DETECT_IMAGE = Join-Path $repoRoot 'third_party\OxidANT\crates\inference\tests\fixtures\two_cats.jpg'
    Write-Host "Driving $Target against $exe"
    $driveLog = [Collections.Generic.List[string]]::new()
    & $FlutterExe drive --driver $Driver --target $Target -d windows --use-application-binary $exe 2>&1 |
        ForEach-Object { $text = "$_"; Write-Host $text; $driveLog.Add($text) }
    if ($LASTEXITCODE) { throw "flutter drive exited $LASTEXITCODE" }
    $failure = Get-FlutterTestFailure -Line $driveLog
    if ($failure) { throw "flutter drive exited 0, but $failure" }
} finally {
    Pop-Location
}

Write-Host 'Integration test passed.' -ForegroundColor Green
