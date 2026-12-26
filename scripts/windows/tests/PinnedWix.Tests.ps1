#requires -Version 7.0

# Which lanes install the hub's WiX; the hub tests its Install-Wix.ps1.
Describe 'the lanes'' WiX' {
    BeforeAll {
        $script:root = Join-Path $PSScriptRoot '..\..\..'
        Import-Module (Join-Path $PSScriptRoot 'OmniTestFixtures.psm1') -ErrorAction Stop
    }

    It 'gives WiX to every workflow that packages the app, and none types a version of it' {
        $workflows = Get-ChildItem -LiteralPath (Join-Path $script:root '.github\workflows') -Filter '*.yml' | Get-Content -Raw
        $packaging = @($workflows | Where-Object { $_.Contains('Package-OmniAccelerANT.ps1') })
        $packaging.Count | Should -BeGreaterThan 0
        foreach ($text in $packaging) { Test-TextBefore -Text $text -First 'windows/scripts/host/Install-Wix.ps1' -Later 'Package-OmniAccelerANT.ps1' | Should -BeTrue }
        $workflows | Should -Not -Match '(?i)\bwix.*\d+\.\d+\.\d+'
    }
}
