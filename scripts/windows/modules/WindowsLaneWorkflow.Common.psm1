#requires -Version 7.0

# What a Linux lane's workflow runs in its container, for a local lane to run the same; deliberately no YAML parser.

Set-StrictMode -Version Latest

function Get-LineIndent([string] $Line) { return $Line.Length - $Line.TrimStart().Length }

function Get-NestedLine {
    # The lines indented deeper than the one at -Index, as they stand, without blank ones and comments.
    param([Parameter(Mandatory)][AllowEmptyString()][string[]] $Line, [Parameter(Mandatory)][int] $Index)
    $indent = Get-LineIndent $Line[$Index]
    for ($i = $Index + 1; $i -lt $Line.Count; $i++) {
        if ($Line[$i] -match '^\s*(#|$)') { continue }
        if ((Get-LineIndent $Line[$i]) -le $indent) { return }
        $Line[$i]
    }
}

function Get-FoldedText {
    # The one line that CI makes of the folded text below -Index. A blank or a deeper line keeps its line break there, which ends a command.
    param([Parameter(Mandatory)][AllowEmptyString()][string[]] $Line, [Parameter(Mandatory)][int] $Index)
    $indent = Get-LineIndent $Line[$Index]
    $words = [System.Collections.Generic.List[string]]::new()
    $blank = $false
    for ($i = $Index + 1; $i -lt $Line.Count; $i++) {
        if ($Line[$i] -match '^\s*$') { $blank = $true; continue }
        $own = Get-LineIndent $Line[$i]
        if ($own -le $indent) { break }
        if ($words.Count -eq 0) { $first = $own }
        if ($blank -or $own -ne $first) { throw "a local lane cannot read a blank or a deeper line in a folded script, before: $($Line[$i].Trim())" }
        $words.Add($Line[$i].Trim())
    }
    return $words -join ' '
}

function Add-LaneValue {
    # Keeps each `key: value` line as <Scope>.<key>, the name an expression gives it. A value that is no plain text takes the name away, so its use throws.
    param([Parameter(Mandatory)][hashtable] $Value, [Parameter(Mandatory)][string] $Scope, [string[]] $Line = @())
    $indent = -1
    $name = ''
    foreach ($text in $Line -replace '^(\s*)- ', '$1  ') {
        if ($indent -lt 0) { $indent = Get-LineIndent $text }
        # It continues the value above it.
        if ((Get-LineIndent $text) -gt $indent) { $Value.Remove($name); continue }
        if ($text -notmatch '^\s*(?<key>[\w-]+):(?:\s+(?<rest>.*))?$') { throw "a local lane cannot read the line: $($text.Trim())" }
        $name = "$Scope.$($Matches.key)"
        $Value.Remove($name)
        if ($Matches['rest'] -match '^(?:"(?<value>[^"\\$]*)"|''(?<value>[^''$]*)''|(?!null\b|Null\b|NULL\b)(?<value>[\w/.][^#$]*?))(?:\s+#.*|\s*)$') { $Value[$name] = $Matches.value }
    }
}

function Get-SiblingLine {
    # The indices of the lines `<Key>:` in the block that the line at -Index is in, at its indent.
    param([Parameter(Mandatory)][AllowEmptyString()][string[]] $Line, [Parameter(Mandatory)][int] $Index, [Parameter(Mandatory)][string] $Key)
    $indent = Get-LineIndent $Line[$Index]
    foreach ($step in -1, 1) {
        for ($i = $Index; $i -ge 0 -and $i -lt $Line.Count; $i += $step) {
            if ($Line[$i] -match '^\s*(#|$)') { continue }
            if ((Get-LineIndent $Line[$i]) -lt $indent) { break }
            if ((Get-LineIndent $Line[$i]) -eq $indent -and $Line[$i].Trim() -match "^${Key}:") { $i }
        }
    }
}

function Add-LaneEnvironment {
    # The env: block beside the line at -Index.
    param([Parameter(Mandatory)][hashtable] $Value, [Parameter(Mandatory)][AllowEmptyString()][string[]] $Line, [Parameter(Mandatory)][int] $Index)
    $found = @(Get-SiblingLine -Line $Line -Index $Index -Key env)
    if ($found.Count -gt 1) { throw "a local lane cannot read $($found.Count) env: blocks side by side" }
    foreach ($at in $found) {
        if ($Line[$at] -notmatch '^\s*env:\s*(#.*)?$') { throw "a local lane cannot read the line: $($Line[$at].Trim())" }
        Add-LaneValue -Value $Value -Scope env -Line @(Get-NestedLine -Line $Line -Index $at)
    }
}

function Get-LaneWorkflowLine {
    # The lines of the workflow with the container step; for linux-<arch>.yml that is the one it calls, whose inputs go to -Value.
    param([Parameter(Mandatory)][string] $Path, [Parameter(Mandatory)][hashtable] $Value)
    $lines = @(Get-Content -LiteralPath $Path)
    $calls = @(0..($lines.Count - 1) | Where-Object { $lines[$_] -match '^\s*uses:\s*\./\.github/workflows/' })
    if ($calls.Count -eq 0) { return $lines }
    if ($calls.Count -gt 1) { throw "$Path calls $($calls.Count) workflows of this repository; a lane has one" }
    $with = $calls[0] + 1
    if ("$($lines[$with])" -notmatch '^\s*with:\s*$') { throw "$Path has no with: block right after its uses: line" }
    Add-LaneValue -Value $Value -Scope inputs -Line @(Get-NestedLine -Line $lines -Index $with)
    return @(Get-Content -LiteralPath (Join-Path (Split-Path $Path) (Split-Path $lines[$calls[0]].Trim() -Leaf)))
}

function Get-LaneStep {
    # The container step around the script: at -Index: where it starts, and its extra-args. It may hold only what a local lane hands on; CI alone would follow another input.
    param([Parameter(Mandatory)][AllowEmptyString()][string[]] $Line, [Parameter(Mandatory)][int] $Index, [string] $Addon = '')
    $first = $Index
    while ($first -gt 0 -and ($Line[$first] -notmatch '^\s*- ' -or (Get-LineIndent $Line[$first]) -ge (Get-LineIndent $Line[$Index]))) { $first-- }
    $lines = @($Line[$first] -replace '^(\s*)- ', '$1  ') + @(Get-NestedLine -Line $Line -Index $first)
    $inputs = Get-LineIndent $Line[$Index]
    $extra = ''
    $uses = ''
    $inScript = $false
    $other = foreach ($text in $lines) {
        $deeper = (Get-LineIndent $text) -gt $inputs
        if ($inScript -and $deeper) { continue }
        $inScript = $text -match '^\s*script:'
        if (-not $deeper -and $text -match '^\s*extra-args:\s+(\S.*)$') { $extra = $Matches[1] }
        elseif ($text -match '^\s*uses:\s+(\S+)') { $uses = $Matches[1] }
        elseif ($deeper -or $text -notmatch '^\s*(name:\s.*|with:\s*|script:\s.*)$') { $text.Trim() }
    }
    $expected = if ($Addon) { "addon: $Addon" } else { '' }
    if ("$($other -join ', ')" -ne $expected) { throw "beside extra-args: and script: the container step has '$($other -join ', ')', a local lane expects '$expected'" }
    if ($uses -notmatch '^Kataglyphis/ANTfrastructure/\.github/actions/run-in-linux-container@') { throw "the first folded script: is an input of '$uses', not of run-in-linux-container" }
    return [pscustomobject]@{ First = $first; ExtraArgs = $extra }
}

function Resolve-LaneText {
    # The arguments in a workflow's text, with every expression filled in; an unknown one throws, as an empty argument would hide it.
    param([Parameter(Mandatory)][string] $Text, [Parameter(Mandatory)][hashtable] $Value)
    $resolved = $Text -replace '\$\{\{\s*(.+?)\s*\}\}', {
        $name = $_.Groups[1].Value
        if ($Value.ContainsKey($name)) { $Value[$name] }
        # CI's cache folder and release key; a local lane has its own volume, and a debug key signs.
        elseif ($name -match '^steps\.(cc|signing)\.outputs\.docker-args$') { '' }
        else { throw "a local lane has no plain value for `${{ $name }}" }
    }
    # No shell reads the text here, so only plain words and double quotes mean the same as in CI.
    if ($resolved -match '[^\w\s"/.,:=+@%-]') { throw "a local lane cannot read $($Matches[0]) in: $resolved" }
    return @([regex]::Matches($resolved, '(?:"[^"]*"|[^\s"])+') | ForEach-Object { $_.Value -replace '"' })
}

function Get-LaneRun {
    <#
    .SYNOPSIS
        The run of a lane's workflow: ArgumentList and Option, both for the hub's Invoke-InLinuxContainerBuild.
    .DESCRIPTION
        Reads the first folded `script:` and its step's one-line `extra-args:`, the env: blocks of its job and of the workflow, the
        one matrix row of that job, and the flat `with:` block of a caller. It throws on whatever it cannot read.
    .PARAMETER Addon
        The hub's add-on image that the lane runs in, which the container step has to name.
    #>
    param([Parameter(Mandatory)][string] $Path, [string] $Addon = '')
    $value = @{}
    $lines = @(Get-LaneWorkflowLine -Path $Path -Value $value)
    $script = 0..($lines.Count - 1) | Where-Object { $lines[$_] -match '^\s*script:\s*>-\s*$' } | Select-Object -First 1
    if ($null -eq $script) { throw "$Path has no folded script:" }
    $step = Get-LaneStep -Line $lines -Index $script -Addon $Addon
    if (-not $step.ExtraArgs) { throw "$Path has no one-line extra-args: beside its folded script:" }
    $above = @($step.First..0)
    $steps = $above | Where-Object { $lines[$_] -match '^\s*steps:\s*$' } | Select-Object -First 1
    $jobs = $above | Where-Object { $lines[$_] -match '^jobs:\s*$' } | Select-Object -First 1
    if ($null -eq $steps -or $null -eq $jobs) { throw "$Path has no jobs: and steps: above its folded script:" }

    # The job's variables come last, as they replace the workflow's.
    foreach ($index in $jobs, $steps) { Add-LaneEnvironment -Value $value -Line $lines -Index $index }
    foreach ($strategy in @(Get-SiblingLine -Line $lines -Index $steps -Key strategy)) {
        $matrix = @(Get-NestedLine -Line $lines -Index $strategy)
        $include = @(0..($matrix.Count - 1) | Where-Object { $matrix[$_] -match '^\s*include:\s*$' })
        if ($include.Count -eq 0) { continue }
        $rows = @(Get-NestedLine -Line $matrix -Index $include[0])
        if (@($rows -match '^\s*- ').Count -ne 1) { throw "$Path has more than one matrix row above its container step" }
        Add-LaneValue -Value $value -Scope matrix -Line $rows
    }

    $option = @{ Device = @(); Env = @() }
    $tokens = @(Resolve-LaneText -Text $step.ExtraArgs -Value $value)
    for ($i = 0; $i -lt $tokens.Count; $i++) {
        $flag = $tokens[$i]
        if ($flag -eq '--privileged') { $option.Privileged = $true; continue }
        if ($flag -notin '--platform', '--device', '-e') { throw "$Path passes the engine $flag, which a local lane does not hand on" }
        if (++$i -ge $tokens.Count) { throw "$Path passes the engine $flag without a value" }
        switch ($flag) {
            '--platform' { $option.Platform = $tokens[$i] }
            '--device' { $option.Device += $tokens[$i] }
            '-e' {
                # A bare name would take this host's value.
                if ($tokens[$i] -notmatch '^\w+=') { throw "$Path passes the engine -e $($tokens[$i]), not -e NAME=value" }
                $option.Env += $tokens[$i]
            }
        }
    }
    return [pscustomobject]@{
        ArgumentList = @(Resolve-LaneText -Text (Get-FoldedText -Line $lines -Index $script) -Value $value)
        Option       = $option
    }
}

Export-ModuleMember -Function Get-LaneRun
