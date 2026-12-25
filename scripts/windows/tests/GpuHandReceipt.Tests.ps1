#requires -Version 7.0

Describe 'Invoke-GpuHandReceipt.ps1' {
    BeforeAll {
        Import-Module (Join-Path $PSScriptRoot '..\..\..\third_party\ANTfrastructure\windows\scripts\tests\TestHarness.psm1') -Function Get-TestScriptAst -ErrorAction Stop
        $ast = Get-TestScriptAst -ScriptPath (Join-Path $PSScriptRoot '..\Invoke-GpuHandReceipt.ps1')
        $definition = $ast.Find({ param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq 'Resolve-ProducerFiles' }, $true)
        . ([scriptblock]::Create($definition.Extent.Text))
        # Stands in for resolve_gpu_producer_receipt.py: it lists the packages in the file GITHUB_OUTPUT names.
        function python {
            $script:seen = $env:GITHUB_RUN_ID
            Set-Content -LiteralPath $env:GITHUB_OUTPUT -Value 'files<<GPU_PACKAGE_FILES', 'app.msi', 'app.msix', 'GPU_PACKAGE_FILES'
        }
        $script:names = 'GITHUB_REPOSITORY', 'GITHUB_SHA', 'GITHUB_RUN_ID', 'GITHUB_RUN_ATTEMPT', 'GITHUB_OUTPUT'
        $script:before = @{}
        foreach ($name in $script:names) { $script:before[$name] = [Environment]::GetEnvironmentVariable($name) }
    }

    AfterAll {
        foreach ($name in $script:names) {
            [Environment]::SetEnvironmentVariable($name, $(if ($null -eq $script:before[$name]) { [NullString]::Value } else { $script:before[$name] }))
        }
    }

    It 'leaves an unset GitHub variable unset and a set one as it was, for the check that follows (mutation)' {
        foreach ($name in $script:names) { [Environment]::SetEnvironmentVariable($name, [NullString]::Value) }
        $env:GITHUB_SHA = 'outer'
        $shared, $Repository, $RunId, $Vendor = $TestDrive, 'owner/repository', '42', 'nvidia'
        $files = Resolve-ProducerFiles (Join-Path $TestDrive 'producer-receipt.json') ([pscustomobject]@{ Id = 1; Digest = 'sha256:0' }) ([pscustomobject]@{ Sha = 'inner'; Attempt = '1' })
        ($files -join ',') | Should -Be 'app.msi,app.msix'
        $script:seen | Should -Be '42'
        $env:GITHUB_SHA | Should -Be 'outer'
        # An empty GITHUB_OUTPUT made check-gpu-hand-receipt.py open '' and stop before the receipt was filed.
        foreach ($name in 'GITHUB_OUTPUT', 'GITHUB_REPOSITORY', 'GITHUB_RUN_ID') { Test-Path "env:$name" | Should -Be $false }
    }
}
