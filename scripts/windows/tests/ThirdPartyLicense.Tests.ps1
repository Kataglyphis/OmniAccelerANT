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
        $script:work = $TestDrive
        $script:assets = @(Get-ThirdPartyLicenseAsset -RepoRoot $script:repoRoot)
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

    It 'accepts an image with the listed versions, and refuses another version or none (mutation)' {
        $rows = @((Get-Content -LiteralPath (Join-Path $script:repoRoot 'scripts/licenses/native-components.json') -Raw | ConvertFrom-Json).components |
                Where-Object { $_.PSObject.Properties['version_var'] })
        @($rows.version_var | Sort-Object -Unique) | Should -Be @('GSTREAMER_VERSION', 'ONNXRUNTIME_GENAI_VERSION', 'ONNXRUNTIME_VERSION')
        $check = { Assert-ImageLicenseVersion -RepoRoot $script:repoRoot }
        $saved = @{}
        foreach ($row in $rows) { $saved[$row.version_var] = [Environment]::GetEnvironmentVariable($row.version_var) }
        try {
            foreach ($row in $rows) { [Environment]::SetEnvironmentVariable($row.version_var, $row.version) }
            Get-ThrowMessage $check | Should -Be ''
            foreach ($row in $rows) {
                foreach ($case in @('v0.0.1', 'version to v0\.0\.1 in scripts/licenses/native-components\.json'), @($null, "$($row.version_var) is not set")) {
                    [Environment]::SetEnvironmentVariable($row.version_var, $case[0])
                    Get-ThrowMessage $check | Should -Match $case[1]
                }
                [Environment]::SetEnvironmentVariable($row.version_var, $row.version)
            }
        } finally { foreach ($name in $saved.Keys) { [Environment]::SetEnvironmentVariable($name, $saved[$name]) } }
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
