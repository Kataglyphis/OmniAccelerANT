#requires -Version 7.0

# cmd.exe's 8191-character limit stopped the Dart format gate once the tracked file list outgrew it.
Describe 'Build-Windows.ps1 Dart format batches' {
    BeforeAll {
        Import-Module (Join-Path $PSScriptRoot '..\..\..\third_party\ANTfrastructure\windows\scripts\tests\TestHarness.psm1') -Function Get-ScriptFunctionDefinition, Get-TestScriptAst, Get-TestAstCommands -ErrorAction Stop
        $script:buildScript = Join-Path $PSScriptRoot '..\Build-Windows.ps1'
        . (Get-ScriptFunctionDefinition -ScriptPath $script:buildScript -FunctionName 'Split-CommandLineBatch')
        $prefix = 'dart format --output=none --set-exit-if-changed'
        function Get-BatchCommandLength([string[]] $Batch) { return ("$prefix " + ($Batch -join ' ')).Length }
    }

    It 'keeps every batch of this checkout''s files under cmd.exe''s limit, in order' {
        $files = @(& git -C (Join-Path $PSScriptRoot '..\..\..') ls-files -- '*.dart' ':!:rust_builder/**' | ForEach-Object { 'C:\ws\' + ($_ -replace '/', '\') })
        $files.Count | Should -BeGreaterThan 100
        $batches = @(Split-CommandLineBatch -Item $files)
        foreach ($batch in $batches) { Get-BatchCommandLength $batch | Should -BeLessThan 8191 }
        (@($batches | ForEach-Object { $_ }) -join "`n") | Should -Be ($files -join "`n")
    }

    It 'splits a list longer than the limit into more than one batch' {
        $files = @(1..400 | ForEach-Object { 'C:\ws\lib\Pages\SomePage\a_rather_long_file_name_{0:d3}.dart' -f $_ })
        $batches = @(Split-CommandLineBatch -Item $files)
        $batches.Count | Should -BeGreaterThan 1
        foreach ($batch in $batches) { Get-BatchCommandLength $batch | Should -BeLessThan 8191 }
        @($batches | ForEach-Object { $_ }).Count | Should -Be 400
    }

    It 'keeps a short list in one batch' {
        $batches = @(Split-CommandLineBatch -Item @('C:\ws\lib\main.dart', 'C:\ws\test\a_test.dart'))
        $batches.Count | Should -Be 1
        $batches[0].Count | Should -Be 2
    }

    It 'formats through the batches, never one dart call with every file' {
        $ast = Get-TestScriptAst -ScriptPath $script:buildScript
        $step = @(Get-TestAstCommands -Ast $ast -Name 'Invoke-BuildStep' | Where-Object { $_.Extent.Text -match '-StepName "Dart Format Verification"' })
        $step.Count | Should -Be 1
        $step[0].Extent.Text | Should -Match 'Split-CommandLineBatch -Item \$dartFiles'
        $step[0].Extent.Text | Should -Not -Match '\+ \$dartFiles\)'
    }
}
