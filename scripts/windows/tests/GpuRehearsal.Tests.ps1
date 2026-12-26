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

    Context 'with stand-ins for GitHub, the checkout and Python' {
        BeforeAll {
            # Everything but the two checks of this very host: administrator rights and 20 GB of free disk.
            $text = $script:ast.Extent.Text
            $checks = @($script:ast.EndBlock.Statements | Where-Object { $_.Extent.Text -match '^(Assert-RehearsalHost$|if \(\$free -lt 20GB\))' })
            $checks.Count | Should -Be 2
            foreach ($check in $checks[1, 0]) { $text = $text.Remove($check.Extent.StartOffset, $check.Extent.Text.Length) }
            $script:rehearsal = Join-Path $TestDrive 'rehearsal.ps1'
            Set-Content -LiteralPath $script:rehearsal -Value $text
            function gh { '0123456789abcdef' * 2 + '01234567' }
            # The stand-ins run in the script's own scope, so they note what they see in one shared table.
            $script:seen = @{}
            function git { $seen.git += @("$args") }
            function python {
                if ($args[0] -eq '-I') { return '{"index": 3, "name": "a card", "vram": 16978542592}' }
                $seen.started = $args
                $global:LASTEXITCODE = $seen.result
            }
        }
        BeforeEach {
            $seen.git = @()
            $seen.started = $null
            $seen.result = 0
        }
        AfterAll { $global:LASTEXITCODE = 0 }

        It 'starts the hub command of the checkout for <Vendor>, and files no receipt (mutation)' -TestCases @(
            @{ Vendor = 'nvidia'; Device = @() }
            @{ Vendor = 'amd'; Device = '--device-index', '3' }
        ) {
            $work = Join-Path $TestDrive "run-$Vendor"
            & $script:rehearsal -RunId 42 -Vendor $Vendor -Work $work 6> $null | Out-Null
            $LASTEXITCODE | Should -Be 0
            $checkout = Join-Path $work 'checkout'
            $seen.git | Should -Contain "-C $checkout checkout --quiet --detach 0123456789abcdef0123456789abcdef01234567"
            $expected = @((Join-Path $checkout 'third_party/ANTfrastructure/shared/python/gpu_hand_run.py'), '42', "windows-$Vendor-x64",
                '--repository', 'Kataglyphis/OmniAccelerANT', '--root', $checkout, '--work', (Join-Path $work 'receipt')) + $Device + '--no-submit'
            $seen.started -join '|' | Should -BeExactly ($expected -join '|')
        }

        It 'ends with the exit code of a check that failed' {
            $seen.result = 7
            & $script:rehearsal -RunId 42 -Vendor nvidia -Work (Join-Path $TestDrive 'failed') 6> $null | Out-Null
            $LASTEXITCODE | Should -Be 7
        }

        It 'starts no check with -CheckOnly' {
            & $script:rehearsal -RunId 42 -Vendor amd -Work (Join-Path $TestDrive 'check') -CheckOnly 6> $null | Out-Null
            $seen.started | Should -BeNullOrEmpty
        }
    }
}
