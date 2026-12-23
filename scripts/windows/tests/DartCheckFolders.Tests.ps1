#requires -Version 7.0

# The local Dart check left out packages/, so a lane refused a file that it had passed (run 51178736276).
Describe 'Invoke-DartChecks.ps1 format step' {
    BeforeAll {
        $script:commands = @(Get-Content (Join-Path $PSScriptRoot '..\Invoke-DartChecks.ps1') | Where-Object { $_ -match "^\s*'dart format " })
        $files = @(& git -C (Join-Path $PSScriptRoot '..\..\..') ls-files -- '*.dart' ':!:rust_builder/**')
        $script:folders = @($files | ForEach-Object { ($_ -split '/')[0] } | Sort-Object -Unique)
    }

    It 'names every folder with tracked Dart files, when it checks and with -Fix' {
        $script:folders | Should -Contain 'packages'
        $script:commands.Count | Should -Be 2
        foreach ($command in $script:commands) {
            foreach ($folder in $script:folders) { $command | Should -Match "\s$([regex]::Escape($folder))(\s|')" }
        }
    }
}
