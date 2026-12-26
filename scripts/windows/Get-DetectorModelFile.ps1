#requires -Version 7.0
<#
.SYNOPSIS
    The default detector's file names from OxidANT's models.lock: its ONNX model, LICENSE and NOTICE, in that order.
#>
[CmdletBinding()]
param(
    [string]$Lock = (Join-Path $PSScriptRoot '..\..\third_party\OxidANT\resources\models\models.lock')
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Resolve-BuildModule.ps1')
# Without -Force: a caller's modules stay as they are loaded.
Import-Module (Resolve-BuildModule -Name 'WindowsDataLock.Common')
return Get-DataLockFile -Lock $Lock -Suffix '.onnx' -First -Companion '.LICENSE', '.NOTICE'
