#requires -Version 7.0

param(
	[switch] $Apply,
	[switch] $DryRun,
	[switch] $Refresh,
	[string] $Managers = '',
	[string[]] $SubmodulePath = @(),
	[switch] $PrintBin,
	[switch] $Recurse,
	[string] $Image = '',
	[switch] $KeepContainer,
	[string] $ContainerName = 'kataglyphis-renovate',
	[string] $CacheVolume = 'kataglyphis-renovate-cache'
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($Recurse -and $SubmodulePath.Count -gt 0) {
	throw '-SubmodulePath selects direct gitlinks in one repository and cannot be combined with -Recurse.'
}

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path

# Dot-sourced unconditionally: the container imports below sit outside the -Image guard.
. (Join-Path $PSScriptRoot 'Resolve-BuildModule.ps1')

if (-not $Image) {
	Import-BuildModule 'WindowsContainerImage.Common'
	if (-not (Get-Command -Name 'Get-CiImageReference' -ErrorAction SilentlyContinue)) {
		throw "WindowsContainerImage.Common exports no Get-CiImageReference; bump third_party/ANTfrastructure or pass -Image explicitly."
	}
	$Image = Get-CiImageReference
}

# The hub's Invoke-InLinuxContainerBuild owns the run and the cache volume's chown, and finds nerdctl as Resolve-NerdctlExe does.
Import-BuildModule @('WindowsContainerBuild.Reuse', 'WindowsBuildSweep.Common')
if (-not (Get-Command -Name 'Invoke-InLinuxContainerBuild' -ErrorAction SilentlyContinue)) {
	throw ("WindowsBuildSweep.Common was imported but exports no Invoke-InLinuxContainerBuild. " +
		"The pinned ANTfrastructure predates it - bump third_party/ANTfrastructure.")
}
# Before the token file is written, so a host without nerdctl stops with nothing to clean up.
$engine = Resolve-NerdctlExe

function Get-RenovateArgument {
	$arguments = @()
	if ($Apply) { $arguments += '--apply' }
	if ($DryRun) { $arguments += '--dry-run' }
	if ($Refresh) { $arguments += '--refresh' }
	if ($PrintBin) { $arguments += '--print-bin' }
	if ($Managers) { $arguments += @('--managers', $Managers) }
	foreach ($path in $SubmodulePath) { $arguments += @('--submodule-path', $path) }
	if ($Recurse) { $arguments += '--vendored' }
	return $arguments
}
$renovateArgs = @(Get-RenovateArgument)

# -Recurse runs the hub's fleet driver with --vendored: this one-superproject mount makes every repo vendored.
if ($Recurse) {
	$entry = 'third_party/ANTfrastructure/linux/scripts/renovate-fleet.sh'
} else {
	$entry = 'scripts/linux/renovate-local.sh'
}

# Embedded, as the driver forwards no trailing argv; POSIX-quoted so a --managers value never parses as syntax.
$quotedArgs = ($renovateArgs | ForEach-Object { "'" + ($_ -replace "'", "'\''") + "'" }) -join ' '

# No url.insteadOf rewrite: every .gitmodules this recursion reaches uses https, and the container has no ssh key.
$inner = @'
set -e
git config --global --add safe.directory '/workspace'
git config --global --add safe.directory '/workspace/*'
__AUTOCRLF__
export RENOVATE_LOCAL_CACHE=/cache/kataglyphis
test -f __ENTRY__ || { echo "no __ENTRY__ in the mounted workspace" >&2; exit 1; }
bash __ENTRY__ __ARGS__
'@
$inner = $inner.Replace('__ENTRY__', $entry).Replace('__ARGS__', $quotedArgs)

# Both reads are optional: a host without the tool, or a failing tool, just adds nothing to the run.
function Get-ToolFirstLine {
	param([Parameter(Mandatory)][string] $Tool, [Parameter(Mandatory)][string[]] $ToolArgs)
	$command = Get-Command $Tool -ErrorAction SilentlyContinue
	if ($command) { & $command.Source @ToolArgs 2>$null | Select-Object -First 1 }
}

$autocrlf = ''
$value = Get-ToolFirstLine -Tool 'git' -ToolArgs @('-C', $repoRoot, 'config', '--get', 'core.autocrlf')
if ($value) { $autocrlf = "git config --global core.autocrlf $value" }
$inner = $inner.Replace('__AUTOCRLF__', $autocrlf)

$envFile = ''
$token = Get-ToolFirstLine -Tool 'gh' -ToolArgs @('auth', 'token')
if ($token) {
	$envFile = Join-Path ([System.IO.Path]::GetTempPath()) "kataglyphis-renovate-$([guid]::NewGuid().ToString('N')).env"
}

$runnerArgs = @{
	RepoRoot      = $repoRoot
	Image         = $Image
	Command       = $inner
	Engine        = 'nerdctl'
	Platform      = 'linux/amd64'
	Name          = $ContainerName
	KeepContainer = [bool]$KeepContainer
	NamedVolumes  = @("${CacheVolume}:/cache")
}
if ($envFile) { $runnerArgs['EnvFile'] = $envFile }

Write-Host "engine : $engine"
Write-Host "cache  : $CacheVolume -> /cache"
Write-Host "entry  : $entry $quotedArgs"
Write-Host "token  : $(if ($envFile) { 'GITHUB_COM_TOKEN from gh' } else { 'none (GitHub lookups may be rate-limited)' })"
Write-Host ''

# The runner throws when the image or the cache volume is not usable: the token's file goes in every case.
try {
	if ($envFile) { Set-Content -LiteralPath $envFile -Value "GITHUB_COM_TOKEN=$token" -NoNewline }
	Invoke-InLinuxContainerBuild @runnerArgs
	$exitCode = $LASTEXITCODE
} finally {
	if ($envFile) { Remove-Item -LiteralPath $envFile -Force -ErrorAction SilentlyContinue }
}

exit $exitCode
