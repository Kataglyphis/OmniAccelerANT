#requires -Version 7.0

# `flutter drive` exits 0 when the app's setUpAll fails, so the lane reads the app's test log (runs 46594130152, 46760309640).
Describe 'Invoke-WindowsIntegrationTest.ps1 reads the app''s test log' {
    BeforeAll {
        Import-Module (Join-Path $PSScriptRoot '..\..\..\third_party\ANTfrastructure\windows\scripts\tests\TestHarness.psm1') -Function Get-ScriptFunctionDefinition -ErrorAction Stop
        $script:testScript = Join-Path $PSScriptRoot '..\Invoke-WindowsIntegrationTest.ps1'
        . (Get-ScriptFunctionDefinition -ScriptPath $script:testScript -FunctionName 'Get-FlutterTestFailure')
    }

    It 'fails the run whose setUpAll threw, though the driver said all tests passed' {
        $log = @(
            '00:00 +0: (setUpAll)',
            '00:00 +0: (setUpAll) [E]',
            '  Bad state: Should not initialize flutter_rust_bridge twice',
            '00:00 +0 -1: (tearDownAll)',
            'All tests passed.',
            '00:00 +1 -1: Some tests failed.'
        )
        Get-FlutterTestFailure -Line $log | Should -Be "the app's test log counts 1 failure(s)"
    }

    It 'fails a log that says some tests failed without a failure count' {
        Get-FlutterTestFailure -Line @('00:03 +2: Some tests failed.') | Should -Be "the app's test log says some tests failed"
    }

    It 'fails a log in which no test passed' {
        Get-FlutterTestFailure -Line @('All tests passed.') | Should -Be "the app's test log passed no test"
        Get-FlutterTestFailure -Line @('00:00 +0: All tests passed!') | Should -Be "the app's test log passed no test"
        Get-FlutterTestFailure -Line @() | Should -Be "the app's test log passed no test"
    }

    It 'passes the app''s own all-passed line, with or without skipped tests' {
        Get-FlutterTestFailure -Line @('00:04 +3: All tests passed!', 'Integration test passed.') | Should -BeNullOrEmpty
        Get-FlutterTestFailure -Line @('01:12 +40 ~2: All tests passed!') | Should -BeNullOrEmpty
    }
}
