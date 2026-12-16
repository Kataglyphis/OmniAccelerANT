#requires -Version 7.0

<#
.SYNOPSIS
Runs ONLY the Dart gate (format, analyze, test) in the lane's container image.

.DESCRIPTION
Uses the image's /opt/flutter SDK (~23 s warm) to iterate; only Invoke-LinuxLane.ps1 is the real verdict.
No CMake gate, native build, packaging, Rust or wasm here. See docs/source/project-operations.md § The Dart gate without a lane.

.PARAMETER Fix
Format in place instead of failing on unformatted files.

.PARAMETER SkipFormat
Skip the format step.

.PARAMETER SkipAnalyze
Skip `flutter analyze`, the slow step (~165 s).

.PARAMETER SkipTest
Skip `flutter test`.

.EXAMPLE
.\scripts\windows\Invoke-DartChecks.ps1 -SkipAnalyze          # fastest test loop
.EXAMPLE
.\scripts\windows\Invoke-DartChecks.ps1 -Fix                  # format in place
.EXAMPLE
.\scripts\windows\Invoke-DartChecks.ps1 -Engine wslc          # WSL containers, the hub's CON62 pilot
#>

param(
	[switch] $Fix,
	[switch] $SkipFormat,
	[switch] $SkipAnalyze,
	[switch] $SkipTest,
	# Empty resolves from the hub's versions.env, the image ref's one owner.
	[string] $Image = '',
	[string] $Platform = 'linux/amd64',
	# A named volume: the bind mount cannot do pub's rename out of .pub-cache/_temp (docs/source/project-operations.md § The Linux lanes, run locally).
	[string] $PubCacheVolume = 'omni-dart-checks-pubcache',
	# wslc pilots hub CON62: faster bind mounts, but no --platform, so x64 images only.
	[ValidateSet('nerdctl', 'wslc')]
	[string] $Engine = 'nerdctl'
)

$ErrorActionPreference = 'Stop'

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..' '..')).Path

# Resolve-NerdctlExe, Invoke-InLinuxContainerBuild and Get-CiImageReference are the hub's.
. (Join-Path $PSScriptRoot 'Resolve-BuildModule.ps1')
Import-BuildModule @('WindowsContainerBuild.Reuse', 'WindowsBuildSweep.Common')

if ($Engine -eq 'wslc') {
	$engineExe = (Get-Command 'wslc' -ErrorAction SilentlyContinue)?.Source
	if (-not $engineExe) { throw "wslc not found: it ships with WSL 3.0 or later." }
	if ($Platform -ne 'linux/amd64') { throw "wslc has no --platform (microsoft/WSL#41123); -Platform $Platform needs -Engine nerdctl." }
	$runPlatform = ''
} else {
	$engineExe = Resolve-NerdctlExe
	$runPlatform = $Platform
}

if (-not $Image) {
	# Composed upstream by Get-CiImageReference, as in Invoke-LinuxLane.ps1.
	Import-BuildModule 'WindowsContainerImage.Common'
	if (-not (Get-Command -Name 'Get-CiImageReference' -ErrorAction SilentlyContinue)) {
		throw ("WindowsContainerImage.Common was imported but exports no Get-CiImageReference. " +
			"The pinned ANTfrastructure predates it - bump third_party/ANTfrastructure, or pass -Image explicitly.")
	}
	# It reads the pinned hub's versions.env.
	$Image = Get-CiImageReference
}

$formatCmd = if ($Fix) {
	'dart format lib test integration_test test_driver'
} else {
	# Not `dart format .`: it ignores analysis_options.yaml and rewrites third_party/ (AGENTS.md § 4).
	'dart format --output=none --set-exit-if-changed lib test integration_test test_driver'
}

$selected = @(
	if (-not $SkipFormat) { @{ Name = $(if ($Fix) { 'format (fix)' } else { 'format' }); Run = "echo '=== format ==='; $formatCmd" } }
	if (-not $SkipAnalyze) { @{ Name = 'analyze'; Run = "echo '=== analyze ==='; flutter analyze" } }
	# The plugin is its own package with its own lock, so the root's `flutter test` never reaches its suite.
	if (-not $SkipTest) { @{ Name = 'test'; Run = "echo '=== test ==='; flutter test; (cd packages/kataglyphis_native_inference && flutter test)" } }
)
$steps = @($selected | ForEach-Object { $_.Run })
if ($steps.Count -eq 0) { throw 'Nothing to do: every step was skipped.' }

# The runner's set -e makes the first failing step the exit code; safe.directory, as the host user owns the checkout.
$script = @(
	'export PATH=/opt/flutter/bin:$PATH'
	'git config --global --add safe.directory "*" >/dev/null 2>&1 || true'
	'flutter pub get'
	# Before analyze too: it reads the plugin's package_config, which a lane run leaves pointing at the lane's pub cache.
	'(cd packages/kataglyphis_native_inference && flutter pub get)'
) + $steps -join '; '

Write-Host "engine: $Engine ($engineExe)"
Write-Host "image : $Image"
Write-Host "steps : $(@($selected | ForEach-Object { $_.Name }) -join ', ')"
Write-Host ''

# It creates the pub-cache volume and chowns it to uid 1001 with $Image: no stock image (owner rule 2026-10-05).
Invoke-InLinuxContainerBuild -RepoRoot $repoRoot -Image $Image -Command $script -DockerExe $engineExe -Platform $runPlatform `
	-NamedVolumes @("${PubCacheVolume}:/pubcache") -Env @('PUB_CACHE=/pubcache')

exit $LASTEXITCODE
