#requires -Version 7.0

# The local Linux lanes on this repository's own workflow files, with stand-ins for both engines: no container starts.

Describe 'The local Linux lanes' {
    BeforeAll {
        Import-Module (Join-Path $PSScriptRoot '..\..\..\third_party\ANTfrastructure\windows\scripts\tests\TestHarness.psm1') -Function Invoke-WithEnv -ErrorAction Stop
        . (Join-Path $PSScriptRoot '..\Resolve-BuildModule.ps1')
        Import-BuildModule 'WindowsLaneWorkflow.Common'
        $script:driver = Join-Path $PSScriptRoot '..\Invoke-LinuxLane.ps1'
        $script:workflows = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..\.github\workflows')).Path
        # nerdctl's writes its arguments down, one call a line; docker's knows the Windows build's container on request, with that program in it.
        $script:engines = @{ NERDCTL_EXE = (Join-Path $TestDrive 'nerdctl.ps1'); DOCKER_EXE = (Join-Path $TestDrive 'docker.ps1') }
        # Linux has no ProgramFiles, which the hub joins a path to before it takes docker's stand-in.
        if (-not $env:ProgramFiles) { $script:engines.ProgramFiles = $TestDrive }
        Set-Content -LiteralPath $script:engines.NERDCTL_EXE -Value @(
            'Add-Content -LiteralPath $env:LANE_LOG -Value ($args -join "|")'
            'if ($args[0] -eq "ps") { $env:LANE_RUNNING }'
            'exit $(if ($args[0] -eq "run" -and $args -contains "--name") { 7 } else { 0 })')
        Set-Content -LiteralPath $script:engines.DOCKER_EXE -Value @(
            'if (-not $env:LANE_WINDOWS) { exit 1 }'
            'if ($args[0] -eq "inspect") { "true" } else { $env:LANE_WINDOWS }'
            'exit 0')

        # One lane's run, cut at its image, with every call and the driver's exit code.
        function Invoke-Lane([hashtable] $With = @{}, [hashtable] $Env = @{}) {
            $log = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
            # The host's own cache key stays out.
            $settings = $script:engines + @{ LANE_LOG = $log; LANE_RUNNING = ''; LANE_WINDOWS = ''; KATAGLYPHIS_SCCACHE_S3 = 'off' }
            foreach ($name in $Env.Keys) { $settings[$name] = $Env[$name] }
            $code = Invoke-WithEnv $settings { $null = & $script:driver @With 6>$null; $LASTEXITCODE }
            $calls = @(Get-Content -LiteralPath $log)
            $options, $program = @($calls -like 'run|*--name|*')[0] -split '(?<=\|)(?=bash\|)', 2
            return [pscustomobject]@{ Calls = $calls; Options = $options; Program = $program; Code = $code }
        }
    }

    It 'gives the <Lane> lane the arguments and the rights that its workflow gives it' -ForEach @(
        @{ Lane = 'native'; File = 'reusable-linux.yml'; Privileged = $true; Kvm = $false; Image = '*:latest|' }
        @{ Lane = 'android'; File = 'android.yml'; Privileged = $false; Kvm = $true; Image = '*:latest-android|' }
        @{ Lane = 'web'; File = 'web.yml'; Privileged = $false; Kvm = $false; Image = '*:latest|' }
    ) {
        $run = Invoke-Lane @{ Lane = $Lane }
        # The workflow's text itself, where an expression may be any value.
        $block = ((Get-Content -LiteralPath (Join-Path $script:workflows $File) -Raw) -split 'script: >-\r?\n')[1] -split '\r?\n\s*\r?\n'
        # CI gives each part of the native lane a job; a local run does both in one.
        $local = $block[0].Trim() -replace '--part build', '--part all'
        $run.Program | Should -BeLike (($local -replace '"\$\{\{[^"]+"', '*' -replace '"', '') -replace '\s+', '|')
        $run.Program | Should -Match '^bash\|/workspace/scripts/linux/ci/ci-container-run-[a-z-]+\.sh\|--arch\|x64\|[^${}"]+$'
        $run.Options | Should -BeLike '*|--platform|linux/amd64|*'
        $run.Options | Should -BeLike $Image
        $run.Options.Contains('|--privileged|') | Should -Be $Privileged
        $run.Options.Contains('|-e|CI=true|') | Should -Be $Privileged
        $run.Options.Contains('|--device|/dev/kvm|') | Should -Be $Kvm
        $run.Code | Should -Be 7
    }

    It 'runs both parts of the native lane' {
        (Invoke-Lane).Program | Should -BeLike '*|--part|all|*'
    }

    It 'moves the <_> lane to arm64' -ForEach 'native', 'web' {
        $run = Invoke-Lane @{ Lane = $_; Arch = 'arm64' }
        $run.Program | Should -BeLike '*|--arch|arm64|*'
        $run.Options | Should -BeLike '*|--platform|linux/arm64|*'
    }

    It 'builds no docs on arm64' {
        (Invoke-Lane @{ Arch = 'arm64'; Docs = $true }).Program | Should -BeLike '*|--run-docs|false'
    }

    It 'replaces the values that a parameter names, and adds a debugging variable' {
        $run = Invoke-Lane @{ BuildMode = 'debug'; AppName = 'other'; PackageFormats = 'tar', 'deb'; InstallPackagingDeps = 'false'; StrictChecks = 'false'; Docs = $true; Env = 'A=b c' }
        $run.Program | Should -BeLike '*|--build-mode|debug|*|--app-name|other|--package-formats|tar,deb|--install-packaging-deps|false|--strict-checks|false|*|--run-docs|true'
        $run.Options | Should -BeLike '*|-e|CI=true|-e|A=b c|*'
    }

    It 'keeps the APK''s name apart, and leaves its emulator out on request' {
        $run = Invoke-Lane @{ Lane = 'android'; AppName = 'other'; EmulatorSmoke = 'false'; RunCodeQL = $true }
        $run.Program | Should -BeLike '*|--app-name|other-apk|--emulator-smoke|false|--run-codeql|true'
        $run.Options | Should -Not -BeLike '*/dev/kvm*'
    }

    It 'refuses a parameter that the lane has no flag for' {
        { Invoke-Lane @{ Lane = 'web'; BuildMode = 'debug' } } | Should -Throw 'The web lane has no --build-mode*'
        foreach ($arch in 'x64', 'arm64') { { Invoke-Lane @{ Lane = 'web'; Arch = $arch; Docs = $true } } | Should -Throw 'The web lane has no --run-docs*' }
    }

    It 'refuses a parameter that it does not know, before any engine call' {
        $log = Join-Path $TestDrive 'unknown-parameter'
        { Invoke-WithEnv ($script:engines + @{ LANE_LOG = $log }) { & $script:driver -CheckParity } } | Should -Throw '*CheckParity*'
        Test-Path -LiteralPath $log | Should -BeFalse
    }

    It 'keeps the write-heavy folders on volumes, and its container only on request' {
        $name = 'kataglyphis-linux-lane-native-x64'
        $run = Invoke-Lane
        $run.Options | Should -BeLike '*|type=volume,source=kataglyphis-lane-native-x64-workspace-build,target=/workspace/build|*'
        ([regex]::Matches($run.Options, 'type=volume,[^|]*target=([^|]+)') | ForEach-Object { $_.Groups[1].Value }) -join ' ' |
            Should -Be '/workspace/build /workspace/.pub-cache /workspace/third_party/OxidANT/target /var/cache/sccache'
        # A leftover of that name goes first, and an interrupted run's own afterwards.
        @($run.Calls -like "*|--force|$name").Count | Should -Be 2
        $kept = Invoke-Lane @{ KeepContainer = $true }
        $kept.Options | Should -Not -BeLike '*|--rm|*'
        @($kept.Calls -like "*|--force|$name").Count | Should -Be 1
    }

    It 'starts beside <Name> only with -Force' -ForEach @(
        @{ Name = 'another lane'; Other = @{ LANE_RUNNING = 'kataglyphis-linux-lane-web-x64' }; Message = 'Another lane is running: kataglyphis-linux-lane-web-x64.*' }
        @{ Name = 'a Windows build'; Other = @{ LANE_WINDOWS = 'pwsh.exe 7020' }; Message = 'Another lane is running: omniaccelerant-agentic-build (a Windows build).*' }
    ) {
        { Invoke-Lane @{} $Other } | Should -Throw $Message
        (Invoke-Lane @{ Force = $true } $Other).Code | Should -Be 7
    }

    It 'binds the compiler cache''s key as a file that is gone afterwards' {
        # A listener, so the hub's reachability probe answers without the real bucket.
        $listener = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback, 0)
        $listener.Start()
        try {
            $s3 = @{ KATAGLYPHIS_SCCACHE_S3 = $null; KATAGLYPHIS_SCCACHE_S3_ENDPOINT = "http://127.0.0.1:$($listener.LocalEndpoint.Port)"; KATAGLYPHIS_SCCACHE_S3_BUCKET = 'b'
                KATAGLYPHIS_SCCACHE_S3_REGION = 'r'; KATAGLYPHIS_SCCACHE_S3_ACCESS_KEY_ID = 'id'; KATAGLYPHIS_SCCACHE_S3_SECRET_ACCESS_KEY = 'a-test-key' }
            $run = Invoke-Lane @{} $s3
        }
        finally { $listener.Stop() }
        $run.Options | Should -Match '\|type=bind,source=([^,|]+),target=/run/secrets/sccache_s3,readonly\|'
        $null = $run.Options -match 'source=([^,|]+),target=/run/secrets'
        Test-Path -LiteralPath $Matches[1] | Should -BeFalse
        $run.Calls -join "`n" | Should -Not -Match 'a-test-key'
    }

    Context 'the reader of a workflow' {
        BeforeAll {
            $script:text = @'
jobs:
  build:
    strategy:
      matrix:
        include:
          - arch: x64
    env:
      # the image's own
      SDK: "/opt/flutter"  # not the host's
    steps:
      - uses: Kataglyphis/ANTfrastructure/.github/actions/run-in-linux-container@develop
        with:
          extra-args: --platform "linux/amd64" -e A=1 ${{ steps.cc.outputs.docker-args }}
          script: >-
            bash /lane.sh
            --arch "${{ matrix.arch }}" --name "two words"
            --flutter-dir "${{ env.SDK }}"
      - uses: Kataglyphis/ANTfrastructure/.github/actions/run-in-linux-container@develop
        with:
          script: >-
            bash /another.sh
'@
            function Read-Workflow([string] $From = '', [string] $To = '', [string] $Addon = '', [string[]] $Also = @()) {
                $path = Join-Path $TestDrive 'lane.yml'
                $text = $script:text.Replace("`r`n", "`n")
                $pairs = @($From, $To)
                if ($Also) { $pairs += $Also }
                for ($i = 0; $i -lt $pairs.Count -and $From; $i += 2) {
                    $text.Contains($pairs[$i]) | Should -BeTrue -Because 'the case has to change the text'
                    $text = $text.Replace($pairs[$i], $pairs[$i + 1])
                }
                Set-Content -LiteralPath $path -Value $text
                return Get-LaneRun -Path $path -Addon $Addon
            }
        }

        It 'takes the first container step, with its values filled in' {
            $run = Read-Workflow
            $run.ArgumentList -join '|' | Should -Be 'bash|/lane.sh|--arch|x64|--name|two words|--flutter-dir|/opt/flutter'
            "$($run.Option.Platform) $($run.Option.Env) $($run.Option.Device.Count) $($run.Option.ContainsKey('Privileged'))" | Should -Be 'linux/amd64 A=1 0 False'
        }

        It 'reads quotes as the shell in CI does' {
            (Read-Workflow '-e A=1' '-e A="b c" -e "D=e f"').Option.Env -join '|' | Should -Be 'A=b c|D=e f'
        }

        It 'wants the add-on that its lane runs in, and no other' {
            (Read-Workflow 'extra-args:' "addon: android`n          extra-args:" android).ArgumentList[1] | Should -Be '/lane.sh'
            { Read-Workflow -Addon android } | Should -Throw "*has '', a local lane expects 'addon: android'*"
        }

        It 'takes the value of the nearest scope: <Name>' -ForEach @(
            @{ Name = 'the workflow''s own'; From = 'jobs:'; To = "env:`n  OTHER: x`n  SDK: /wide`njobs:"; Expected = '/opt/flutter' }
            @{ Name = 'the workflow''s where the job has none'; From = "jobs:`n  build:"; To = "env:`n  SDK: /wide`njobs:`n  build:"; Also = '      SDK: "/opt/flutter"', '      OTHER: x'; Expected = '/wide' }
            @{ Name = 'not an earlier step''s'; From = '    steps:'; To = "    steps:`n      - run: true`n        env:`n          SDK: /elsewhere"; Expected = '/opt/flutter' }
            @{ Name = 'not an earlier job''s'; From = 'jobs:'; To = "jobs:`n  before:`n    env:`n      SDK: /elsewhere`n    steps:`n      - run: true"; Expected = '/opt/flutter' }
            @{ Name = 'nor a later one''s'; From = '            bash /another.sh'; To = "            bash /another.sh`n  after:`n    env:`n      SDK: /elsewhere"; Expected = '/opt/flutter' }
        ) {
            (Read-Workflow $From $To -Also $_['Also']).ArgumentList[-1] | Should -Be $Expected
        }

        It 'reads the matrix of its own job' {
            (Read-Workflow 'jobs:' "jobs:`n  before:`n    strategy:`n      matrix:`n        include:`n          - arch: riscv64`n    steps:`n      - run: true").ArgumentList[3] | Should -Be 'x64'
        }

        It 'stops at <Name>' -ForEach @(
            @{ Name = 'a value it does not know'; From = 'matrix.arch }}'; To = 'inputs.speed }}'; Message = '*no plain value for ${{ inputs.speed }}*' }
            @{ Name = 'a value that is an expression itself'; From = '- arch: x64'; To = '- arch: ${{ inputs.arch }}'; Message = '*no plain value for ${{ matrix.arch }}*' }
            @{ Name = 'a value in another form'; From = '- arch: x64'; To = "- arch: >-`n              x64"; Message = '*no plain value for ${{ matrix.arch }}*' }
            @{ Name = 'engine options of a step it does not know'; From = 'steps.cc.'; To = 'steps.gpu.'; Message = '*no plain value for ${{ steps.gpu.outputs.docker-args }}*' }
            @{ Name = 'a comment inside the folded script'; From = '--arch'; To = "# why`n            --arch"; Message = '*cannot read # in:*' }
            @{ Name = 'what only a shell reads'; From = '"two words"'; To = '"$HOME"'; Message = '*cannot read $ in:*' }
            @{ Name = 'another image'; From = 'extra-args:'; To = "image: other`n          extra-args:"; Message = "*has 'image: other',*" }
            @{ Name = 'another folder'; From = 'extra-args:'; To = "workdir: /src`n          extra-args:"; Message = "*has 'workdir: /src',*" }
            @{ Name = 'an add-on of another lane'; From = 'extra-args:'; To = "addon: rocm`n          extra-args:"; Message = "*has 'addon: rocm', a local lane expects ''*" }
            @{ Name = 'variables of the step itself'; From = "with:`n          extra"; To = "env:`n          A: 1`n        with:`n          extra"; Message = "*has 'env:, A: 1',*" }
            @{ Name = 'an engine option it does not hand on'; From = '-e A=1'; To = '--cpus 4'; Message = '*passes the engine --cpus,*' }
            @{ Name = 'a second matrix row'; From = '- arch: x64'; To = "- arch: x64`n          - arch: arm64"; Message = '*more than one matrix row*' }
            @{ Name = 'a script it cannot read'; From = 'script: >-'; To = 'script: |'; Message = '*has no folded script:*' }
            @{ Name = 'an input it does not know'; From = 'extra-args:'; To = 'options:'; Message = "*has 'options: --platform*" }
            @{ Name = 'an input with a quoted name'; From = 'extra-args:'; To = "`"addon`": rocm`n          extra-args:"; Message = "*has '`"addon`": rocm',*" }
            @{ Name = 'the options of an earlier step'; From = '          extra-args: --platform "linux/amd64" -e A=1 ${{ steps.cc.outputs.docker-args }}'; To = ''
                Also = "    steps:`n", "    steps:`n      - uses: a/b@c`n        with:`n          extra-args: --privileged`n"; Message = '*no one-line extra-args: beside*' }
            @{ Name = 'options over several lines'; From = ' ${{ steps.cc'; To = "`n            name: x `${{ steps.cc"; Message = "*has 'name: x*" }
            @{ Name = 'an option without its value'; From = '-e A=1 ${{ steps.cc.outputs.docker-args }}'; To = '-e'; Message = '*passes the engine -e without a value*' }
            @{ Name = 'a variable passed by its name alone'; From = '-e A=1'; To = '-e A'; Message = '*passes the engine -e A, not -e NAME=value*' }
            @{ Name = 'another action'; From = "- uses: Kataglyphis/ANTfrastructure/.github/actions/run-in-linux-container@develop`n        with:`n          extra"; To = "- uses: other/thing@v1`n        with:`n          extra"; Message = "*input of 'other/thing@v1'*" }
            @{ Name = 'a blank line in the script'; From = '            --flutter-dir'; To = "`n            --flutter-dir"; Message = '*blank or a deeper line in a folded script, before: --flutter-dir*' }
            @{ Name = 'a deeper line in the script'; From = '            --arch'; To = '              --arch'; Message = '*blank or a deeper line in a folded script, before: --arch*' }
            @{ Name = 'an inner value that is an expression'; From = "jobs:`n  build:"; To = "env:`n  SDK: /wide`njobs:`n  build:"; Also = '"/opt/flutter"', '${{ vars.SDK }}'; Message = '*no plain value for ${{ env.SDK }}*' }
            @{ Name = 'a value over two lines'; From = "      SDK: `"/opt/flutter`"  # not the host's"; To = "      SDK: /opt`n        /flutter"; Message = '*no plain value for ${{ env.SDK }}*' }
            @{ Name = 'an empty value'; From = '"/opt/flutter"'; To = 'null'; Message = '*no plain value for ${{ env.SDK }}*' }
            @{ Name = 'variables it cannot read'; From = 'SDK: "'; To = '"SDK": "'; Message = '*cannot read the line: "SDK":*' }
            @{ Name = 'variables in one line'; From = "    env:`n"; To = "    env: { SDK: /x }`n    other:`n"; Message = '*cannot read the line: env: {*' }
            @{ Name = 'two blocks of variables'; From = '    steps:'; To = "    env:`n      SDK: /other`n    steps:"; Message = '*cannot read 2 env: blocks*' }
            @{ Name = 'a script outside a job'; From = 'jobs:'; To = 'work:'; Message = '*no jobs: and steps: above*' }
            @{ Name = 'two called workflows'; From = 'jobs:'; To = "jobs:`n  uses: ./.github/workflows/a.yml`n  uses: ./.github/workflows/b.yml"; Message = '*calls 2 workflows*' }
            @{ Name = 'a call without inputs'; From = 'jobs:'; To = "jobs:`n  uses: ./.github/workflows/a.yml"; Message = '*no with: block right after*' }
        ) {
            { Read-Workflow $From $To -Also $_['Also'] } | Should -Throw $Message
        }
    }
}
