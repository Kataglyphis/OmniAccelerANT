#requires -Version 7.0

Describe 'Invoke-GpuRehearsal.ps1' {
    BeforeAll {
        Import-Module (Join-Path $PSScriptRoot '..\..\..\third_party\ANTfrastructure\windows\scripts\tests\TestHarness.psm1') -Function Get-TestScriptAst -ErrorAction Stop
        $script:ast = Get-TestScriptAst -ScriptPath (Join-Path $PSScriptRoot '..\Invoke-GpuRehearsal.ps1')
        $definition = $ast.Find({ param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq 'Select-DxgiAdapter' }, $true)
        . ([scriptblock]::Create($definition.Extent.Text))
        # Stands in for the DXGI probe, which only Windows has.
        function python { $script:adapters }
        $Vendor = 'amd'
    }

    It 'takes the card with the most memory, not the graphics of the processor (mutation)' {
        $script:adapters = '{"index": 0, "name": "AMD Radeon(TM) Graphics", "vram": 2147483648}', '{"index": 1, "name": "AMD Radeon RX 9070 XT", "vram": 16978542592}'
        Select-DxgiAdapter $TestDrive | Should -Be '1'
        $script:adapters = $script:adapters[1], $script:adapters[0]
        Select-DxgiAdapter $TestDrive | Should -Be '1'
    }

    It 'names a host without such a card' {
        $script:adapters = @()
        { Select-DxgiAdapter $TestDrive } | Should -Throw '*No amd card found*'
    }

    It 'files no receipt' {
        $script:ast.Extent.Text | Should -Match "gpu_hand_run\.py'\) @command"
        $script:ast.Extent.Text | Should -Match "'--no-submit'\)"
    }
}
