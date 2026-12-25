#requires -Version 7.0

# The real installer script with stand-ins for dotnet and wix; the lanes prove that the pinned WiX exists and builds.
Describe 'Install-PinnedWix' {
    BeforeAll {
        $script:root = Join-Path $PSScriptRoot '..\..\..'
        Import-Module (Join-Path $root 'third_party\ANTfrastructure\windows\scripts\tests\TestHarness.psm1') -Function New-FakeToolShim, Invoke-WithEnv -ErrorAction Stop
        Import-Module (Join-Path $PSScriptRoot 'OmniTestFixtures.psm1') -ErrorAction Stop

        function Get-Pin([string] $Key) {
            (Select-String -LiteralPath (Join-Path $script:root 'third_party\ANTfrastructure\linux\scripts\01-core\versions.env') -Pattern "^$Key=(\S+)$").Matches[0].Groups[1].Value
        }
        # Stand-ins that log their calls; -WixExit is the exit code of every wix call.
        function New-Case([int] $WixExit = 0) {
            $dir = (New-Item -ItemType Directory -Path (Join-Path $TestDrive ([guid]::NewGuid().ToString('N')))).FullName
            foreach ($tool in @{ Name = 'dotnet'; Exit = 0 }, @{ Name = 'wix'; Exit = $WixExit }) {
                $bin = (New-Item -ItemType Directory -Path (Join-Path $dir $tool.Name)).FullName
                New-FakeToolShim -Dir $bin -Tool $tool.Name
                Set-Content -LiteralPath (Join-Path $bin "fake-$($tool.Name).ps1") -Value "exit $($tool.Exit)"
            }
            return [pscustomobject]@{ Dir = $dir; Wix = (Join-Path $dir 'wix'); Log = (Join-Path $dir 'calls.log'); JobEnv = (Join-Path $dir 'job.env') }
        }
        function Invoke-Case([object] $Case, [string] $WixVersion = $null, [string] $UiVersion = $null) {
            $path = (Join-Path $Case.Dir 'dotnet') + [IO.Path]::PathSeparator + $env:PATH
            Invoke-WithEnv @{ PATH = $path; FAKE_LOG = $Case.Log; GITHUB_ENV = $Case.JobEnv; WIX_VERSION = $WixVersion; WIX_UI_EXT_VERSION = $UiVersion } {
                & (Join-Path $PSScriptRoot '..\Install-PinnedWix.ps1') -Destination $Case.Wix
            }
        }
    }

    It 'installs the versions the hub pins and tells the job where WiX is' {
        $case = New-Case
        Invoke-Case $case
        Get-Content -LiteralPath $case.Log | Should -Be @(
            "dotnet tool install --tool-path $($case.Wix) wix --version $(Get-Pin 'WIX_VERSION')"
            'wix eula accept wix7'
            "wix extension add --global WixToolset.UI.wixext/$(Get-Pin 'WIX_UI_EXT_VERSION')"
        )
        Get-Content -LiteralPath $case.JobEnv | Should -Be "WIX=$($case.Wix)"
    }

    It 'takes the UI extension''s version from a pin of its own' {
        $case = New-Case
        Invoke-Case $case -UiVersion '7.9.9'
        @(Get-Content -LiteralPath $case.Log)[0, 2] | Should -Be @(
            "dotnet tool install --tool-path $($case.Wix) wix --version $(Get-Pin 'WIX_VERSION')"
            'wix extension add --global WixToolset.UI.wixext/7.9.9'
        )
    }

    It 'installs nothing when the pin is a major whose EULA nobody accepted' {
        $case = New-Case
        { Invoke-Case $case -WixVersion '8.0.0' } | Should -Throw 'WiX 8.0.0 needs the owner''s decision on its EULA*'
        Test-Path -LiteralPath $case.Log | Should -BeFalse
    }

    It 'stops at the first call that fails, and names no WiX to the job' {
        $case = New-Case -WixExit 3
        { Invoke-Case $case } | Should -Throw
        @(Get-Content -LiteralPath $case.Log).Count | Should -Be 2
        Test-Path -LiteralPath $case.JobEnv | Should -BeFalse
    }

    It 'gives WiX to every workflow that packages the app, and none types a version of it' {
        $workflows = Get-ChildItem -LiteralPath (Join-Path $script:root '.github\workflows') -Filter '*.yml' | Get-Content -Raw
        $packaging = @($workflows | Where-Object { $_.Contains('Package-OmniAccelerANT.ps1') })
        $packaging.Count | Should -BeGreaterThan 0
        foreach ($text in $packaging) { Test-TextBefore -Text $text -First 'Install-PinnedWix.ps1' -Later 'Package-OmniAccelerANT.ps1' | Should -BeTrue }
        $workflows | Should -Not -Match '(?i)\bwix.*\d+\.\d+\.\d+'
    }
}
