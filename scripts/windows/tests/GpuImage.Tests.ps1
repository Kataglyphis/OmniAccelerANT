#requires -Version 7.0

BeforeAll {
    . (Join-Path $PSScriptRoot '..\Resolve-BuildModule.ps1')
    Import-BuildModule @('WindowsTargetArch.Common', 'WindowsOrtPayload.Common', 'WindowsOrtLicense.Common', 'WindowsOrtGpu.Common', 'WindowsGpuBuild.Common')
    $script:workspace = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
    Import-Module (Join-Path $PSScriptRoot 'OmniTestFixtures.psm1') -Force
    function New-GpuImageWheel([string] $Path, [string] $Bin) {
        $archive = [IO.Compression.ZipFile]::Open($Path, [IO.Compression.ZipArchiveMode]::Create)
        try {
            foreach ($name in Get-GpuChainDllName) {
                $inputStream = [IO.File]::OpenRead((Join-Path $Bin $name))
                $outputStream = $archive.CreateEntry("onnxruntime/capi/$name").Open()
                try { $inputStream.CopyTo($outputStream) } finally { $inputStream.Dispose(); $outputStream.Dispose() }
            }
            foreach ($name in 'LICENSE', 'ThirdPartyNotices.txt') {
                $writer = [IO.StreamWriter]::new($archive.CreateEntry("onnxruntime/$name").Open())
                try { $writer.Write('original wheel text') } finally { $writer.Dispose() }
            }
        } finally { $archive.Dispose() }
    }
}

Describe 'Windows GPU image wheel proof' {
    BeforeAll {
        function Set-ChainDll([string] $Name, [int] $Marker, [bool] $Arm = $false) {
            New-GpuImagePe -Path (Join-Path $bin $Name) -Marker $Marker -Arm $Arm
        }
        # The proof over this case's fixture; reads the variables BeforeEach set for the running test.
        function Get-ImageProofError([string] $Provider) {
            Get-ThrowMessage { Assert-WindowsGpuImage -Provider $Provider -Workspace $script:workspace -OxidantDir $oxidant -OnnxRoot (Split-Path $bin) -WheelDir $wheels }
        }
    }

    BeforeEach {
        $caseRoot = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
        $oxidant = Join-Path $caseRoot 'oxidant'
        $bin = Join-Path $caseRoot 'onnx\bin'
        $wheels = Join-Path $caseRoot 'wheels'
        New-GpuOxidantFixture -Oxidant $oxidant -Bin $bin
        New-Item -ItemType Directory -Force -Path $wheels | Out-Null
        $marker = 1
        foreach ($name in Get-GpuChainDllName) {
            New-GpuImagePe -Path (Join-Path $bin $name) -Marker $marker
            $marker++
        }
        New-GpuImageWheel -Path (Join-Path $wheels 'onnxruntime_gpu-1.2.3-cp315-cp315-win_amd64.whl') -Bin $bin
    }

    It 'requires the DirectML core, bridge and runtime to match its wheel and rejects wrong architecture' {
        Get-ImageProofError directml | Should -Be ''
        Set-ChainDll 'onnxruntime_providers_shared.dll' 9
        Get-ImageProofError directml | Should -Match 'differs from the matching wheel'
        Set-ChainDll 'onnxruntime_providers_shared.dll' 2
        Set-ChainDll 'DirectML.dll' 9
        Get-ImageProofError directml | Should -Match 'DirectML runtime differs'
        Set-ChainDll 'DirectML.dll' 4 -Arm $true
        (Get-PeFileMachine -Path (Join-Path $bin 'DirectML.dll')) | Should -Be 43620
        Get-ImageProofError directml | Should -Match 'PE machine'
    }

    It 'requires CUDA and the bridge to match the same wheel' {
        Get-ImageProofError cuda | Should -Be ''
        $lib = Join-Path (Split-Path $bin) 'lib'
        New-Item -ItemType Directory -Path $lib | Out-Null
        Move-Item -LiteralPath (Join-Path $bin 'onnxruntime_providers_cuda.dll') -Destination $lib
        Get-ImageProofError cuda | Should -Be ''
        New-GpuImagePe -Path (Join-Path $lib 'onnxruntime_providers_cuda.dll') -Marker 9
        Get-ImageProofError cuda | Should -Match 'differs from the matching wheel'
    }
}
