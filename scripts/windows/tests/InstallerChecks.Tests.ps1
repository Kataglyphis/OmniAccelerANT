#requires -Version 7.0

# The installer checks' two readers of a running Windows; not covered: a real install, which web.yml and the Windows lanes do.
BeforeAll {
    foreach ($name in 'WindowsInstallerCheck.Common', 'WindowsMsiUpgrade.Common') {
        Import-Module (Join-Path $PSScriptRoot "../modules/$name.psm1") -Force
    }
}

Describe 'Wait-Healthz' {
    It 'waits past the first answer until the service says ok' {
        InModuleScope 'WindowsInstallerCheck.Common' {
            $script:asked = 0
            Mock Start-Sleep { }
            Mock Invoke-WebRequest {
                $script:asked++
                [pscustomobject]@{ Content = $script:asked -lt 3 ? '{"ok":false,"problem":"waiting for the first frame"}' : '{"ok":true}' }
            }
            Wait-Healthz | Should -Be '{"ok":true}'
            $script:asked | Should -Be 3
        }
    }
    It 'returns the last answer of a service that never gets there' {
        InModuleScope 'WindowsInstallerCheck.Common' {
            $script:clock = Get-Date
            Mock Start-Sleep { }
            Mock Get-Date { $script:clock = $script:clock.AddSeconds(15); $script:clock }
            Mock Invoke-WebRequest { [pscustomobject]@{ Content = '{"ok":false}' } }
            Wait-Healthz | Should -Be '{"ok":false}'
        }
    }
}

Describe 'Get-InstallTrace' {
    It 'names a rule the installer left, and not the one Windows wrote itself' -Skip:(-not $IsWindows) {
        InModuleScope 'WindowsMsiUpgrade.Common' {
            Mock Test-Path { $false }
            Mock Get-Service { [pscustomobject]@{ Status = 'Running' } }
            Mock Get-NetFirewallRule {
                foreach ($name in '{0F1E}', 'TCP Query User{0F1E}C:\Program Files\ObservANT\kataglyphis_observant.exe') {
                    [pscustomobject]@{ DisplayName = 'ObservANT'; Name = $name; Direction = 'Inbound'; Action = 'Allow'; Profile = 'Private' }
                }
            }
            @(Get-InstallTrace -Product 'ObservANT') | Should -Be @('firewall rule ObservANT [{0F1E}, Inbound Allow, Private]')
        }
    }
}
