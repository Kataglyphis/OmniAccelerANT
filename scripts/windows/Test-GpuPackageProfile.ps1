#requires -Version 7.0
<#
.SYNOPSIS
    The check of a Windows GPU candidate on a machine with the GPU: the MSI and MSIX payloads in GPU_PACKAGE_DIR
    on the CPU and the GPU, with detector parity, provider profiles and app results written to GPU_EVIDENCE_DIR.
.DESCRIPTION
    .github/gpu-packages.json names it, and gpu_hand_run.py starts it with the GPU_* variables
    (third_party/ANTfrastructure/docs/gpu-hand-receipts.md). It unpacks the payloads and installs nothing.
#>
[CmdletBinding()]
param()

. (Join-Path $PSScriptRoot 'Initialize-EntryScript.ps1')
python -I (Join-Path $PSScriptRoot 'profile_gpu_installers.py') $env:GPU_PACKAGE_DIR --vendor $env:GPU_VENDOR `
    --device $env:GPU_PROVIDER --directml-index $env:GPU_DEVICE_INDEX --evidence $env:GPU_EVIDENCE_DIR
exit $LASTEXITCODE
