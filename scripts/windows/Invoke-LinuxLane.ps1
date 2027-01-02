#requires -Version 7.0

<#
.SYNOPSIS
Runs a Linux CI lane locally: what its workflow file says, in the workflow's image (docs/source/linux-lanes.md).
#>

# Without it PowerShell drops a parameter that is gone or mistyped, and a whole lane starts.
[CmdletBinding()]
param(
	[ValidateSet('native', 'android', 'web')]
	[string] $Lane = 'native',
	[ValidateSet('x64', 'arm64')]
	[string] $Arch = 'x64',
	# Empty resolves from the hub's versions.env, the image ref's one owner.
	[string] $Image = '',
	# These replace the workflow's value; empty keeps it, and a lane without the flag refuses it.
	[string] $BuildMode = '',
	[string] $AppName = '',
	[string[]] $PackageFormats = @(),
	[string] $InstallPackagingDeps = '',
	[string] $StrictChecks = '',
	# 'false' skips the smoke, which needs /dev/kvm in the engine's VM (docs/source/testing.md § Why a lane cannot run a test).
	[ValidateSet('', 'true', 'false')]
	[string] $EmulatorSmoke = '',
	# A manual CodeQL scan of the Android lane; the other two have none and refuse it.
	[switch] $RunCodeQL,
	# generate-docs.sh too, in the native lane on x64; in CI docs.yml builds the site.
	[switch] $Docs,
	[switch] $KeepContainer,
	# Run although another lane's container is up; two lanes on one tree overwrite each other (docs/source/linux-lanes.md).
	[switch] $Force,
	[string] $ContainerName = "kataglyphis-linux-lane-$Lane-$Arch",
	# Named volumes where a Windows bind mount refuses the container uid's renames and removes (docs/source/linux-lanes.md).
	[string[]] $ContainerNativePaths = @(
		'/workspace/build',
		'/workspace/.pub-cache',
		'/workspace/third_party/OxidANT/target',
		# sccache's disk level: `flutter clean` empties build/, so the next build recompiles from it.
		'/var/cache/sccache'
	),
	# Debugging switches only; CI has no equivalent.
	[string[]] $Env = @()
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
. (Join-Path $PSScriptRoot 'Resolve-BuildModule.ps1')
Import-BuildModule @('WindowsContainerBuild.Reuse', 'WindowsBuildSweep.Common', 'WindowsContainerImage.Common',
	'WindowsLaneGuard.Common', 'WindowsLaneSccache.Common', 'WindowsLaneWorkflow.Common')

# The Android SDK is in the add-on image, :latest-android.
$addon = if ($Lane -eq 'android') { 'android' } else { '' }
if (-not $Image) {
	# It reads the pinned hub's versions.env and throws on a missing key, never returning an empty ref.
	$Image = Get-CiImageReference
	if ($addon) { $Image += "-$addon" }
}

$workflow = if ($Lane -eq 'native') { "linux-$Arch.yml" } else { "$Lane.yml" }
$run = Get-LaneRun -Path (Join-Path $repoRoot ".github/workflows/$workflow") -Addon $addon
$laneArgs = $run.ArgumentList
$option = $run.Option

$given = [ordered]@{
	# android.yml and web.yml name x64 only; -Arch moves them to the other platform.
	'--arch'                   = $Arch
	'--build-mode'             = $BuildMode
	# -apk, as in the workflow: the name is a path, and this lane would overwrite the native out/.
	'--app-name'               = if ($AppName -and $Lane -eq 'android') { "$AppName-apk" } else { $AppName }
	'--package-formats'        = $PackageFormats -join ','
	'--install-packaging-deps' = $InstallPackagingDeps
	'--strict-checks'          = $StrictChecks
	'--emulator-smoke'         = $EmulatorSmoke
	# CI runs the source checks in a job beside the build; here one container does both.
	'--part'                   = if ($Lane -eq 'native') { 'all' } else { '' }
	'--run-codeql'             = if ($RunCodeQL) { 'true' } else { '' }
	'--run-docs'               = if ($Docs -and ($Arch -eq 'x64' -or $Lane -ne 'native')) { 'true' } else { '' }
}
foreach ($flag in @($given.Keys | Where-Object { $given[$_] })) {
	$at = [array]::IndexOf($laneArgs, $flag)
	if ($at -lt 0) { throw "The $Lane lane has no $flag (.github/workflows/$workflow)." }
	$laneArgs[$at + 1] = $given[$flag]
}
$option.Platform = if ($Arch -eq 'x64') { 'linux/amd64' } else { 'linux/arm64' }
if ($EmulatorSmoke -eq 'false') { $option.Device = @($option.Device | Where-Object { $_ -ne '/dev/kvm' }) }
$option.Env += $Env

$engine = Resolve-NerdctlExe
# One lane at a time per checkout (docs/source/linux-lanes.md); nerdctl cannot see the Windows build's Stevedore container.
$busy = @(Get-RunningLinuxLane -Self $ContainerName -Nerdctl $engine)
if (Test-WindowsBuildActive) { $busy += 'omniaccelerant-agentic-build (a Windows build)' }
if ($busy.Count -gt 0 -and -not $Force) {
	throw (Get-LaneConflictMessage -Busy $busy)
}

$volumes = @($ContainerNativePaths | ForEach-Object { "kataglyphis-lane-$Lane-$Arch$($_ -replace '[^A-Za-z0-9]+', '-'):$_" })
Write-Host "engine : $engine"
Write-Host "image  : $Image"
Write-Host "volumes: $($volumes -join ', ')"
Write-Host "command: $($laneArgs -join ' ')"

# The shared S3 level behind the disk level, when this host has a reachable one; CI has no route to the bucket.
$sccacheS3Secret = New-LaneSccacheS3Secret
if ($sccacheS3Secret) {
	$option.ExtraMount = "type=bind,source=${sccacheS3Secret},target=/run/secrets/sccache_s3,readonly"
	Write-Host 'sccache: disk -> s3 (the host key, bound at /run/secrets/sccache_s3)'
}
Write-Host ''

try {
	# Windows source path, never the translated /mnt form — docs/source/linux-lanes.md.
	Invoke-InLinuxContainerBuild -RepoRoot $repoRoot -Image $Image -Engine nerdctl -ArgumentList $laneArgs @option `
		-Name $ContainerName -Replace -KeepContainer:$KeepContainer -NamedVolumes $volumes
	$laneExitCode = $LASTEXITCODE
}
finally {
	Remove-LaneSccacheS3Secret $sccacheS3Secret
}

exit $laneExitCode
