#requires -Version 7.0

# This guards shared module wiring and byte validation; it does not install MSI or MSIX packages.
BeforeAll {
    function Get-SiblingScriptAst([string] $Relative) {
        return Get-TestScriptAst -ScriptPath (Join-Path $PSScriptRoot (Join-Path '..' $Relative))
    }
    function Get-ScriptCommandCount([object] $Ast, [string] $Name, [string] $TextPattern = '') {
        $commands = @(Get-TestAstCommands -Ast $Ast -Name $Name)
        return @($commands | Where-Object { -not $TextPattern -or $_.Extent.Text -match $TextPattern }).Count
    }
    function Get-ScriptFunctionCount([object] $Ast, [string] $Name) {
        return @(Get-TestFunctionNames -Ast $Ast | Where-Object { $_ -eq $Name }).Count
    }
    function Assert-InstallerChecksUseHubRunner {
        foreach ($relative in 'Test-OmniAccelerANTInstallers.ps1', 'observant/Test-ObservANTWindows.ps1', 'observant/Test-ObservANTMsix.ps1') {
            $scriptAst = Get-SiblingScriptAst $relative
            Get-ScriptCommandCount $scriptAst 'Import-BuildModule' 'WindowsSmokeTest\.Common' | Should -Be 1
            Get-ScriptCommandCount $scriptAst 'Initialize-SmokeTestRun' | Should -Be 1
            (Get-ScriptCommandCount $scriptAst 'Assert-Test') -gt 0 | Should -Be $true
            (Get-ScriptCommandCount $scriptAst 'Get-SmokeTestSummary') -gt 0 | Should -Be $true
            Get-ScriptFunctionCount $scriptAst 'Test-Check' | Should -Be 0
        }
    }
    function Assert-PackagerLicenseWiring([string] $Relative, [string] $Notice, [string] $OrtSource, [string] $OrtText) {
        $ast = Get-SiblingScriptAst $Relative
        $plan = @(Get-TestAstCommands -Ast $ast -Name 'New-AppInstallerPlan')
        Get-CommandTextCount $plan -Contains "-LicenseFile (Join-Path `$repoRoot 'LICENSE')" | Should -Be 1
        $folder = @(Get-TestAstCommands -Ast $ast -Name 'Assert-AppFolderLicense')
        Get-CommandTextCount $folder -Contains "-Notice '$Notice'", '-RepoRoot $repoRoot' | Should -Be 1
        Test-CommandAfter $plan[0] $folder[0] | Should -Be $true
        # The plan lists the folder's texts, so ONNX Runtime's are there and proved before it.
        $source = @(Get-TestAstCommands -Ast $ast -Name $OrtSource)
        Get-CommandTextCount $source -Contains $OrtText | Should -Be 1
        Test-CommandAfter $plan[0] $source[0] | Should -Be $true
        Get-ScriptCommandCount $ast 'Copy-OrtWheelLicenses' | Should -Be ([int]($OrtSource -eq 'Copy-OrtWheelLicenses'))
        $checks = @(Get-TestAstCommands -Ast $ast -Name 'Assert-AppInstallerLicense')
        foreach ($installer in 'Msi', 'Msix') {
            $built = @(Get-TestAstCommands -Ast $ast -Name @{ Msi = 'New-AppMsi'; Msix = 'New-ReleaseMsix' }[$installer])
            $check = @($checks | Where-Object { $_.Extent.Text -ceq "Assert-AppInstallerLicense -Plan `$plan -Path `$plan.$installer" })
            "$($built.Count) $($check.Count)" | Should -Be '1 1'
            Test-CommandAfter $check[0] $built[0] | Should -Be $true
        }
        # Only the shared check verifies a package.
        foreach ($name in 'Assert-PackageLicenses', 'Assert-MsiPackageLicense', 'Assert-PackageLicense', 'Assert-OrtWheelLicensesInPackage') { Get-ScriptCommandCount $ast $name | Should -Be 0 }
    }
    function Assert-GpuPackageByteCheck {
        $ast = Get-TestScriptAst -ScriptPath (Join-Path $PSScriptRoot '..\Package-OmniAccelerANT.ps1')
        $text = $ast.Extent.Text
        foreach ($name in 'onnxruntime.dll', 'onnxruntime_providers_shared.dll', 'onnxruntime_providers_cuda.dll', 'onnxruntime-genai-cuda.dll', 'ort-chain-stamp.json', 'omni_accelerant.exe', 'oxidant.dll') {
            $text.Contains("'$name'") | Should -Be $true
        }
        # A GPU package proves the DNNL files and vcomp140.dll byte for byte too, and its provider set includes DNNL.
        $text.Contains("foreach (`$optional in 'DirectML.dll', 'onnxruntime-genai.dll', 'onnxruntime_providers_dnnl.dll', 'dnnl.dll', 'vcomp140.dll')") | Should -Be $true
        $text.Contains("[ValidateSet('cpu', 'cuda', 'directml')][string]`$OrtProvider = 'cpu'") | Should -Be $true
        $text.Contains("Resolve-BuildModule -Name 'WindowsPackageBinary.Common'") | Should -Be $true
        $text.Contains('"$base-$vendor"') | Should -Be $true
        $checks = @(Get-TestAstCommands -Ast $ast -Name 'Assert-PackagePayload')
        $checks.Count | Should -Be 2
        Get-CommandTextCount $checks -Contains '"$base.msi"', '-File $gpuFiles', '-MsiRoot APPLICATIONFOLDER -MsiRootName $identity.ProductName' | Should -Be 1
        Get-CommandTextCount $checks -Contains '"$base.msix"', '-File $gpuFiles' | Should -Be 1
        $proofs = @(Get-TestAstCommands -Ast $ast -Name 'Assert-WindowsInstallerCandidate')
        $proofs.Count | Should -Be 3
        Test-CommandAfter $proofs[1] $checks[0] | Should -Be $true
        Test-CommandAfter $proofs[2] $checks[1] | Should -Be $true
    }
}

Describe 'Installer shared Windows checks' {
    BeforeAll {
        Import-Module (Join-Path $PSScriptRoot 'OmniTestFixtures.psm1') -Force
        . (Join-Path $PSScriptRoot '..\Resolve-BuildModule.ps1')
        Import-BuildModule @('WindowsTargetArch.Common', 'WindowsSmokeTest.Common')
        Import-Module (Join-Path $PSScriptRoot '..\..\..\third_party\ANTfrastructure\windows\scripts\tests\TestHarness.psm1') -Function Get-TestScriptAst, Get-TestAstCommands, Assert-TestAstCommand, Get-TestFunctionNames, New-TestPeFile, New-TestZipFile -ErrorAction Stop
    }

    It 'parses and calls the shared target facts and PE reader' {
        $ast = Get-TestScriptAst -ScriptPath (Join-Path $PSScriptRoot '..\Test-OmniAccelerANTInstallers.ps1')
        Get-ScriptCommandCount $ast 'Import-BuildModule' 'WindowsTargetArch\.Common' | Should -Be 1
        Get-ScriptCommandCount $ast 'Get-PeMachineType' | Should -Be 1
        Get-ScriptCommandCount $ast 'Get-PeFileMachine' | Should -Be 1
        Get-ScriptFunctionCount $ast 'Get-PeMachine' | Should -Be 0
    }

    It 'reads x64 and arm64 target facts and rejects a malformed binary' {
        Get-PeMachineType -Arch x64 | Should -Be 0x8664
        Get-PeMachineType -Arch arm64 | Should -Be 0xAA64
        $path = Join-Path $TestDrive 'fixture.exe'
        New-TestPeFile -Path $path -Machine 0x8664
        Get-PeFileMachine -Path $path | Should -Be 0x8664
        $bytes = [IO.File]::ReadAllBytes($path)
        $bytes[0x40] = 0
        [IO.File]::WriteAllBytes($path, $bytes)
        $message = try { Get-PeFileMachine -Path $path | Out-Null; '' } catch { $_.Exception.Message }
        ($message -match 'not a PE file') | Should -Be $true
    }

    It 'uses the hub assertion runner in all three installer checks' { Assert-InstallerChecksUseHubRunner }

    It 'installs and removes both MSIs through the hub''s msiexec call' {
        foreach ($relative in 'Test-OmniAccelerANTInstallers.ps1', 'observant/Test-ObservANTWindows.ps1') {
            $ast = Get-SiblingScriptAst $relative
            Get-ScriptCommandCount $ast 'Invoke-Msiexec' | Should -Be 2
            Get-ScriptCommandCount $ast 'Start-Process' 'msiexec' | Should -Be 0
        }
    }

    It 'installs and removes both MSIX packages through the hub''s check' {
        foreach ($relative in 'Test-OmniAccelerANTInstallers.ps1', 'observant/Test-ObservANTMsix.ps1') {
            $ast = Get-SiblingScriptAst $relative
            Get-ScriptCommandCount $ast 'Assert-MsixInstall' | Should -Be 1
            foreach ($own in 'Add-AppxPackage', 'Remove-AppxPackage', 'Import-Certificate') { Get-ScriptCommandCount $ast $own | Should -Be 0 }
        }
    }

    It 'refuses a -testcert.cer that did not sign the MSIX beside it' {
        Import-BuildModule @('WindowsMsix.Signing', 'WindowsInstallerCheck.Common')
        # Pester mocks a command only where it exists, and this one is Windows' own.
        if (-not (Get-Command Get-AuthenticodeSignature -ErrorAction Ignore)) { function global:Get-AuthenticodeSignature { param([string]$LiteralPath) $LiteralPath } }
        $msix = Join-Path $TestDrive 'app.msix'
        New-TestZipFile -Path $msix -Member @{ 'AppxManifest.xml' = '<Package xmlns="http://schemas.microsoft.com/appx/manifest/foundation/windows10"><Identity Name="App" /></Package>' }
        foreach ($name in 'signer', 'other') { $null = New-TestSigningCertificate -Subject 'CN=Pub' -PfxPath "$TestDrive/$name.pfx" -CerPath "$TestDrive/$name.cer" }
        $signature = [pscustomobject]@{ SignerCertificate = Get-PfxCertificate -FilePath "$TestDrive/signer.cer" }
        Mock -ModuleName WindowsInstallerCheck.Common Get-AuthenticodeSignature { $signature }.GetNewClosure()
        foreach ($case in @{ Cer = 'signer'; Verdict = '2 0' }, @{ Cer = 'other'; Verdict = '1 1' }) {
            Copy-Item -LiteralPath "$TestDrive/$($case.Cer).cer" -Destination "$TestDrive/app-testcert.cer"
            Initialize-SmokeTestRun
            (Get-CheckedMsixView -Path $msix -Publisher 'CN=Pub').Identity.GetAttribute('Name') | Should -Be 'App'
            $summary = Get-SmokeTestSummary
            "$($summary.Passed) $($summary.Failed)" | Should -Be $case.Verdict
        }
    }

    It 'checks the MSI signature only where the lasting certificate signed' {
        Import-BuildModule @('WindowsMsix.Signing', 'WindowsInstallerCheck.Common')
        if (-not (Get-Command Get-AuthenticodeSignature -ErrorAction Ignore)) { function global:Get-AuthenticodeSignature { param([string]$LiteralPath) $LiteralPath } }
        foreach ($name in 'lasting', 'other') { $null = New-TestSigningCertificate -Subject 'CN=Pub' -PfxPath "$TestDrive/$name.pfx" -CerPath "$TestDrive/$name.cer" }
        foreach ($case in @(
                @{ Beside = 'lasting'; Signer = 'lasting'; Status = 'UnknownError'; Verdict = '1 0' }
                @{ Beside = 'lasting'; Signer = 'lasting'; Status = 'HashMismatch'; Verdict = '0 1' }
                @{ Beside = 'lasting'; Signer = 'other'; Status = 'UnknownError'; Verdict = '0 1' }
                @{ Beside = 'other'; Signer = 'other'; Status = 'NotSigned'; Verdict = '0 0' })) {
            Copy-Item -LiteralPath "$TestDrive/$($case.Beside).cer" -Destination "$TestDrive/signed-testcert.cer" -Force
            $signature = [pscustomobject]@{ SignerCertificate = Get-PfxCertificate -FilePath "$TestDrive/$($case.Signer).cer"; Status = $case.Status }
            Mock -ModuleName WindowsInstallerCheck.Common Get-AuthenticodeSignature { $signature }.GetNewClosure()
            Initialize-SmokeTestRun
            Assert-MsiSigner -Path "$TestDrive/signed.msi" -Pinned "$TestDrive/lasting.cer"
            $summary = Get-SmokeTestSummary
            "$($summary.Passed) $($summary.Failed)" | Should -Be $case.Verdict
        }
        foreach ($relative in 'Test-OmniAccelerANTInstallers.ps1', 'observant/Test-ObservANTWindows.ps1') { Get-ScriptCommandCount (Get-SiblingScriptAst $relative) 'Assert-MsiSigner' | Should -Be 1 }
    }

    It 'signs with the pinned certificate only, and with none when the build has no secret' {
        Import-BuildModule @('WindowsMsix.Signing', 'WindowsReleaseSigning.Common')
        foreach ($name in 'lasting', 'other') { $null = New-TestSigningCertificate -Subject 'CN=Pub' -PfxPath "$TestDrive/$name.pfx" -CerPath "$TestDrive/$name.cer" -Password (ConvertTo-SecureString 'fixture' -AsPlainText -Force) }
        $before = $env:WINDOWS_SIGNING_PFX_BASE64, $env:MSIX_PFX_PASSWORD, $env:GITHUB_REF
        try {
            $env:MSIX_PFX_PASSWORD = 'fixture'
            $env:WINDOWS_SIGNING_PFX_BASE64 = ''
            $env:GITHUB_REF = 'refs/heads/main'
            Get-ThrowMessage { Save-ReleaseSigningPfx -Path "$TestDrive/out.pfx" } | Should -Match 'main must sign'
            $env:GITHUB_REF = 'refs/heads/develop'
            Save-ReleaseSigningPfx -Path "$TestDrive/out.pfx" -Pinned "$TestDrive/lasting.cer" | Should -Be $false
            $env:WINDOWS_SIGNING_PFX_BASE64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes("$TestDrive/lasting.pfx"))
            Save-ReleaseSigningPfx -Path "$TestDrive/out.pfx" -Pinned "$TestDrive/lasting.cer" | Should -Be $true
            Get-ThrowMessage { Save-ReleaseSigningPfx -Path "$TestDrive/out.pfx" -Pinned "$TestDrive/other.cer" } | Should -Match 'release-certificate.cer is'
        } finally { $env:WINDOWS_SIGNING_PFX_BASE64, $env:MSIX_PFX_PASSWORD, $env:GITHUB_REF = $before }
    }

    It 'calls a loaded file foreign unless the package, Windows or a Microsoft Store codec holds it' {
        Import-BuildModule 'WindowsInstallerCheck.Common'
        $store = "$env:ProgramFiles\WindowsApps"
        $own = 'C:\app\own.dll', 'c:\windows\system32\ntdll.dll', "$store\Microsoft.HEVCVideoExtension_2.5.48.0_arm64__8wekyb3d8bbwe\arm64\mfH265Enc.dll"
        $foreign = 'C:\gstreamer\gst.dll', "$store\Microsoft.Fake_1.0_x64__aaaaaaaaaaaaa\x.dll", "$store\Other_1.0_x64__8wekyb3d8bbwe\x.dll"
        $process = [pscustomobject]@{ Modules = @($own + $foreign | ForEach-Object { [pscustomobject]@{ FileName = $_ } }) }
        (Select-ForeignModule -Process $process -Root 'C:\app', 'C:\Windows') -join '|' | Should -Be ($foreign -join '|')
    }

    It 'reads both MSIX manifests through the shared archive reader' {
        @(Get-Command Get-MsixArchiveInfo -ErrorAction SilentlyContinue).Count | Should -Be 1
        foreach ($relative in 'Test-OmniAccelerANTInstallers.ps1', 'observant/Test-ObservANTMsix.ps1') {
            $ast = Get-SiblingScriptAst $relative
            Get-ScriptCommandCount $ast 'Get-CheckedMsixView' | Should -Be 1
            ($ast.Extent.Text -match 'ZipFile\]::OpenRead') | Should -Be $false
        }
        $module = Get-TestScriptAst -ScriptPath (Join-Path $PSScriptRoot '..\modules\WindowsInstallerCheck.Common.psm1')
        Get-ScriptCommandCount $module 'Get-MsixArchiveInfo' | Should -Be 1
    }

    It 'hands the lasting certificate to the hub''s MSIX step, and a caller''s own first' {
        Import-BuildModule @('WindowsScripts.Shared', 'WindowsMsix.Signing', 'WindowsAppFolder.Common', 'WindowsReleaseSigning.Common')
        $script:handed = @()
        Mock -ModuleName WindowsReleaseSigning.Common New-AppMsix { $script:handed += ($Pfx -split '[\\/]')[-1] }
        Mock -ModuleName WindowsReleaseSigning.Common Save-ReleaseSigningPfx { $script:secret }
        $plan = [pscustomobject]@{ WorkDir = "$TestDrive/work"; Msix = "$TestDrive/lasting-app.msix" }
        $msix = @{ ManifestTemplate = 'm'; LogoPath = 'l'; Version = '1.2.3.0'; Publisher = 'CN=Pub' }
        $cer = "$TestDrive/lasting-app-testcert.cer"
        $script:secret = $false
        New-ReleaseMsix -Context @{} -Plan $plan -Msix $msix
        $script:secret = $true
        New-ReleaseMsix -Context @{} -Plan $plan -Msix $msix -Pfx 'own.pfx'
        Test-Path -LiteralPath $cer | Should -Be $false
        New-ReleaseMsix -Context @{} -Plan $plan -Msix $msix
        $script:handed | Should -Be @('', 'own.pfx', 'release.pfx')
        Get-FileHash -LiteralPath $cer | ForEach-Object Hash | Should -Be (Get-FileHash -LiteralPath (Join-Path $PSScriptRoot '../installer/release-certificate.cer')).Hash
        Test-Path -LiteralPath "$TestDrive/work/release-signing" | Should -Be $false
    }

    It 'signs each packager''s MSI before anything checks it' {
        foreach ($relative in 'Package-OmniAccelerANT.ps1', 'observant/Package-ObservANT.ps1') {
            $ast = Get-SiblingScriptAst $relative
            Get-ScriptCommandCount $ast 'New-AppMsix' | Should -Be 0
            Get-ScriptCommandCount $ast 'New-ReleaseMsix' | Should -Be 1
            $sign = @(Get-TestAstCommands -Ast $ast -Name 'Add-ReleaseMsiSignature')
            $sign.Count | Should -Be 1
            Test-CommandAfter $sign[0] @(Get-TestAstCommands -Ast $ast -Name 'New-AppMsi')[0] | Should -Be $true
            $check = @(Get-TestAstCommands -Ast $ast -Name 'Assert-AppInstallerLicense' | Where-Object { $_.Extent.Text -match 'Msi$' })
            Test-CommandAfter $check[0] $sign[0] | Should -Be $true
        }
    }

    It 'checks every package of both packagers through one plan and the shared licence check (mutation)' {
        # The host-side app packager takes the texts the image build matched and stamped; ObservANT packs in the image.
        Assert-PackagerLicenseWiring -Relative 'Package-OmniAccelerANT.ps1' -Notice 'data/flutter_assets/NOTICES.Z' -OrtSource 'Resolve-RunnerOrtLicense' -OrtText '-RunnerDir $AppDir'
        Assert-PackagerLicenseWiring -Relative 'observant/Package-ObservANT.ps1' -Notice 'web/assets/NOTICES' -OrtSource 'Copy-OrtWheelLicenses' -OrtText 'Get-OrtChainWheelStore'
        $observant = Get-SiblingScriptAst 'observant/Package-ObservANT.ps1'
        $zip = @(Get-TestAstCommands -Ast $observant -Name 'Assert-AppInstallerLicense' | Where-Object { $_.Extent.Text -match '-Path \$zip' })
        Assert-TestAstCommand -Command $zip -Text 'Assert-AppInstallerLicense -Plan $plan -Path $zip -Prefix "$package/"'
        # The image's Visual C++ runtime ships in the folder, and its notice has to be there before the plan lists the texts.
        $notice = @(Get-TestAstCommands -Ast $observant -Name 'Copy-MsvcRuntimeNotice')
        Assert-TestAstCommand -Command $notice -Text 'Copy-MsvcRuntimeNotice -Root $final'
        Test-CommandAfter @(Get-TestAstCommands -Ast $observant -Name 'New-AppInstallerPlan')[0] $notice[0] | Should -Be $true
    }

    It 'gives the x64 host packager a real Python before its native-license gate (mutation)' {
        $yaml = [IO.File]::ReadAllText((Join-Path $PSScriptRoot '..\..\..\.github\workflows\windows-x64.yml'))
        Test-TextOrder -Text $yaml -Marker '/setup-pinned-python@', 'Package-OmniAccelerANT.ps1 -AppDir $env:BUILD_DIR_RELEASE' | Should -Be $true
    }

    It 'checks GPU runtime and app bytes in both installers using their real package mappings' { Assert-GpuPackageByteCheck }

    It 'continues after false and thrown assertions and reports both failures' {
        Initialize-SmokeTestRun
        $value = 'visible'
        Assert-Test -Name caller-state -Condition { $value -eq 'visible' }
        Assert-Test -Name false-result -Condition { $false }
        Assert-Test -Name thrown-result -Condition { throw 'fixture error' }
        $summary = Get-SmokeTestSummary
        $summary.Passed | Should -Be 1
        $summary.Failed | Should -Be 2
        $summary.Aborted | Should -Be $false
    }
}
