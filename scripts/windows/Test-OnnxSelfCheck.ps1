#requires -Version 7.0
<#
.SYNOPSIS
    Run the packaged model through ONNX Runtime CPU without a camera.
.DESCRIPTION
    A zero exit proves the self-check completed, not that a GPU executed operators. With -DetectImage the app's
    --detect-check must also find at least two confident cats in that photo and must exit 1 on a blank image.
.PARAMETER DetectImage
    A photo with two cats, such as OxidANT's crates/inference/tests/fixtures/two_cats.jpg.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$AppDir,
    [ValidateRange(1, 600)][int]$TimeoutSeconds = 90,
    [string]$DetectImage = ''
)

. (Join-Path $PSScriptRoot 'Initialize-EntryScript.ps1')
$dir = (Resolve-Path -LiteralPath $AppDir).Path
$exe = Join-Path $dir 'omni_accelerant.exe'
if (-not (Test-Path -LiteralPath $exe -PathType Leaf)) { throw "No omni_accelerant.exe in $dir." }
$model = Join-Path $dir "resources\models\$(@(& (Join-Path $PSScriptRoot 'Get-DetectorModelFile.ps1'))[0])"
if (-not (Test-Path -LiteralPath $model -PathType Leaf)) { throw "No bundled ONNX model in $dir." }
$ort = Join-Path $dir 'onnxruntime.dll'
if (-not (Test-Path -LiteralPath $ort -PathType Leaf)) { throw "No bundled ONNX Runtime in $dir." }
$windows = [Environment]::GetEnvironmentVariable('SystemRoot')
if (-not $windows) { throw 'SystemRoot is required to isolate the self-check PATH.' }

# The app's exit code for one check, run on the CPU with only Windows on PATH and no model or runtime override.
function Invoke-AppCheck([string[]]$Arguments) {
    $start = [Diagnostics.ProcessStartInfo]::new()
    $start.FileName = $exe
    $start.WorkingDirectory = $dir
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    foreach ($argument in $Arguments) { $start.ArgumentList.Add($argument) }
    $start.Environment['KATAGLYPHIS_ORT_DEVICE'] = 'cpu'
    $start.Environment['KATAGLYPHIS_ONNX_BACKEND'] = 'ort'
    $null = $start.Environment.Remove('KATAGLYPHIS_ONNX_MODEL')
    $start.Environment['ORT_DYLIB_PATH'] = $ort
    $null = $start.Environment.Remove('ONNX_ROOT')
    $start.Environment['PATH'] = @((Join-Path $windows 'System32'), $windows) -join [IO.Path]::PathSeparator
    $process = [Diagnostics.Process]::Start($start)
    try {
        if (-not $process.WaitForExit($TimeoutSeconds * 1000)) {
            throw "$($Arguments -join ' ') did not finish within $TimeoutSeconds seconds."
        }
        return $process.ExitCode
    } finally {
        if (-not $process.HasExited) { $process.Kill(); $process.WaitForExit() }
        $process.Dispose()
    }
}

$code = Invoke-AppCheck @('--onnx-check')
if ($code -ne 0) { throw "ONNX self-check failed with exit code $code." }
Write-Host 'ONNX model inference passed on the CPU; GPU placement was not checked.'

if ($DetectImage) {
    $photo = (Resolve-Path -LiteralPath $DetectImage).Path
    $code = Invoke-AppCheck @('--detect-check', $photo)
    if ($code -ne 0) { throw "--detect-check $photo exited ${code}: fewer than two confident cats." }
    . (Join-Path $PSScriptRoot 'Resolve-BuildModule.ps1')
    Import-BuildModule 'WindowsMsix.Common'
    $blank = Join-Path ([IO.Path]::GetTempPath()) "omni-blank-$PID.png"
    New-TransparentPng -Path $blank -Width 64 -Height 64
    try { $code = Invoke-AppCheck @('--detect-check', $blank) } finally { Remove-Item -LiteralPath $blank -ErrorAction SilentlyContinue }
    if ($code -ne 1) { throw "--detect-check on a blank image exited $code, not 1." }
    Write-Host "--detect-check passed on $photo and failed on a blank image."
}
