#requires -Version 7.0
<#
.SYNOPSIS
    Run the packaged model through ONNX Runtime CPU without a camera.
.DESCRIPTION
    A zero exit proves the self-check completed, not that a GPU executed operators. With -DetectImage the app's
    --detect-check must also find at least two confident cats in that photo and must exit 1 on a blank image.
    With -TextModel the app's --text-check must decode that model with the bundled GenAI and exit 1 without it.
    A GPU package (-OrtProvider) must refuse another provider by naming its own, which proves that the build handed it over.
    A package with the CUDA plugin must also take cuda by default and fail here, where PATH has no CUDA, naming that plugin.
.PARAMETER DetectImage
    A photo with two cats, such as OxidANT's crates/inference/tests/fixtures/two_cats.jpg.
.PARAMETER OrtProvider
    The provider the package was built for. A cpu package takes any device, so this check does not ask it.
.PARAMETER TextModel
    The hub's tiny GenAI model directory (linux/scripts/lib/tiny-genai-model.py --out).
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$AppDir,
    [ValidateRange(1, 600)][int]$TimeoutSeconds = 90,
    [ValidateSet('cpu', 'cuda', 'directml')][string]$OrtProvider = 'cpu',
    [string]$DetectImage = '',
    [string]$TextModel = ''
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

# The app's exit code for one check, with only Windows on PATH and no model or runtime override; its messages go to $script:said. No device is named for ''.
function Invoke-AppCheck([string[]]$Arguments, [string]$Device = 'cpu') {
    $start = [Diagnostics.ProcessStartInfo]::new()
    $start.FileName = $exe
    $start.WorkingDirectory = $dir
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    foreach ($argument in $Arguments) { $start.ArgumentList.Add($argument) }
    $null = $start.Environment.Remove('KATAGLYPHIS_ORT_DEVICE')
    if ($Device) { $start.Environment['KATAGLYPHIS_ORT_DEVICE'] = $Device }
    $start.RedirectStandardError = $start.RedirectStandardOutput = $true
    $start.Environment['KATAGLYPHIS_ONNX_BACKEND'] = 'ort'
    $null = $start.Environment.Remove('KATAGLYPHIS_ONNX_MODEL')
    $start.Environment['ORT_DYLIB_PATH'] = $ort
    $null = $start.Environment.Remove('ONNX_ROOT')
    $start.Environment['PATH'] = @((Join-Path $windows 'System32'), $windows) -join [IO.Path]::PathSeparator
    $process = [Diagnostics.Process]::Start($start)
    # Both pipes are read while the app runs: a full one would stop it.
    $streams = $process.StandardOutput.ReadToEndAsync(), $process.StandardError.ReadToEndAsync()
    try {
        if (-not $process.WaitForExit($TimeoutSeconds * 1000)) {
            throw "$($Arguments -join ' ') did not finish within $TimeoutSeconds seconds."
        }
        $script:said = (@($streams | ForEach-Object { $_.GetAwaiter().GetResult() }) -join "`n").Trim()
        if ($script:said) { Write-Host $script:said }
        return $process.ExitCode
    } finally {
        if (-not $process.HasExited) { $process.Kill(); $process.WaitForExit() }
        $process.Dispose()
    }
}

$code = Invoke-AppCheck @('--onnx-check')
if ($code -ne 0) { throw "ONNX self-check failed with exit code $code." }
Write-Host 'ONNX model inference passed on the CPU; GPU placement was not checked.'

if ($OrtProvider -ne 'cpu') {
    $code = Invoke-AppCheck @('--onnx-check') -Device 'dnnl'
    if ($code -ne 1 -or $script:said -notmatch "is not in this package; it takes $OrtProvider, cpu and auto") {
        throw "The app does not know that it is the $OrtProvider package: started for dnnl it exited $code."
    }
    Write-Host "The app knows that it is the $OrtProvider package."
}

$plugin = Join-Path $dir 'onnxruntime_providers_cuda.dll'
if (Test-Path -LiteralPath $plugin -PathType Leaf) {
    $code = Invoke-AppCheck @('--onnx-check') -Device ''
    if ($code -eq 0) { throw 'The CUDA package ran without CUDA on PATH: it does not take its own device by default.' }
    # Loading the provider the old way names no path, and fails on a real card as well.
    if ($script:said -notmatch ('failed to register: (\\\\\?\\)?' + [regex]::Escape($plugin) + ': ')) {
        throw "cuda was not refused at the registration of the package's plugin $plugin."
    }
    Write-Host 'Without CUDA on PATH the package refused cuda by naming its own plugin.'
}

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

if ($TextModel) {
    $tiny = (Resolve-Path -LiteralPath $TextModel).Path
    $code = Invoke-AppCheck @('--text-check', $tiny)
    if ($code -ne 0) { throw "--text-check $tiny exited ${code}: the bundled GenAI did not decode defg." }
    $code = Invoke-AppCheck @('--text-check', "$tiny.missing")
    if ($code -ne 1) { throw "--text-check on a missing model exited $code, not 1." }
    Write-Host "--text-check decoded $tiny and failed on a missing one."
}