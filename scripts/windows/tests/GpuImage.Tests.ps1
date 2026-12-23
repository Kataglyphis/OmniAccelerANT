#requires -Version 7.0
# Assert-WindowsGpuImage over a synthetic image; the hub's Ort.GpuRuntime.Tests.ps1 grades the wheel proof itself.

Describe 'Windows GPU image wheel proof' {
    BeforeAll {
        . (Join-Path $PSScriptRoot '..\Resolve-BuildModule.ps1')
        Import-BuildModule @('WindowsOrtPayload.Common', 'WindowsOrtLicense.Common', 'WindowsOrtGpu.Common', 'WindowsGpuBuild.Common')
        Import-Module (Join-Path $PSScriptRoot 'OmniTestFixtures.psm1') -Force
        Import-Module (Join-Path $PSScriptRoot '..\..\..\third_party\ANTfrastructure\windows\scripts\tests\WindowsOrtGpu.Fixture.psm1') -ErrorAction Stop
        # Reads the variables the running test set.
        function Get-ImageProofError([string] $Provider) {
            Get-ThrowMessage { Assert-WindowsGpuImage -Provider $Provider -Workspace (Join-Path $PSScriptRoot '..\..\..') -OxidantDir $oxidant -OnnxRoot $image.Chain -WheelDir $image.Wheels }
        }
    }

    It 'holds each provider to the wheel its own DLLs came from, and to a device OxidANT advertises' {
        $oxidant = Join-Path $TestDrive 'oxidant'
        New-GpuOxidantFixture -Oxidant $oxidant
        $image = New-GpuRuntimeCase -Dir (Join-Path $TestDrive 'image')
        foreach ($provider in 'cuda', 'directml') { Get-ImageProofError $provider | Should -Be '' }
        Set-GpuRuntimeDll -Case $image -Name 'onnxruntime_providers_cuda.dll' -Tag 'other build'
        Get-ImageProofError cuda | Should -Match 'differs from the matching wheel'
        Get-ImageProofError directml | Should -Be ''
        Set-Content -LiteralPath (Join-Path $oxidant 'crates\inference\Cargo.toml') -Value @('[package]', 'name = "old"')
        Get-ImageProofError directml | Should -Match 'does not support strict'
    }
}
