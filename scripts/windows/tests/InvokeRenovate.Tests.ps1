#requires -Version 7.0

# The real script beside stand-ins for the hub's runner and gh: no engine and no token of this host is touched.
Describe 'Invoke-Renovate' {
    BeforeAll {
        function Invoke-RenovateCase([string] $Name, [string] $Runner) {
            $case = Join-Path $TestDrive $Name
            $scripts = Join-Path $case 'scripts\windows'
            $temp = Join-Path $case 'temp'
            $bin = Join-Path $case 'bin'
            $null = New-Item -ItemType Directory -Force -Path $scripts, $temp, $bin
            Copy-Item -LiteralPath (Join-Path $PSScriptRoot '..\Invoke-Renovate.ps1') -Destination $scripts
            Set-Content -LiteralPath (Join-Path $bin 'gh.cmd') -Value '@echo not-a-real-token'
            Set-Content -LiteralPath (Join-Path $scripts 'Resolve-BuildModule.ps1') -Value @"
function Import-BuildModule { }
function Resolve-NerdctlExe { 'nerdctl' }
function Invoke-InLinuxContainerBuild {
    param(`$RepoRoot, `$Image, `$Command, `$Engine, `$Platform, `$Name, `$KeepContainer, `$NamedVolumes, `$EnvFile)
    Write-Host "seen: `$(Get-Content -LiteralPath `$EnvFile -Raw)"
    $Runner
}
"@
            $saved = @{ TEMP = $env:TEMP; TMP = $env:TMP; PATH = $env:PATH }
            try {
                $env:TEMP = $env:TMP = $temp
                $env:PATH = "$bin;$env:PATH"
                $output = & (Get-Process -Id $PID).Path -NoProfile -NonInteractive -File (Join-Path $scripts 'Invoke-Renovate.ps1') -Image 'stand-in' 2>&1 | Out-String
                return [pscustomobject]@{ ExitCode = $LASTEXITCODE; Output = $output; Left = @(Get-ChildItem -LiteralPath $temp -Filter '*.env') }
            } finally {
                foreach ($name in $saved.Keys) { Set-Item -LiteralPath "Env:$name" -Value $saved[$name] }
            }
        }
    }

    It 'hands gh''s token to the runner, removes its file and keeps the exit code' -Skip:(-not $IsWindows) {
        $run = Invoke-RenovateCase 'done' '$global:LASTEXITCODE = 7'
        $run.Output | Should -Match 'seen: GITHUB_COM_TOKEN=not-a-real-token'
        $run.ExitCode | Should -Be 7
        $run.Left.Count | Should -Be 0
    }

    It 'leaves no token behind when the runner throws' -Skip:(-not $IsWindows) {
        $run = Invoke-RenovateCase 'thrown' "throw 'the cache volume has no owner'"
        $run.Output | Should -Match 'seen: GITHUB_COM_TOKEN=not-a-real-token'
        $run.Output | Should -Match 'the cache volume has no owner'
        $run.ExitCode | Should -Not -Be 0
        $run.Left.Count | Should -Be 0
    }
}
