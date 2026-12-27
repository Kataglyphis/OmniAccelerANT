#requires -Version 7.0

# Byte fixtures in the image's GStreamer layout; whether a real plugin loads is not checked here.
Describe 'The Windows packages'' GStreamer' {
    BeforeAll {
        Import-Module (Join-Path $PSScriptRoot '..\..\..\third_party\ANTfrastructure\windows\scripts\tests\TestHarness.psm1') -Function Get-TestScriptAst, Get-TestAstCommands, Get-TestScriptCommandBlock, Invoke-WithEnv -ErrorAction Stop
        . (Join-Path $PSScriptRoot '..\Resolve-BuildModule.ps1')
        Import-BuildModule @('WindowsMediaRuntime.Common', 'WindowsCapturePlugins.Common')
        # The fixtures are no DLLs, so a case names the files that count as built for the other machine.
        Mock -ModuleName WindowsMediaRuntime.Common Assert-PeTargetMachine {
            $foreign = @($Path | Where-Object { (Get-Content -LiteralPath $_ -Raw) -match 'foreign' })
            if ($foreign.Count -gt 0) { throw "GStreamer: $($foreign[0]) is not $Arch" }
        }
        $script:plugins = 'gstapp', 'gstautodetect', 'gstcoreelements', 'gstmediafoundation', 'gsttypefindfunctions', 'gstvideoconvertscale',
            'gstvideofilter', 'gstvideorate', 'gstvideotestsrc', 'gstwinks'
        # The files under bin\ and lib\gstreamer-1.0\ as in the image, with DLLs that no app may ship, less what a case leaves out.
        function New-Runtime([string[]] $Without = @(), [string[]] $Plugin = $script:plugins) {
            $root = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
            $files = @('gstreamer-1.0-0', 'gstopencv-1.0-0', 'onnxruntime', 'DirectML' | ForEach-Object { "bin\$_.dll" }) +
                @($Plugin + 'gstx264' | ForEach-Object { "lib\gstreamer-1.0\$_.dll" }) + 'libexec\gstreamer-1.0\gst-plugin-scanner.exe'
            foreach ($file in $files) {
                if (@($Without | Where-Object { $file -like $_ }).Count -gt 0) { continue }
                $path = Join-Path $root $file
                $null = New-Item -ItemType Directory -Force -Path (Split-Path $path)
                Set-Content -LiteralPath $path -Value $file
            }
            return $root
        }
        function Get-DllName([string] $Folder) { (Get-ChildItem -LiteralPath $Folder -Filter '*.dll' -File | ForEach-Object BaseName | Sort-Object) -join ' ' }
        function Use-Runtime([string] $Root, [scriptblock] $Script) {
            Invoke-WithEnv @{ GSTREAMER_BIN = (Join-Path $Root 'bin'); GSTREAMER_PLUGIN_DIR = $null } $Script
        }

        # The x64 build's own step, alone: the rest of Build-Windows.ps1 needs the image.
        $script:step = @(Get-TestAstCommands -Ast (Get-TestScriptAst -ScriptPath (Join-Path $PSScriptRoot '..\Build-Windows.ps1')) -Name 'Invoke-BuildStep' |
                Where-Object { $_.Extent.Text.Contains('Bundle Media Runtime DLLs') })
        function Invoke-BuildStep { param($Context, $StepName, [scriptblock] $Script, [switch] $Critical) & $Script }
        function Write-BuildLog { }
        # $context and $stepSuffix are names the step's text reads from its script.
        function Invoke-BundleStep([string] $Root, $context = '', $stepSuffix = '') {
            $currentBuildDirFull = Join-Path $Root 'app'
            $null = New-Item -ItemType Directory -Force -Path $currentBuildDirFull
            Use-Runtime $Root { & ([scriptblock]::Create($script:step[0].Extent.Text)) }
            return $currentBuildDirFull
        }

        # ObservANT's own lines from its plugin list to the VC++ runtime, with the steps between that need real DLLs left empty.
        $ast = Get-TestScriptAst -ScriptPath (Join-Path $PSScriptRoot '..\observant\Package-ObservANT.ps1')
        $lines = @($ast.EndBlock.Statements | ForEach-Object { $_.Extent.Text })
        $first = [array]::FindIndex($lines, [Predicate[string]] { $args[0] -like '$plugins = *' })
        $last = [array]::FindIndex($lines, [Predicate[string]] { $args[0] -like '*Copy-MsvcRuntime -Root*' })
        $script:observant = $lines[$first..$last] -join "`n"
        function Copy-ChainOrtBeside { }
        function Copy-ChainQnnBeside([string] $Destination) { $script:npuStage = $Destination }
        function Get-ProductDllSearchPath { }
        function Copy-PeImportClosure { 'a.dll', 'b.dll' }
        function Copy-MsvcRuntime([string] $Root, [string] $Arch) { "$Root|$Arch" }
        function Invoke-ObservantStage([string] $Root, [string] $arch = 'amd64') {
            $script:npuStage = ''
            $runtime = $Root
            $stage = Join-Path $Root 'stage'
            $plugDir = Join-Path $stage 'lib\gstreamer-1.0'
            $scanDir = Join-Path $stage 'libexec\gstreamer-1.0'
            $null = New-Item -ItemType Directory -Force -Path $plugDir, $scanDir
            Use-Runtime $Root { . ([scriptblock]::Create($script:observant)) 6>$null; $script:vcRuntime = $vcRuntime }
            return $stage
        }
        $script:observantPlugins = @([regex]::Matches(($lines[$first] -replace '\s+', ' '), "'([a-z0-9]+)'") | ForEach-Object { "gst$($_.Groups[1].Value)" })
    }

    It 'names every missing plugin, and copies none of the others' {
        $root = New-Runtime -Without '*gstwinks.dll', '*gstmediafoundation.dll'
        $app = Join-Path $root 'app'
        { Use-Runtime $root { Copy-CapturePlugin -Destination $app } } | Should -Throw '*missing from *gstreamer-1.0: gstwinks, gstmediafoundation.'
        Test-Path -LiteralPath $app | Should -BeFalse
    }

    It 'refuses a plugin of the other machine for the arm64 app' {
        $root = New-Runtime
        Set-Content -LiteralPath (Join-Path $root 'lib\gstreamer-1.0\gstwinks.dll') -Value 'foreign'
        # The build script's own call, which reads $runtime.
        $copy = Get-TestScriptCommandBlock -ScriptPath (Join-Path $PSScriptRoot '..\Build-WindowsArm64Natives.ps1') -Name 'Copy-CapturePlugin'
        $runtime = Join-Path $root 'app'
        { Use-Runtime $root { . $copy } } | Should -Throw '*gstwinks.dll is not arm64'
    }

    It 'gives the x64 app GStreamer''s DLLs and its ten plugins, and nothing the app does not ship' {
        $script:step.Count | Should -Be 1
        $app = Invoke-BundleStep (New-Runtime)
        Get-DllName $app | Should -Be 'gstreamer-1.0-0'
        Get-DllName (Join-Path $app 'gstreamer-1.0') | Should -Be ($script:plugins -join ' ')
    }

    It 'fails the x64 build without <Name>' -ForEach @(
        @{ Name = 'one plugin'; Without = '*gstmediafoundation.dll'; Message = 'GStreamer plugins missing from *: gstmediafoundation.' }
        @{ Name = 'the plugin folder'; Without = 'lib\*'; Message = 'GStreamer plugins missing from *' }
        @{ Name = 'GStreamer itself'; Without = '*'; Message = 'No GStreamer DLLs at *' }
    ) {
        $root = New-Runtime -Without $Without
        { Invoke-BundleStep $root } | Should -Throw $Message
    }

    It 'ends the x64 build when that step fails' {
        $switches = @($script:step[0].CommandElements | Where-Object { $_ -is [System.Management.Automation.Language.CommandParameterAst] } | ForEach-Object ParameterName)
        $switches | Should -Contain 'Critical'
        $switches | Should -Not -Contain 'AllowFailure'
    }

    It 'holds the only plugin list of <File>' -ForEach @(@{ File = 'Build-Windows.ps1' }, @{ File = 'Build-WindowsArm64Natives.ps1' }) {
        $ast = Get-TestScriptAst -ScriptPath (Join-Path $PSScriptRoot "..\$File")
        @(Get-TestAstCommands -Ast $ast -Name 'Copy-CapturePlugin').Count | Should -Be 1
        $ast.Extent.Text | Should -Not -Match 'gstcoreelements'
    }

    It 'gives ObservANT its plugins, the scanner and the VC++ runtime of its architecture' {
        $script:observantPlugins.Count | Should -BeGreaterOrEqual 24
        $stage = Invoke-ObservantStage (New-Runtime -Plugin ($script:observantPlugins + 'gstvpx', 'gstd3d11', 'gstisomp4')) 'arm64'
        Get-DllName (Join-Path $stage 'lib\gstreamer-1.0') | Should -Be ((@($script:observantPlugins + 'gstvpx', 'gstd3d11', 'gstisomp4') | Sort-Object) -join ' ')
        Test-Path -LiteralPath (Join-Path $stage 'libexec\gstreamer-1.0\gst-plugin-scanner.exe') | Should -BeTrue
        $script:vcRuntime | Should -Be "$stage|arm64"
        $script:npuStage | Should -Be $stage
        $null = Invoke-ObservantStage (New-Runtime -Plugin ($script:observantPlugins + 'gstvpx', 'gstd3d11', 'gstisomp4'))
        $script:npuStage | Should -Be '' -Because 'only an arm64 PC has the NPU'
    }

    It 'refuses <File> of the other machine for ObservANT' -ForEach @(
        @{ File = 'lib\gstreamer-1.0\gstsrtp.dll' }
        @{ File = 'libexec\gstreamer-1.0\gst-plugin-scanner.exe' }
    ) {
        $root = New-Runtime -Plugin ($script:observantPlugins + 'gstvpx', 'gstd3d11', 'gstisomp4')
        Set-Content -LiteralPath (Join-Path $root $File) -Value 'foreign'
        { Invoke-ObservantStage $root 'arm64' } | Should -Throw "*$(Split-Path $File -Leaf) is not arm64"
    }

    It 'packs ObservANT without <Name>: <Result>' -ForEach @(
        @{ Name = 'srtp'; Without = '*gstsrtp.dll'; Result = 'stops'; Message = '*missing from *: gstsrtp.' }
        @{ Name = 'the scanner'; Without = '*gst-plugin-scanner.exe'; Result = 'stops'; Message = '*gst-plugin-scanner.exe is missing*' }
        @{ Name = 'an optional plugin'; Without = '*gstisomp4.dll'; Result = 'warns'; Message = '' }
    ) {
        $root = New-Runtime -Plugin ($script:observantPlugins + 'gstvpx', 'gstd3d11', 'gstisomp4') -Without $Without
        if ($Message) { { Invoke-ObservantStage $root } | Should -Throw $Message }
        else { Invoke-ObservantStage $root 3>&1 | Where-Object { $_ -is [System.Management.Automation.WarningRecord] } | Should -BeLike '*gstisomp4 is not in*' }
    }
}
