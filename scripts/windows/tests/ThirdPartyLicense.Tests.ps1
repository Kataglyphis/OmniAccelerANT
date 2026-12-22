#requires -Version 7.0

# Tests the Windows wrappers over scripts/licenses and the installer licence check on synthetic payloads; real MSI cabinets are the packagers' job.

BeforeAll {
    function New-LicenseFixtureZip([string] $Path, [hashtable] $Member) {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        if (Test-Path -LiteralPath $Path) { Remove-Item -LiteralPath $Path -Force }
        $archive = [IO.Compression.ZipFile]::Open($Path, 'Create')
        try { foreach ($name in $Member.Keys) { $null = [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $Member[$name], $name) } }
        finally { $archive.Dispose() }
    }
    function Write-LicenseFixtureFile([string] $Path, [string] $Text) {
        $null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($Path))
        [IO.File]::WriteAllText($Path, $Text)
    }
    # An app folder with a NOTICES that holds the project LICENSE among others, and the third-party inventory.
    function New-LicenseFixtureApp([string] $Path, [string] $RepoRoot, [string[]] $Asset) {
        Write-LicenseFixtureFile -Path (Join-Path $Path 'web/assets/NOTICES') -Text "a package's terms`n---`n$([IO.File]::ReadAllText((Join-Path $RepoRoot 'LICENSE')))"
        foreach ($item in $Asset) { Write-LicenseFixtureFile -Path (Join-Path $Path "web/assets/$item") -Text ([IO.File]::ReadAllText((Join-Path $RepoRoot $item))) }
    }
}

Describe 'WindowsThirdPartyLicense.Common' {
    BeforeAll {
        Import-Module (Join-Path $PSScriptRoot 'OmniTestFixtures.psm1') -Force
        . (Join-Path $PSScriptRoot '..\Resolve-BuildModule.ps1')
        Import-BuildModule @('WindowsMsiLicense.Common', 'WindowsThirdPartyLicense.Common')
        $script:repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
        $script:work = Join-Path ([IO.Path]::GetTempPath()) "third-party-license-$PID"
        $null = New-Item -ItemType Directory -Force -Path $script:work
        $script:assets = @(Get-ThirdPartyLicenseAsset -RepoRoot $script:repoRoot)
        Remove-Item -LiteralPath $script:work -Recurse -Force -ErrorAction SilentlyContinue
        # The expected verifier failures must not become the runner step's exit code.
        $global:LASTEXITCODE = 0
    }

    It 'lists the index and its text files' {
        ($script:assets -contains 'assets/licenses/third-party-licenses.json') | Should -Be $true
        $script:assets.Count -gt 1 | Should -Be $true
    }

    It 'accepts a payload whose native files all have an entry, and refuses an unknown DLL' {
        $payload = Join-Path $script:work 'payload'
        $null = New-Item -ItemType Directory -Force -Path (Join-Path $payload 'gstreamer-1.0')
        Set-Content -LiteralPath (Join-Path $payload 'omni_accelerant.exe') -Value ''
        Set-Content -LiteralPath (Join-Path $payload 'gstreamer-1.0\gstapp.dll') -Value ''
        Get-ThrowMessage { Assert-NativeLicenseCoverage -Path $payload -RepoRoot $script:repoRoot } | Should -Be ''
        Set-Content -LiteralPath (Join-Path $payload 'x264-164.dll') -Value ''
        Get-ThrowMessage { Assert-NativeLicenseCoverage -Path $payload -RepoRoot $script:repoRoot } | Should -Match 'no third-party license entry'
    }

    It 'covers the DLL of every Flutter plugin the Windows runner builds (mutation)' {
        $cmake = Get-Content -LiteralPath (Join-Path $script:repoRoot 'windows\flutter\generated_plugins.cmake') -Raw
        if ($cmake -notmatch '(?s)list\(APPEND FLUTTER_PLUGIN_LIST\s+(.*?)\)') { throw 'generated_plugins.cmake has no FLUTTER_PLUGIN_LIST' }
        $plugins = @($Matches[1] -split '\s+' | Where-Object { $_ })
        $plugins.Count -gt 0 | Should -Be $true
        $payload = Join-Path $script:work 'plugins'
        $null = New-Item -ItemType Directory -Force -Path $payload
        foreach ($name in $plugins) { Set-Content -LiteralPath (Join-Path $payload "${name}_plugin.dll") -Value '' }
        Get-ThrowMessage { Assert-NativeLicenseCoverage -Path $payload -RepoRoot $script:repoRoot } | Should -Be ''
    }

    It 'requires the project LICENSE and every inventory file in the app folder (mutation)' {
        $app = Join-Path $script:work 'folder'
        New-LicenseFixtureApp -Path $app -RepoRoot $script:repoRoot -Asset $script:assets
        $check = { Assert-AppFolderLicense -Path $app -RepoRoot $script:repoRoot -Notice 'web/assets/NOTICES' 2>$null }
        Get-ThrowMessage $check | Should -Be ''
        foreach ($member in @('web/assets/NOTICES') + @($script:assets | ForEach-Object { "web/assets/$_" })) {
            $file = Join-Path $app $member
            $text = [IO.File]::ReadAllText($file)
            [IO.File]::WriteAllText($file, 'another text')
            Get-ThrowMessage $check | Should -Match 'license verification failed' -Because "$member changed"
            [IO.File]::WriteAllText($file, $text)
        }
    }

    Context 'the licence check every package passes (WindowsAppInstallers.Common)' {
        BeforeAll {
            Import-BuildModule @('WindowsCrossBundle.Common', 'WindowsMsvcRuntimeNotice.Common', 'WindowsAppInstallers.Common')
            $script:app = Join-Path $script:work 'app'
            New-LicenseFixtureApp -Path $script:app -RepoRoot $script:repoRoot -Asset $script:assets
            $script:texts = [ordered]@{
                'licenses/onnxruntime/LICENSE' = 'ONNX Runtime terms'; 'licenses/onnxruntime/ThirdPartyNotices.txt' = 'its notices'
                'licenses/msvc-runtime/Redist.txt' = 'runtime terms'; 'share/omni-observant/model.NOTICE' = 'where the model is from'
            }
            foreach ($name in $script:texts.Keys) { Write-LicenseFixtureFile -Path (Join-Path $script:app $name) -Text $script:texts[$name] }
            Write-LicenseFixtureFile -Path (Join-Path $script:app 'vcruntime140.dll') -Text 'the runtime'
            $script:planOptions = @{
                AppDir = $script:app; Arch = 'x64'; OutBase = Join-Path $script:work 'web-1.0.0-windows-x64'; WorkDir = $script:work
                RepoRoot = $script:repoRoot; Notice = 'web/assets/NOTICES'
            }
            $options = $script:planOptions
            $script:plan = New-AppInstallerPlan @options
        }

        It 'names both installers, the MSI fragment and every text of the app folder' {
            $expected = @('web-1.0.0-windows-x64.msi', 'web-1.0.0-windows-x64.msix', 'msi-payload-files.wxs') | ForEach-Object { Join-Path $script:work $_ }
            "$($script:plan.Msi)|$($script:plan.Msix)|$($script:plan.Fragment)" | Should -Be ($expected -join '|')
            $texts = @('web/assets/NOTICES') + @($script:assets | ForEach-Object { "web/assets/$_" }) + @($script:texts.Keys)
            (@($script:plan.Text.Keys) | Sort-Object) -join ',' | Should -Be (($texts | Sort-Object) -join ',')
        }

        It 'plans nothing for a folder without the project LICENSE in its NOTICES (mutation)' {
            $bare = $script:planOptions.Clone()
            $bare.AppDir = Join-Path $script:work 'bare'
            $null = New-Item -ItemType Directory -Force -Path $bare.AppDir
            Get-ThrowMessage { New-AppInstallerPlan @bare 2>$null } | Should -Match 'license verification failed'
        }

        It 'accepts a ZIP and an MSIX with every text and refuses one without any of them (mutation)' {
            foreach ($case in @{ Name = 'app.msix'; Prefix = '' }, @{ Name = 'app.zip'; Prefix = 'omni-observant/' }) {
                $package = Join-Path $script:work $case.Name
                $check = { Assert-AppInstallerLicense -Plan $script:plan -Path $package -Prefix $case.Prefix 2>$null }
                $all = @{}
                foreach ($file in Get-ChildItem -LiteralPath $script:app -Recurse -File) { $all[$case.Prefix + [IO.Path]::GetRelativePath($script:app, $file.FullName).Replace('\', '/')] = $file.FullName }
                New-LicenseFixtureZip -Path $package -Member $all
                Get-ThrowMessage $check | Should -Be ''
                foreach ($text in $script:plan.Text.Keys) {
                    $short = $all.Clone()
                    $short.Remove($case.Prefix + $text)
                    New-LicenseFixtureZip -Path $package -Member $short
                    Get-ThrowMessage $check | Should -Match 'license verification failed|ships only with its notice' -Because "$($case.Name) lacks $text"
                }
            }
        }

        It 'looks an MSI up below its program folder (mutation)' {
            $module = 'WindowsAppInstallers.Common'
            Mock -ModuleName $module Assert-PackageMsvcRuntimeNotice { }
            Mock -ModuleName $module Assert-PackageLicenses { }
            Assert-AppInstallerLicense -Plan $script:plan -Path $script:plan.Msi
            $redist = Join-Path $script:app 'licenses/msvc-runtime/Redist.txt'
            Should -Invoke -CommandName Assert-PackageMsvcRuntimeNotice -ModuleName $module -Exactly -Times 1 -Scope It -ParameterFilter { "$Path $RedistText" -ceq "$($script:plan.Msi) $redist" }
            Should -Invoke -CommandName Assert-PackageLicenses -ModuleName $module -Exactly -Times 1 -Scope It -ParameterFilter { "$Path $MsiRoot" -ceq "$($script:plan.Msi) APPLICATIONFOLDER" -and $Text -eq $script:plan.Text }
        }
    }
}
