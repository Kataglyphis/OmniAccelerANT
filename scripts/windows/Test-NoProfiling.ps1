#requires -Version 7.0
<#
.SYNOPSIS
    The Windows twin of scripts/linux/check-no-profiling.sh: a release app holds neither profiling marker.
.DESCRIPTION
    The profiling page and the Rust core's probes are for debug and profile builds. Shared by windows-x64.yml and windows-arm64.yml.
.PARAMETER AppDir
    The runner folder, with the app's Dart code in data\app.so and the Rust core in oxidant.dll.
.PARAMETER ExpectPresent
    For a profile build: both files must hold their marker.
.PARAMETER SourceRoot
    The checkout whose sources name the markers.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$AppDir,
    [switch]$ExpectPresent,
    [string]$SourceRoot = (Join-Path $PSScriptRoot '..\..')
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# A source without its marker would let every file pass.
function Read-Marker([string]$Source, [string]$Pattern) {
    $found = Select-String -LiteralPath (Join-Path $SourceRoot $Source) -Pattern $Pattern -CaseSensitive | Select-Object -First 1
    if (-not $found) { throw "No profiling marker in $Source." }
    return $found.Matches[0].Groups[1].Value
}

$dir = (Resolve-Path -LiteralPath $AppDir).Path
$markers = [ordered]@{
    'data\app.so' = Read-Marker 'lib\src\profiling\trace_export.dart' "^const String profilingMarker = '([^']+)';"
    'oxidant.dll' = Read-Marker 'third_party\OxidANT\crates\probes\src\lib.rs' '^\s*pub const MARKER: &str = "([^"]+)";'
}
$faults = foreach ($name in $markers.Keys) {
    $file = Join-Path $dir $name
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { "there is no $name"; continue }
    # Latin-1 maps each byte to one character, so an ASCII marker is found in any binary.
    $present = [IO.File]::ReadAllText($file, [Text.Encoding]::Latin1).Contains($markers[$name], [StringComparison]::Ordinal)
    if ($present -and -not $ExpectPresent) { "$name holds the profiling code of a debug or profile build" }
    elseif ($ExpectPresent -and -not $present) { "$name lacks the profiling marker, so this check proves nothing about a release build" }
    else { Write-Host "ok   $name holds $($present ? 'the' : 'no') profiling code" }
}
if ($faults) { throw "${dir}: $($faults -join '; ')" }
