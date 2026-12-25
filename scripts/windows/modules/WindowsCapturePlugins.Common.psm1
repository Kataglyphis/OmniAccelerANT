#requires -Version 7.0

# The camera's GStreamer plugins, one list for both Windows builds; callers import the hub's WindowsMediaRuntime.Common, which finds them.

Set-StrictMode -Version Latest

# The capture pipeline's plugins plus the device providers that list the cameras.
$script:CapturePlugins = 'gstcoreelements', 'gstapp', 'gsttypefindfunctions', 'gstvideoconvertscale', 'gstvideofilter',
    'gstvideorate', 'gstvideotestsrc', 'gstautodetect', 'gstwinks', 'gstmediafoundation'

function Copy-CapturePlugin {
    # All of them, or an error that names the missing ones before the first copy.
    param([Parameter(Mandatory)][string] $Destination, [string] $Arch = '')
    Copy-GStreamerPlugin -Name $script:CapturePlugins -Destination $Destination -Arch $Arch
}

Export-ModuleMember -Function Copy-CapturePlugin
