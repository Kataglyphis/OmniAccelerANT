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

    It 'links each language of each program to its own privacy policy' {
        foreach ($program in Get-WingetProgram) {
            $files = ConvertTo-WingetManifest -Program $program -Version '1.2.3' -Installers $script:installers
            foreach ($page in @{ 'en-US' = 'PRIVACY.md'; 'de-DE' = 'PRIVACY.de.md' }.GetEnumerator()) {
                Join-Path $PSScriptRoot '..\..\..' $page.Value | Should -Exist
                $files["Kataglyphis.$($program.Name).locale.$($page.Key).yaml"] |
                    Should -Match "(?m)^PrivacyUrl: https://github\.com/Kataglyphis/OmniAccelerANT/blob/develop/$([regex]::Escape($page.Value))$"
            }
        }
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

    It 'accepts <Case>: <Passes>' -ForEach @(
        @{ Case = 'a clean manifest'; Code = 0; Said = 'ok'; Passes = $true }
        @{ Case = 'the header warning of an older winget'; Code = -1978335192; Said = 'Manifest Warning: The schema header URL does not match the expected pattern. Value: x'; Passes = $true }
        @{ Case = 'a misspelt field'; Code = -1978335192; Said = 'Manifest Warning: The schema header URL does not match the expected pattern. Value: x', 'Manifest Warning: Unknown field. [Nonsense]'; Passes = $false }
        @{ Case = 'a warning without text'; Code = -1978335192; Said = 'x'; Passes = $false }
        @{ Case = 'an error'; Code = -1978335191; Said = 'Manifest Warning: The schema header URL does not match the expected pattern.'; Passes = $false }
    ) {
        InModuleScope WindowsWinget.Common -Parameters @{ Code = $Code; Said = $Said; Passes = $Passes } {
            param($Code, $Said, $Passes)
            function winget { $Said; $global:LASTEXITCODE = $Code }
            { Assert-WingetManifest -Folder 'f' } | Should -Throw -Not:$Passes
            if ($Passes) { $global:LASTEXITCODE | Should -Be 0 }
        }
    }
}

Describe 'the winget pull request' {
    BeforeAll {
        . (Join-Path $PSScriptRoot '..\Resolve-BuildModule.ps1')
        Import-BuildModule @('WindowsWinget.Common')
        $script:sending = @{ ManifestRoot = "$TestDrive"; Name = 'ObservANT'; Version = '1.2.3' }
        $script:folder = Join-Path $TestDrive 'manifests/k/Kataglyphis/ObservANT/1.2.3'
        $null = New-Item -ItemType Directory -Force -Path $script:folder
        foreach ($i in 1..4) { Set-Content -LiteralPath (Join-Path $script:folder "$i.yaml") -Value "text $i" -NoNewline }
        function Set-GithubAnswer([string]$Missing = 'none', [object[]]$Sent = @()) {
            $script:fakeMissing, $script:fakeSent = $Missing, $Sent
            Mock -ModuleName WindowsWinget.Common Invoke-GithubApi {
                if ($Path -like $script:fakeMissing) { return }
                if ($Path -like '*pulls`?*') { return $script:fakeSent }
                [pscustomobject]@{ html_url = 'https://example.invalid/new'; object = [pscustomobject]@{ sha = "tip of $Path" } }
            }
        }
    }

    It 'commits the four files on a new branch of the fork and opens one request upstream' {
        Set-GithubAnswer -Missing '*heads/Kataglyphis.ObservANT-1.2.3'
        Send-WingetManifest @script:sending | Should -Be 'https://example.invalid/new'
        Should -Invoke -ModuleName WindowsWinget.Common Invoke-GithubApi -Times 1 -Exactly -ParameterFilter {
            $Path -eq 'repos/Kataglyphis/winget-pkgs/git/refs' -and $Body.sha -like '*heads/master' }
        Should -Invoke -ModuleName WindowsWinget.Common Invoke-GithubApi -Times 1 -Exactly -ParameterFilter {
            $Path -eq 'graphql' -and $Body.variables.input.fileChanges.additions.Count -eq 4 -and
            $Body.variables.input.fileChanges.additions[0].path -ceq 'manifests/k/Kataglyphis/ObservANT/1.2.3/1.yaml' -and
            [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($Body.variables.input.fileChanges.additions[0].contents)) -ceq 'text 1' }
        Should -Invoke -ModuleName WindowsWinget.Common Invoke-GithubApi -Times 1 -Exactly -ParameterFilter {
            $Path -eq 'repos/microsoft/winget-pkgs/pulls' -and $Body.head -ceq 'Kataglyphis:Kataglyphis.ObservANT-1.2.3' -and $Body.title -ceq 'Update: Kataglyphis.ObservANT to 1.2.3' }
    }

    It 'calls a program winget does not have yet a new package' {
        Set-GithubAnswer -Missing '*contents/manifests/k/Kataglyphis/ObservANT'
        $null = Send-WingetManifest @script:sending
        Should -Invoke -ModuleName WindowsWinget.Common Invoke-GithubApi -Times 1 -Exactly -ParameterFilter { $Body.title -ceq 'New package: Kataglyphis.ObservANT version 1.2.3' }
    }

    It 'goes on with the branch that a failed run left' {
        Set-GithubAnswer
        $null = Send-WingetManifest @script:sending
        Should -Invoke -ModuleName WindowsWinget.Common Invoke-GithubApi -Times 0 -Exactly -ParameterFilter { $Path -like '*git/refs' }
        Should -Invoke -ModuleName WindowsWinget.Common Invoke-GithubApi -Times 1 -Exactly -ParameterFilter { $Body.variables.input.expectedHeadOid -like '*ObservANT-1.2.3' }
    }

    It 'sends nothing twice' {
        Set-GithubAnswer -Sent ([pscustomobject]@{ html_url = 'https://example.invalid/old' })
        Send-WingetManifest @script:sending | Should -Be 'https://example.invalid/old'
        Should -Invoke -ModuleName WindowsWinget.Common Invoke-GithubApi -Times 0 -Exactly -ParameterFilter { $Method -eq 'POST' }
    }

    It 'refuses an incomplete folder' {
        $half = Join-Path $TestDrive 'half'
        $null = New-Item -ItemType Directory -Force -Path (Join-Path $half 'manifests/k/Kataglyphis/ObservANT/1.2.3')
        { Get-WingetSubmission -ManifestRoot $half -Name ObservANT -Version 1.2.3 } | Should -Throw '*holds 0 files instead of 4'
    }

    It 'takes a missing answer only where it may be missing' {
        InModuleScope WindowsWinget.Common {
            function gh { Write-Error 'gh: Not Found (HTTP 404)' -ErrorAction Continue; $global:LASTEXITCODE = 1 }
            Invoke-GithubApi -Path 'a' -AllowMissing | Should -BeNullOrEmpty
            { Invoke-GithubApi -Path 'a' } | Should -Throw 'GitHub refuses GET a:*404*'
            function gh { Write-Error 'gh: Forbidden (HTTP 403)' -ErrorAction Continue; $global:LASTEXITCODE = 1 }
            { Invoke-GithubApi -Path 'a' -AllowMissing } | Should -Throw '*403*'
        }
    }
}
