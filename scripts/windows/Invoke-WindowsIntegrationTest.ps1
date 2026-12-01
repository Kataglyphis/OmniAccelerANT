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
  A directory for the text test's models: the hub's tiny GenAI model and SmolLM2-135M from OxidANT's llm.lock,
  written there with the standard-library Python on PATH and named to the app through its environment.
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
        & python third_party/ANTfrastructure/linux/scripts/lib/fetch-data-lock.py --lock third_party/OxidANT/resources/models/llm.lock --dest $TextModels --extract
        if ($LASTEXITCODE) { throw "fetching OxidANT's llm.lock models exited $LASTEXITCODE" }
        # The app reads these at run time: it is built in the container, where the host's paths do not exist.
        $env:KATAGLYPHIS_TINY_MODEL_DIR = Join-Path $TextModels 'tiny'
        $env:KATAGLYPHIS_LLM_MODEL_DIR = Join-Path $TextModels 'smollm2_135m_instruct-cpu'
    }
    Write-Host "Driving $Target against $exe"
    & $FlutterExe drive --driver $Driver --target $Target -d windows --use-application-binary $exe
    if ($LASTEXITCODE) { throw "flutter drive exited $LASTEXITCODE" }
} finally {
    Pop-Location
}

Write-Host 'Integration test passed.' -ForegroundColor Green
