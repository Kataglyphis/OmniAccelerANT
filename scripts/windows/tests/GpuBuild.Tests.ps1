#requires -Version 7.0

Describe 'Windows GPU preflight' {
    BeforeAll {
        Import-Module (Join-Path $PSScriptRoot '..\modules\WindowsGpuBuild.Common.psm1') -Force
        $script:workspace = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
        Import-Module (Join-Path $PSScriptRoot 'OmniTestFixtures.psm1') -Force
        Import-Module (Join-Path $PSScriptRoot '..\..\..\third_party\ANTfrastructure\windows\scripts\tests\TestHarness.psm1') -Function Invoke-WithTestFunction -ErrorAction Stop
        function Get-CandidateError([string] $Runner) { Get-ThrowMessage { Assert-WindowsInstallerCandidate -RunnerDir $Runner } }
        function New-CandidateDir([string] $Name) {
            $path = Join-Path $TestDrive $Name
            New-Item -ItemType Directory -Force -Path $path | Out-Null
            return $path
        }
        function Read-RepoText([string] $Relative) { return Get-Content -LiteralPath (Join-Path $script:workspace $Relative) -Raw }
    }

    BeforeEach {
        $script:oldCopy = Get-Item Function:\global:Copy-ChainOrtBeside -ErrorAction SilentlyContinue
        $script:oldLicense = Get-Item Function:\global:Copy-OrtWheelLicenses -ErrorAction SilentlyContinue
        $script:oldRuntimeFile = Get-Item Function:\global:Get-ChainOrtRuntimeFile -ErrorAction SilentlyContinue
        $oxidant = Join-Path $TestDrive 'oxidant'
        $bin = Join-Path $TestDrive 'onnx\bin'
        New-GpuOxidantFixture -Oxidant $oxidant -Bin $bin
        foreach ($name in Get-GpuChainDllName) {
            Set-Content -LiteralPath (Join-Path $bin $name) -Value 'fixture'
        }
        function global:Copy-ChainOrtBeside { param($RequiredProvider) }
        function global:Copy-OrtWheelLicenses { param($ProviderDll, $DirectMlDll) }
        function global:Get-ChainOrtRuntimeFile {
            param($OnnxRoot, $Name)
            foreach ($directory in 'bin', 'lib') {
                $file = Join-Path $OnnxRoot "$directory\$Name"
                if (Test-Path -LiteralPath $file -PathType Leaf) { return $file }
            }
            throw "Required ONNX Runtime DLL $Name is missing from $OnnxRoot"
        }
    }

    AfterEach {
        Remove-Item Function:\global:Copy-ChainOrtBeside, Function:\global:Copy-OrtWheelLicenses, Function:\global:Get-ChainOrtRuntimeFile -ErrorAction SilentlyContinue
        if ($script:oldCopy) { Set-Item Function:\global:Copy-ChainOrtBeside -Value $script:oldCopy.ScriptBlock }
        if ($script:oldLicense) { Set-Item Function:\global:Copy-OrtWheelLicenses -Value $script:oldLicense.ScriptBlock }
        if ($script:oldRuntimeFile) { Set-Item Function:\global:Get-ChainOrtRuntimeFile -Value $script:oldRuntimeFile.ScriptBlock }
    }

    It 'keeps the CPU path independent of the new GPU capabilities' {
        Get-ThrowMessage { Assert-WindowsGpuBuild -Provider cpu -Workspace $script:workspace -OxidantDir 'missing' } | Should -Be ''
    }

    It 'requires no built-in MSIX packaging for either GPU provider' {
        Get-ThrowMessage { Assert-WindowsGpuPackagingMode -Provider cpu } | Should -Be ''
        foreach ($provider in 'cuda', 'directml') {
            Get-ThrowMessage { Assert-WindowsGpuPackagingMode -Provider $provider } | Should -Match 'require -SkipMsixPackaging'
            Get-ThrowMessage { Assert-WindowsGpuPackagingMode -Provider $provider -SkipMsixPackaging } | Should -Be ''
        }
    }

    It 'rejects GPU-marked runners and CUDA DLLs before host packaging' {
        $runner = New-CandidateDir 'candidate'
        $exe = Join-Path $runner 'omni_accelerant.exe'
        [IO.File]::WriteAllBytes($exe, [Text.Encoding]::ASCII.GetBytes('ordinary CPU runner'))
        Get-CandidateError $runner | Should -Be ''
        foreach ($provider in 'cuda', 'directml') {
            $bytes = [Text.Encoding]::ASCII.GetBytes(('x' * 65530) + "OMNI_ACCELERANT_GPU_VARIANT_${provider}_V1")
            [IO.File]::WriteAllBytes($exe, $bytes)
            Get-CandidateError $runner | Should -Match 'GPU-marked runner'
        }
        [IO.File]::WriteAllBytes($exe, [Text.Encoding]::ASCII.GetBytes('ordinary CPU runner'))
        Set-Content -LiteralPath (Join-Path $runner 'onnxruntime_providers_cuda.dll') -Value 'fixture'
        Get-CandidateError $runner | Should -Match 'CUDA runner'
    }

    It 'checks the executable before creating installer outputs' {
        $packager = Read-RepoText 'scripts\windows\Package-OmniAccelerANT.ps1'
        Test-TextBefore -Text $packager -First 'Assert-WindowsInstallerCandidate -RunnerDir $AppDir' -Later 'New-AppMsi', 'New-AppMsix' | Should -Be $true
    }

    It 'publishes GPU installer candidates only after both finished-package checks' {
        $packager = Read-RepoText 'scripts\windows\Package-OmniAccelerANT.ps1'
        $publish = 'Move-Item -LiteralPath $outRoot -Destination $gpuDestination'
        Test-TextBefore -Text $packager -First 'Assert-PackageBinary -Path "$base.msi"' -Later 'Assert-PackageBinary -Path "$base.msix"' | Should -Be $true
        Test-TextBefore -Text $packager -First 'Assert-PackageBinary -Path "$base.msix"' -Later $publish | Should -Be $true
        # The hub's resolver accepts only MSI, MSIX and the test certificate, so wix's debug database must not ship.
        Test-TextBefore -Text $packager -First "Get-ChildItem -LiteralPath `$outRoot -Filter '*.wixpdb' -File | Remove-Item -Force" -Later $publish | Should -Be $true
        $packager.Contains('unverified-omni-windows-x64-$vendor-installers') | Should -Be $true
        $packager.Contains('.pending-omni-$vendor-') | Should -Be $true
    }

    It 'accepts only an explicit matching x64 GPU installer candidate' {
        Invoke-WithTestFunction -Name Resolve-RunnerOrtLicense -Definition { param($RunnerDir, $RequiredProvider, [switch]$RequireDirectMl) } -Body {
            $runner = New-CandidateDir 'installer-candidate'
            foreach ($name in 'oxidant.dll', 'ort-chain-stamp.json', 'onnxruntime_providers_shared.dll', 'DirectML.dll') {
                Set-Content -LiteralPath (Join-Path $runner $name) -Value $name
            }
            Set-Content -LiteralPath (Join-Path $runner 'omni_accelerant.exe') -Value 'OMNI_ACCELERANT_GPU_VARIANT_directml_V1'
            Get-CandidateError $runner | Should -Match 'GPU-marked runner'
            Get-ThrowMessage { Assert-WindowsInstallerCandidate -RunnerDir $runner -Provider directml -Arch arm64 } | Should -Match 'require x64'
            Get-ThrowMessage { Assert-WindowsInstallerCandidate -RunnerDir $runner -Provider cuda -Arch x64 } | Should -Match 'not the requested'
            Get-ThrowMessage { Assert-WindowsInstallerCandidate -RunnerDir $runner -Provider directml -Arch x64 } | Should -Be ''
            Remove-Item -LiteralPath (Join-Path $runner 'DirectML.dll')
            Get-ThrowMessage { Assert-WindowsInstallerCandidate -RunnerDir $runner -Provider directml -Arch x64 } | Should -Match 'missing DirectML.dll'
        }
    }

    It 'defaults to auto, the CPU package whose runner leaves the device to the core' {
        $driver = Read-RepoText 'scripts\windows\Build-Windows.ps1'
        $driver.Contains("[ValidateSet('auto', 'cpu', 'cuda', 'directml')][string] `$OrtProvider = 'auto'") | Should -Be $true
        Test-TextBefore -Text $driver -First "if (`$OrtProvider -eq 'auto') { `$OrtProvider = 'cpu' }" -Later 'Assert-WindowsGpuBuild -Provider $OrtProvider' | Should -Be $true
        $driver.Contains('"-DOMNI_WINDOWS_ORT_PROVIDER=$OrtDevice"') | Should -Be $true
    }

    It 'preflights before initializing either compiler cache' {
        $driver = Read-RepoText 'scripts\windows\Build-Windows.ps1'
        Test-TextBefore -Text $driver -First 'Assert-WindowsGpuBuild -Provider $OrtProvider' -Later 'Initialize-BuildCacheEnvironment', 'Restore-CiCompilerCache' | Should -Be $true
    }

    It 'gates every GPU preset after the host sync even when errors may continue' {
        $driver = Read-RepoText 'scripts\windows\Build-Windows.ps1'
        $proof = $driver.IndexOf('-StepName "Verify GPU Delivery" -Critical')
        $check = $driver.IndexOf('Assert-WindowsGpuDelivery -SourceDir')
        Test-TextBefore -Text $driver -First 'Sync-FastLocalArtifactsToHost -Context' -Later '-StepName "Verify GPU Delivery" -Critical' | Should -Be $true
        ($proof -ge 0 -and $proof -lt $check) | Should -Be $true
        Test-TextBefore -Text $driver -First 'Assert-WindowsGpuDelivery -SourceDir' -Later 'if (-not $gpuDelivered)' | Should -Be $true
        $driver.Substring($proof, $check - $proof).Contains('foreach ($currentPreset in $presetsToRun)') | Should -Be $true
    }

    It 'requires a delivered CUDA provider and re-proves both source and host' {
        $script:gpuProofPaths = [System.Collections.Generic.List[string]]::new()
        try {
            Invoke-WithTestFunction -Name Resolve-RunnerOrtLicense -Definition { param($RunnerDir, $RequiredProvider, [switch]$RequireDirectMl) $script:gpuProofPaths.Add($RunnerDir) } -Body {
            $source = Join-Path $TestDrive 'cuda-source'
            $hostDir = Join-Path $TestDrive 'cuda-host'
            New-Item -ItemType Directory -Force -Path $source, $hostDir | Out-Null
            foreach ($name in 'omni_accelerant.exe', 'oxidant.dll', 'ort-chain-stamp.json', 'onnxruntime_providers_shared.dll', 'onnxruntime_providers_cuda.dll') {
                $content = if ($name -eq 'omni_accelerant.exe') { 'OMNI_ACCELERANT_GPU_VARIANT_cuda_V1' } else { $name }
                Set-Content -LiteralPath (Join-Path $source $name) -Value $content
                Copy-Item -LiteralPath (Join-Path $source $name) -Destination $hostDir
            }
            Get-ThrowMessage { Assert-WindowsGpuDelivery -SourceDir $source -DestinationDir $hostDir -Provider cuda } | Should -Be ''
            @($script:gpuProofPaths).Count | Should -Be 2
            Remove-Item -LiteralPath (Join-Path $hostDir 'onnxruntime_providers_cuda.dll')
            Get-ThrowMessage { Assert-WindowsGpuDelivery -SourceDir $source -DestinationDir $hostDir -Provider cuda } | Should -Match 'missing the CUDA provider'
            }
        } finally {
            Remove-Variable -Name gpuProofPaths -Scope Script -ErrorAction SilentlyContinue
        }
    }

    It 'accepts CUDA only when the runtime and shared APIs are present' {
        Get-ThrowMessage { Assert-WindowsGpuBuild -Provider cuda -Workspace $script:workspace -OxidantDir $oxidant -OnnxRoot (Split-Path $bin) } | Should -Be ''
        Get-ThrowMessage { Assert-WindowsGpuBuild -Provider CUDA -Workspace $script:workspace -OxidantDir $oxidant -OnnxRoot (Split-Path $bin) } | Should -Be ''
        Remove-Item -LiteralPath (Join-Path $bin 'onnxruntime_providers_shared.dll')
        Get-ThrowMessage { Assert-WindowsGpuBuild -Provider cuda -Workspace $script:workspace -OxidantDir $oxidant -OnnxRoot (Split-Path $bin) } | Should -Match 'is missing'
    }

    It 'requires newer hub staging and wheel matching APIs' {
        function global:Copy-ChainOrtBeside { param($OnnxRoot) }
        Get-ThrowMessage { Assert-WindowsGpuBuild -Provider cuda -Workspace $script:workspace -OxidantDir $oxidant -OnnxRoot (Split-Path $bin) } | Should -Match 'pinned ANTfrastructure'
        function global:Copy-ChainOrtBeside { param($RequiredProvider) }
        function global:Copy-OrtWheelLicenses { param($OrtDll) }
        Get-ThrowMessage { Assert-WindowsGpuBuild -Provider cuda -Workspace $script:workspace -OxidantDir $oxidant -OnnxRoot (Split-Path $bin) } | Should -Match 'pinned ANTfrastructure'
    }

    It 'requires DirectML and the advertised DirectML capability' {
        Get-ThrowMessage { Assert-WindowsGpuBuild -Provider directml -Workspace $script:workspace -OxidantDir $oxidant -OnnxRoot (Split-Path $bin) } | Should -Be ''
        function global:Copy-OrtWheelLicenses { param($ProviderDll) }
        Get-ThrowMessage { Assert-WindowsGpuBuild -Provider directml -Workspace $script:workspace -OxidantDir $oxidant -OnnxRoot (Split-Path $bin) } | Should -Match 'DirectMlDll'
        function global:Copy-OrtWheelLicenses { param($ProviderDll, $DirectMlDll) }
        Remove-Item -LiteralPath (Join-Path $bin 'DirectML.dll')
        Get-ThrowMessage { Assert-WindowsGpuBuild -Provider directml -Workspace $script:workspace -OxidantDir $oxidant -OnnxRoot (Split-Path $bin) } | Should -Match 'is missing'
        Set-Content -LiteralPath (Join-Path $oxidant 'crates\inference\Cargo.toml') -Value @('[package]', 'name = "old"')
        Get-ThrowMessage { Assert-WindowsGpuBuild -Provider directml -Workspace $script:workspace -OxidantDir $oxidant -OnnxRoot (Split-Path $bin) } | Should -Match 'does not support strict'
    }

    It 'checks image architecture and selected wheel members before building' {
        $oldArch = Get-Item Function:\global:Assert-PeTargetMachine -ErrorAction SilentlyContinue
        $script:gpuImageProof = @{}
        function global:Assert-PeTargetMachine { param($Path, $Arch, $Context) $script:gpuImageProof.Arch = $Arch; $script:gpuImageProof.Paths = $Path }
        function global:Copy-OrtWheelLicenses {
            param($OrtDll, $WheelDir, $Destination, $ProviderDll, $DirectMlDll)
            $script:gpuImageProof.Core = $OrtDll
            $script:gpuImageProof.Provider = @($ProviderDll | Where-Object { $null -ne $_ })
            $script:gpuImageProof.Scratch = $Destination
            $script:gpuImageProof.DirectMl = $DirectMlDll
            if ($script:gpuImageProof.Reject) { throw 'wheel mismatch' }
        }
        try {
            foreach ($provider in 'cuda', 'directml') {
                Get-ThrowMessage { Assert-WindowsGpuImage -Provider $provider -Workspace $script:workspace -OxidantDir $oxidant -OnnxRoot (Split-Path $bin) -WheelDir 'wheel-store' -ScratchRoot $TestDrive } | Should -Be ''
                $script:gpuImageProof.Arch | Should -Be 'amd64'
                (Split-Path $script:gpuImageProof.Core -Leaf) | Should -Be 'onnxruntime.dll'
                if ($provider -eq 'cuda') {
                    @($script:gpuImageProof.Provider | ForEach-Object { Split-Path $_ -Leaf }) -join ',' | Should -Be 'onnxruntime_providers_shared.dll,onnxruntime_providers_cuda.dll'
                } else {
                    @($script:gpuImageProof.Provider | ForEach-Object { Split-Path $_ -Leaf }) -join ',' | Should -Be 'onnxruntime_providers_shared.dll'
                    (Split-Path $script:gpuImageProof.DirectMl -Leaf) | Should -Be 'DirectML.dll'
                }
                Test-Path -LiteralPath $script:gpuImageProof.Scratch | Should -Be $false
            }
            $script:gpuImageProof.Reject = $true
            Get-ThrowMessage { Assert-WindowsGpuImage -Provider cuda -Workspace $script:workspace -OxidantDir $oxidant -OnnxRoot (Split-Path $bin) -WheelDir 'wheel-store' -ScratchRoot $TestDrive } | Should -Match 'wheel mismatch'
            Test-Path -LiteralPath $script:gpuImageProof.Scratch | Should -Be $false
        } finally {
            Remove-Item Function:\global:Assert-PeTargetMachine -ErrorAction SilentlyContinue
            if ($oldArch) { Set-Item Function:\global:Assert-PeTargetMachine -Value $oldArch.ScriptBlock }
            Remove-Variable -Name gpuImageProof -Scope Script -ErrorAction SilentlyContinue
        }
    }

    It 'keeps the Windows GPU candidates x64, separately labelled and preflighted' {
        $workflow = Read-RepoText '.github\workflows\windows-gpu-candidates.yml'
        $workflow.Contains('options: [all, nvidia, amd]') | Should -Be $true
        @([regex]::Matches($workflow, '(?m)^\s+default: all\r?$')).Count | Should -Be 2
        $workflow | Should -Not -Match '(?m)^concurrency:'
        $workflow.Contains('group: omni-windows-gpu-${{ github.ref }}-${{ github.workflow }}-${{ needs.preflight.outputs.selection }}-${{ needs.preflight.outputs.scope }}-${{ matrix.vendor }}') | Should -Be $true
        $workflow.Contains('matrix: ${{ fromJSON(needs.preflight.outputs.matrix) }}') | Should -Be $true
        $workflow.Contains('--windows-matrix $env:GPU_VENDOR') | Should -Be $true
        $workflow.Contains('--scope $env:CALLER_SCOPE') | Should -Be $true
        $workflow.Contains('winarm64') | Should -Be $false
        $workflow.Contains('unverified-omni-windows-x64-${{ matrix.vendor }}-runner') | Should -Be $true
        $workflow | Should -Match 'name: unverified-omni-windows-x64-\$\{\{ matrix\.vendor \}\}-runner-\$\{\{ needs\.preflight\.outputs\.selection \}\}-\$\{\{ needs\.preflight\.outputs\.scope \}\}-attempt-\$\{\{ github\.run_attempt \}\}\s+overwrite: false'
        $workflow | Should -Match 'name: unverified-omni-windows-x64-\$\{\{ matrix\.vendor \}\}-installers-\$\{\{ needs\.preflight\.outputs\.selection \}\}-\$\{\{ needs\.preflight\.outputs\.scope \}\}-attempt-\$\{\{ github\.run_attempt \}\}\s+overwrite: false'
        Test-TextOrder -Text $workflow -Marker 'Test-WindowsGpuPins.ps1', 'prepare-windows-container-host@', 'Test-WindowsGpuImage.ps1', 'Build-Windows.ps1', 'actions/upload-artifact@' | Should -Be $true
        Test-TextOrder -Text $workflow -Marker 'Build-Windows.ps1', 'Package-OmniAccelerANT.ps1', 'Test-OmniAccelerANTInstallers.ps1', 'name: unverified-omni-windows-x64-${{ matrix.vendor }}-installers' | Should -Be $true
    }
}

Describe 'Windows installer identity per variant' {
    BeforeAll {
        Import-Module (Join-Path $PSScriptRoot '..\modules\WindowsGpuBuild.Common.psm1') -Force
        Import-Module (Join-Path $PSScriptRoot 'OmniTestFixtures.psm1') -Force
        $script:workspace = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
        function Read-RepoText([string] $Relative) { return Get-Content -LiteralPath (Join-Path $script:workspace $Relative) -Raw }
        $script:base = Get-PubspecMsixIdentityName -RepoRoot $script:workspace
    }

    It 'derives one distinct identity per variant from msix_config, the CPU one unchanged' {
        # Pinned on purpose: a moved UpgradeCode stops the next MSI from replacing an installed one.
        $script:base | Should -BeExactly 'Kataglyphis.OmniAccelerANT'
        $expected = @{
            cpu      = @('', 'OmniAccelerANT', '7E6859A3-9C3F-4967-96D4-67F653221E21', 'Kataglyphis.OmniAccelerANT')
            cuda     = @('nvidia', 'OmniAccelerANT NVIDIA', '82C688A9-7872-46EA-83B8-8B75299C2371', 'Kataglyphis.OmniAccelerANT.NVIDIA')
            directml = @('amd', 'OmniAccelerANT AMD', '62423E45-AB06-4CB3-824D-98EC456032AE', 'Kataglyphis.OmniAccelerANT.AMD')
        }
        foreach ($provider in $expected.Keys) {
            $identity = Get-WindowsInstallerIdentity -Provider $provider -IdentityName $script:base
            @($identity.Vendor, $identity.ProductName, $identity.UpgradeCode, $identity.MsixName) | Should -Be $expected[$provider]
            # An MSIX package name: 3 to 50 letters, digits, dots and dashes.
            $identity.MsixName | Should -Match '^[A-Za-z0-9.-]{3,50}$'
            if ($identity.Vendor) {
                (Get-WindowsInstallerIdentity -Vendor $identity.Vendor -IdentityName $script:base).Provider | Should -Be $provider
            }
        }
        $all = @($expected.Keys | ForEach-Object { Get-WindowsInstallerIdentity -Provider $_ -IdentityName $script:base })
        foreach ($field in 'ProductName', 'UpgradeCode', 'MsixName') { @($all.$field | Sort-Object -Unique).Count | Should -Be 3 }
        Get-ThrowMessage { Get-WindowsInstallerIdentity -Vendor intel -IdentityName $script:base } | Should -Not -Be ''
    }

    It 'leaves the identity out of the installer templates and the checks' {
        $wxs = Read-RepoText 'scripts\windows\installer\omni-accelerant.wxs'
        $wxs.Contains("UpgradeCode='`$(var.UpgradeCode)'") | Should -Be $true
        $wxs | Should -Not -Match '[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-'
        $wxs.Contains("Key='Software\Kataglyphis\`$(var.ProductName)'") | Should -Be $true
        $wxs.Contains("Name='`$(var.ProductName)' Description=") | Should -Be $true
        $manifest = Read-RepoText 'scripts\windows\installer\AppxManifest.xml'
        $manifest.Contains('<Identity Name="__IDENTITY_NAME__"') | Should -Be $true
        @([regex]::Matches($manifest, '__DISPLAY_NAME__')).Count | Should -Be 2
        $manifest.Contains('Kataglyphis.') | Should -Be $false
        foreach ($relative in 'scripts\windows\Package-OmniAccelerANT.ps1', 'scripts\windows\Test-OmniAccelerANTInstallers.ps1', 'scripts\windows\Test-GpuPackageCpu.ps1') {
            $text = Read-RepoText $relative
            $text.Contains('Get-WindowsInstallerIdentity') | Should -Be $true
            $text | Should -Not -Match "Kataglyphis\.OmniAccelerANT|'nvidia'|'amd'|-ProductName 'OmniAccelerANT'|\`$product = 'OmniAccelerANT'"
        }
        $packager = Read-RepoText 'scripts\windows\Package-OmniAccelerANT.ps1'
        $packager.Contains('-WixVariables @{ UpgradeCode = $identity.UpgradeCode }') | Should -Be $true
        $packager.Contains("'__IDENTITY_NAME__' = `$identity.MsixName; '__DISPLAY_NAME__' = `$identity.ProductName") | Should -Be $true
        $packager.Contains('-RootDirectoryName $identity.ProductName') | Should -Be $true
        (Read-RepoText 'scripts\windows\Test-GpuPackageCpu.ps1').Contains('-Vendor $env:GPU_VENDOR') | Should -Be $true
        (Read-RepoText 'scripts\windows\Test-GpuPackageCpu.ps1').Contains('-OrtProvider $provider -CheckOnnx') | Should -Be $true
        (Read-RepoText 'scripts\windows\Test-OmniAccelerANTInstallers.ps1').Contains('Get-WindowsInstallerIdentity -Provider $OrtProvider ') | Should -Be $true
        (Read-RepoText '.github\workflows\windows-gpu-candidates.yml').Contains("Test-OmniAccelerANTInstallers.ps1 -Msi `"`$dir/*.msi`" -Msix `"`$dir/*.msix`" -Arch x64 -OrtProvider '`${{ matrix.provider }}'") | Should -Be $true
    }

    It 'passes the variant values through to WiX and the MSIX manifest' {
        . (Join-Path $PSScriptRoot '..\Resolve-BuildModule.ps1')
        Import-BuildModule @('WindowsBuild.Common', 'WindowsMsix.Common', 'WindowsMsix.Signing', 'WindowsAppInstallers.Common')
        $app = Join-Path $TestDrive 'app'
        $null = New-Item -ItemType Directory -Force -Path $app
        Set-Content -LiteralPath (Join-Path $app 'omni_accelerant.exe') -Value 'fixture'
        $plan = [pscustomobject]@{ AppDir = $app; Arch = 'x64'; WorkDir = (Join-Path $TestDrive 'work'); Msi = (Join-Path $TestDrive 'o.msi'); Msix = (Join-Path $TestDrive 'o.msix'); Fragment = (Join-Path $TestDrive 'f.wxs') }
        Mock -ModuleName WindowsAppInstallers.Common Invoke-MsiPackage { $script:wix = $WixVariables }
        Mock -ModuleName WindowsAppInstallers.Common Invoke-MsixPackage { $script:tokens = $TokenMap }
        Mock -ModuleName WindowsAppInstallers.Common New-TestSigningCertificate { }
        Mock -ModuleName WindowsAppInstallers.Common Get-Item { [pscustomobject]@{ Length = 0 } }
        New-AppMsi -Context ([pscustomobject]@{}) -Plan $plan -ExeName 'omni_accelerant.exe' -WxsFile 'x.wxs' -ProductName 'P' -Version '1.2.3' -WixVariables @{ UpgradeCode = 'U' }
        $script:wix.UpgradeCode | Should -Be 'U'
        New-AppMsix -Context ([pscustomobject]@{}) -Plan $plan -ManifestTemplate 'm.xml' -LogoPath 'l.png' -Version '1.2.3.0' -TokenMap @{ '__IDENTITY_NAME__' = 'I' }
        @($script:tokens['__IDENTITY_NAME__'], $script:tokens['__PUBLISHER__'], $script:tokens['__ARCH__']) | Should -Be @('I', 'CN=Kataglyphis', 'x64')
        # A caller cannot replace the signer the package is checked against.
        Get-ThrowMessage { New-AppMsix -Context ([pscustomobject]@{}) -Plan $plan -ManifestTemplate 'm.xml' -LogoPath 'l.png' -Version '1.2.3.0' -TokenMap @{ '__PUBLISHER__' = 'CN=Other' } } | Should -Not -Be ''
    }
}
