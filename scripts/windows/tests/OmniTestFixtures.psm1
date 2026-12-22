#requires -Version 7.0
# Fixtures several Pester suites share; they stand in for a chain checkout and prove nothing about a real ONNX Runtime.

Set-StrictMode -Version Latest

function Get-ThrowMessage {
    # Pester 3.4 under pwsh 7 has no working `Should Throw`.
    param([scriptblock] $Block)
    try { & $Block | Out-Null } catch { return "$($_.Exception.Message)" }
    return ''
}

function Test-TextBefore {
    # First is present and precedes every Later marker; a missing Later marker reads -1 and fails.
    param([Parameter(Mandatory)][string] $Text, [Parameter(Mandatory)][string] $First, [Parameter(Mandatory)][string[]] $Later)
    $at = $Text.IndexOf($First)
    if ($at -lt 0) { return $false }
    foreach ($marker in $Later) { if ($at -ge $Text.IndexOf($marker)) { return $false } }
    return $true
}

function Get-CommandTextCount {
    # How many command ASTs contain every given piece of text.
    param([object[]] $Commands, [Parameter(Mandatory)][string[]] $Contains)
    return @($Commands | Where-Object { $text = $_.Extent.Text; @($Contains | Where-Object { -not $text.Contains($_) }).Count -eq 0 }).Count
}

function Test-CommandAfter {
    param([Parameter(Mandatory)] $Later, [Parameter(Mandatory)] $Earlier)
    return $Later.Extent.StartOffset -gt $Earlier.Extent.StartOffset
}

function Test-TextOrder {
    # Every marker is present and each first occurrence follows the one before it.
    param([Parameter(Mandatory)][string] $Text, [Parameter(Mandatory)][string[]] $Marker)
    for ($i = 0; $i -lt $Marker.Count - 1; $i++) {
        if (-not (Test-TextBefore -Text $Text -First $Marker[$i] -Later $Marker[$i + 1])) { return $false }
    }
    return $true
}

function Get-GpuChainDllName {
    'onnxruntime.dll', 'onnxruntime_providers_shared.dll', 'onnxruntime_providers_cuda.dll', 'DirectML.dll', 'onnxruntime_providers_dnnl.dll'
}

function New-GpuImagePe([string] $Path, [byte] $Marker, [bool] $Arm = $false) {
    $bytes = [byte[]]::new(256)
    $bytes[0x3c] = 0x80; $bytes[0x80] = 0x50; $bytes[0x81] = 0x45
    if ($Arm) { $bytes[0x84] = 0x64; $bytes[0x85] = 0xaa }
    else { $bytes[0x84] = 0x64; $bytes[0x85] = 0x86 }
    $bytes[0xf0] = $Marker
    [IO.File]::WriteAllBytes($Path, $bytes)
}

function New-GpuOxidantFixture {
    # An OxidANT crate advertising both Windows GPU devices, beside an empty chain bin directory.
    param([Parameter(Mandatory)][string] $Oxidant, [Parameter(Mandatory)][string] $Bin)
    New-Item -ItemType Directory -Force -Path (Join-Path $Oxidant 'crates\inference'), $Bin | Out-Null
    Set-Content -LiteralPath (Join-Path $Oxidant 'crates\inference\Cargo.toml') -Value @('[package.metadata.kataglyphis]', 'ort-devices = ["cuda", "directml"]')
}

Export-ModuleMember -Function Test-TextOrder, Get-CommandTextCount, Test-CommandAfter, Get-ThrowMessage, Test-TextBefore, Get-GpuChainDllName, New-GpuImagePe, New-GpuOxidantFixture
