#requires -Version 7.0
<#
.SYNOPSIS
    The hand GPU check Invoke-GpuHandReceipt.ps1 runs: the MSI and MSIX payloads in GPU_PACKAGE_DIR on the
    CPU and the GPU, with detector parity and provider profiles written to GPU_EVIDENCE_DIR.
.DESCRIPTION
    Called by the hub's windows_clean_gpu_receipt.py --check gpu-model-inference. NVIDIA runs CUDA, AMD runs
    DirectML on the adapter OMNI_DIRECTML_INDEX names (default 0).
#>
[CmdletBinding()]
param()

. (Join-Path $PSScriptRoot 'Initialize-EntryScript.ps1')
$device = @{ nvidia = 'cuda'; amd = 'directml' }[$env:GPU_VENDOR]
if (-not $device) { throw "Unsupported GPU_VENDOR '$env:GPU_VENDOR'" }
$index = if ($env:OMNI_DIRECTML_INDEX) { $env:OMNI_DIRECTML_INDEX } else { '0' }
python -I (Join-Path $PSScriptRoot 'profile_gpu_installers.py') profile $env:GPU_PACKAGE_DIR --vendor $env:GPU_VENDOR `
    --device $device --directml-index $index --evidence $env:GPU_EVIDENCE_DIR
exit $LASTEXITCODE
