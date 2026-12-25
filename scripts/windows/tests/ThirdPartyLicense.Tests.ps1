#requires -Version 7.0

# Tests the Windows wrappers over scripts/licenses on synthetic payloads; the hub tests the check of a finished installer.

BeforeAll {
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
}
