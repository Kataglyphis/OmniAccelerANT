#requires -Version 7.0

Describe 'winget manifests' {
    BeforeAll {
        . (Join-Path $PSScriptRoot '..\Resolve-BuildModule.ps1')
        Import-BuildModule @('WindowsWinget.Common')
        $script:installers = foreach ($arch in 'x64', 'arm64') {
            [pscustomobject]@{ Arch = $arch; Url = "https://example.invalid/$arch.msi"; Sha256 = 'ab' * 32; ProductCode = "{P-$arch}"; UpgradeCode = '{U}'; ProductName = 'Shown' }
        }
    }

    It 'gives each program its own four files with one version' {
        $names = foreach ($program in Get-WingetProgram) {
            $files = ConvertTo-WingetManifest -Program $program -Version '1.2.3' -Installers $script:installers
            $files.Count | Should -Be 4
            foreach ($text in $files.Values) {
                $text | Should -Match "(?m)^PackageIdentifier: Kataglyphis\.$($program.Name)`$"
                $text | Should -Match '(?m)^PackageVersion: 1\.2\.3$'
            }
            $files.Keys
        }
        @($names | Sort-Object -Unique).Count | Should -Be 8
    }

    It 'keeps each architecture with its own file and product code' {
        $files = ConvertTo-WingetManifest -Program (Get-WingetProgram)[0] -Version '1.2.3' -Installers $script:installers
        $text = $files['Kataglyphis.OmniAccelerANT.installer.yaml']
        foreach ($arch in 'x64', 'arm64') {
            $text | Should -Match "- Architecture: $arch\n  InstallerUrl: https://example\.invalid/$arch\.msi\n  InstallerSha256: (AB){32}\n  ProductCode: '\{P-$arch\}'"
        }
    }

    It 'takes a checksum only when the release lists the file once' {
        $sums = Join-Path $TestDrive 'SHA256SUMS'
        Set-Content -LiteralPath $sums -Value "$('a' * 64)  one.msi", "$('b' * 64)  twice.msi", "$('c' * 64)  twice.msi"
        Get-ReleaseChecksum -Path $sums -Name 'one.msi' | Should -Be ('a' * 64)
        foreach ($name in 'twice.msi', 'none.msi') { { Get-ReleaseChecksum -Path $sums -Name $name } | Should -Throw "SHA256SUMS lists $name * times" }
    }
}
