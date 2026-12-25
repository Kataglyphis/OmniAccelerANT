#requires -Version 7.0

# Byte fixtures in the image's GStreamer layout; whether a real plugin loads is not checked here.
Describe 'WindowsCapturePlugins.Common' {
    BeforeAll {
        Import-Module (Join-Path $PSScriptRoot '..\..\..\third_party\ANTfrastructure\windows\scripts\tests\TestHarness.psm1') -Function Get-TestScriptAst, Get-TestAstCommands, Invoke-WithEnv -ErrorAction Stop
        . (Join-Path $PSScriptRoot '..\Resolve-BuildModule.ps1')
        Import-BuildModule 'WindowsCapturePlugins.Common'
        $script:plugins = 'gstapp', 'gstautodetect', 'gstcoreelements', 'gstmediafoundation', 'gsttypefindfunctions', 'gstvideoconvertscale',
            'gstvideofilter', 'gstvideorate', 'gstvideotestsrc', 'gstwinks'
        # bin\ and lib\gstreamer-1.0\ as in the image, with DLLs that no app may ship, less what a case leaves out.
        function New-Runtime([string[]] $Without = @()) {
            $root = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
            $files = @('gstreamer-1.0-0', 'gstopencv-1.0-0', 'onnxruntime', 'DirectML' | ForEach-Object { "bin\$_.dll" }) +
                @($script:plugins + 'gstvpx' | ForEach-Object { "lib\gstreamer-1.0\$_.dll" })
            foreach ($file in $files) {
                if (@($Without | Where-Object { $file -like $_ }).Count -gt 0) { continue }
                $path = Join-Path $root $file
                $null = New-Item -ItemType Directory -Force -Path (Split-Path $path)
                Set-Content -LiteralPath $path -Value $file
            }
            return $root
        }
        function Get-DllName([string] $Folder) { (Get-ChildItem -LiteralPath $Folder -Filter '*.dll' -File | ForEach-Object BaseName | Sort-Object) -join ' ' }

        # The x64 build's own step, alone: the rest of Build-Windows.ps1 needs the image.
        $script:step = @(Get-TestAstCommands -Ast (Get-TestScriptAst -ScriptPath (Join-Path $PSScriptRoot '..\Build-Windows.ps1')) -Name 'Invoke-BuildStep' |
                Where-Object { $_.Extent.Text.Contains('Bundle Media Runtime DLLs') })
        function Invoke-BuildStep { param($Context, $StepName, [scriptblock] $Script, [switch] $Critical) & $Script }
        function Write-BuildLog { }
        # $context and $stepSuffix are names the step's text reads from its script.
        function Invoke-BundleStep([string] $Root, $context = '', $stepSuffix = '') {
            $currentBuildDirFull = Join-Path $Root 'app'
            $null = New-Item -ItemType Directory -Force -Path $currentBuildDirFull
            Invoke-WithEnv @{ GSTREAMER_BIN = (Join-Path $Root 'bin') } { & ([scriptblock]::Create($script:step[0].Extent.Text)) }
            return $currentBuildDirFull
        }
    }

    It 'names every missing plugin, and copies none of the others' {
        $root = New-Runtime -Without '*gstwinks.dll', '*gstmediafoundation.dll'
        $app = Join-Path $root 'app'
        { Copy-CapturePlugin -Source (Join-Path $root 'lib\gstreamer-1.0') -Destination $app } | Should -Throw '*missing from *gstreamer-1.0: gstwinks, gstmediafoundation.'
        Test-Path -LiteralPath $app | Should -BeFalse
    }

    It 'stops when a copy fails, even where the session goes on after errors' {
        $root = New-Runtime
        $before = $global:ErrorActionPreference
        $global:ErrorActionPreference = 'Continue'
        try { { Copy-CapturePlugin -Source (Join-Path $root 'lib\gstreamer-1.0') -Destination (Join-Path $root 'bin\onnxruntime.dll\sub') } | Should -Throw }
        finally { $global:ErrorActionPreference = $before }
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
}
