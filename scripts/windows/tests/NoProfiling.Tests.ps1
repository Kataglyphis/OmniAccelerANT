#requires -Version 7.0

# The release check for profiling code over planted files; not covered: the real apps, which the lanes grade.
Describe 'Windows release check for profiling code' {
    BeforeAll {
        $script:root = Join-Path $PSScriptRoot '..\..\..'
        $script:check = Join-Path $PSScriptRoot '..\Test-NoProfiling.ps1'
        function Get-Marker([string]$Source, [string]$Pattern) {
            (Select-String -LiteralPath (Join-Path $script:root $Source) -Pattern $Pattern | Select-Object -First 1).Matches[0].Groups[1].Value
        }
        $script:markers = @{
            app  = Get-Marker 'lib\src\profiling\trace_export.dart' "^const String profilingMarker = '(.+)';"
            core = Get-Marker 'third_party\OxidANT\crates\probes\src\lib.rs' '^\s*pub const MARKER: &str = "(.+)";'
        }
        # An app folder whose Dart code and Rust core hold the given markers between bytes that are no text.
        function New-App([string]$App, [string]$Core) {
            $dir = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
            $null = New-Item -ItemType Directory -Path (Join-Path $dir 'data')
            $noise = [byte[]](0x7F, 0x45, 0x4C, 0x46, 0x00, 0xFF, 0xFE, 0x80)
            [IO.File]::WriteAllBytes((Join-Path $dir 'data\app.so'), $noise + [Text.Encoding]::ASCII.GetBytes($App) + $noise)
            [IO.File]::WriteAllBytes((Join-Path $dir 'oxidant.dll'), $noise + [Text.Encoding]::ASCII.GetBytes($Core) + $noise)
            return $dir
        }
    }

    It 'passes a release without either marker' {
        { & $check -AppDir (New-App '' '') } | Should -Not -Throw
    }

    It 'refuses a release with the profiling page' {
        { & $check -AppDir (New-App $markers.app '') } | Should -Throw '*data\app.so holds the profiling code*'
    }

    It 'refuses a release with the core''s probes' {
        { & $check -AppDir (New-App '' $markers.core) } | Should -Throw '*oxidant.dll holds the profiling code*'
    }

    It 'names both files that hold profiling code' {
        { & $check -AppDir (New-App $markers.app $markers.core) } | Should -Throw '*app.so holds*; oxidant.dll holds*'
    }

    It 'passes a profile build that holds both markers' {
        { & $check -AppDir (New-App $markers.app $markers.core) -ExpectPresent } | Should -Not -Throw
    }

    It 'refuses a profile build where <Name> lacks its own marker' -ForEach @(
        @{ Name = 'data\app.so'; App = 'core'; Core = 'core' }
        @{ Name = 'oxidant.dll'; App = 'app'; Core = 'app' }
    ) {
        { & $check -AppDir (New-App $markers[$App] $markers[$Core]) -ExpectPresent } | Should -Throw "*$Name lacks the profiling marker*"
    }

    It 'refuses an app without <Name>' -ForEach @(@{ Name = 'data\app.so' }, @{ Name = 'oxidant.dll' }) {
        $dir = New-App '' ''
        Remove-Item -LiteralPath (Join-Path $dir $Name)
        { & $check -AppDir $dir } | Should -Throw "*there is no $Name*"
    }

    It 'stops when a source no longer names its marker' {
        $source = Join-Path $TestDrive 'source'
        foreach ($file in 'lib\src\profiling\trace_export.dart', 'third_party\OxidANT\crates\probes\src\lib.rs') {
            $null = New-Item -ItemType Directory -Force -Path (Split-Path (Join-Path $source $file))
            Copy-Item -LiteralPath (Join-Path $script:root $file) -Destination (Join-Path $source $file)
        }
        Set-Content -LiteralPath (Join-Path $source 'third_party\OxidANT\crates\probes\src\lib.rs') -Value 'pub const MARKER: &str = "";'
        { & $check -AppDir (New-App '' '') -SourceRoot $source } | Should -Throw 'No profiling marker in third_party*'
    }
}
