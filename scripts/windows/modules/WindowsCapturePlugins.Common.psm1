#requires -Version 7.0

# GStreamer loads its plugins by name, so no import table shows a missing one: the app starts and finds no camera.

Set-StrictMode -Version Latest

# The capture pipeline's plugins plus the device providers that list the cameras.
$script:CapturePlugins = 'gstcoreelements', 'gstapp', 'gsttypefindfunctions', 'gstvideoconvertscale', 'gstvideofilter',
    'gstvideorate', 'gstvideotestsrc', 'gstautodetect', 'gstwinks', 'gstmediafoundation'

function Copy-CapturePlugin {
    # All of them, or an error that names the missing ones before the first copy.
    param([Parameter(Mandatory)][string] $Source, [Parameter(Mandatory)][string] $Destination)
    # A module does not see its caller's preference, and a failed copy must stop the build too.
    $ErrorActionPreference = 'Stop'
    $files = @($script:CapturePlugins | ForEach-Object { Join-Path $Source "$_.dll" })
    $missing = @($files | Where-Object { -not (Test-Path -LiteralPath $_ -PathType Leaf) } | Split-Path -LeafBase)
    if ($missing.Count -gt 0) { throw "GStreamer plugins missing from $Source`: $($missing -join ', ')." }
    $null = New-Item -ItemType Directory -Force -Path $Destination
    Copy-Item -LiteralPath $files -Destination $Destination -Force
}

Export-ModuleMember -Function Copy-CapturePlugin
