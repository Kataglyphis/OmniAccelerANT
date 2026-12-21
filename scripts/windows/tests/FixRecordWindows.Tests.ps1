#requires -Version 7.0
# Copyright (c) 2026 Kataglyphis
# SPDX-License-Identifier: MIT
# NOT covered: that clang-cl accepts the fixed line; only the Windows build proves it.

Describe 'The record_windows source fix' {
    BeforeAll {
        $script:fix = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..\windows\cmake\FixRecordWindows.cmake')).Path -replace '\\', '/'
        function Invoke-RecordConfigure([string]$Line) {
            $root = Join-Path $TestDrive ([guid]::NewGuid().ToString('N'))
            $null = New-Item -ItemType Directory -Force -Path "$root/plugin/audio_device"
            Set-Content "$root/CMakeLists.txt" @"
cmake_minimum_required(VERSION 3.25)
project(t LANGUAGES NONE)
add_subdirectory(plugin)
include("$script:fix")
get_target_property(sources record_windows_plugin SOURCES)
message(STATUS "SOURCES=`${sources}")
"@
            Set-Content "$root/plugin/CMakeLists.txt" 'add_custom_target(record_windows_plugin SOURCES "audio_device/record_audio_device.cpp" "other.cpp")'
            Set-Content "$root/plugin/other.cpp" 'int x;'
            Set-Content "$root/plugin/audio_device/record_audio_device.cpp" $Line
            $log = (& cmake -S $root -B "$root/b" -G Ninja 2>&1 | Out-String)
            [pscustomobject]@{ Code = $LASTEXITCODE; Log = $log; Copy = "$root/b/fixed_plugins/record_windows/audio_device/record_audio_device.cpp"; Plugin = "$root/plugin/audio_device/record_audio_device.cpp" }
        }
    }

    It 'compiles a fixed copy and leaves the shared plugin source alone' {
        $line = 'devices.push_back(flutter::EncodableMap({ {a; b}, "@x@ ${y}" }));'
        $run = Invoke-RecordConfigure $line
        $run.Code | Should -Be 0 -Because $run.Log
        (Get-Content -Raw $run.Copy).Trim() | Should -BeExactly $line.Replace('push_back', 'emplace_back')
        (Get-Content -Raw $run.Plugin).Trim() | Should -BeExactly $line
        $run.Log | Should -Match 'SOURCES=\S+/fixed_plugins/record_windows/audio_device/record_audio_device\.cpp;other\.cpp'
    }

    It 'warns and keeps the plugin source once a release has fixed it' {
        $run = Invoke-RecordConfigure 'devices.push_back(flutter::EncodableValue(flutter::EncodableMap({})));'
        $run.Code | Should -Be 0 -Because $run.Log
        $run.Log | Should -Match 'no longer needs'
        $run.Log | Should -Match 'SOURCES=audio_device/record_audio_device\.cpp;other\.cpp'
    }
}
