#requires -Version 7.0
<#
.SYNOPSIS
    Returns one named, unexpired artifact of a workflow run, after checking it belongs to that run and commit.
.PARAMETER Repository
    owner/name.
.PARAMETER RunId
    The workflow run that uploaded the artifact.
.PARAMETER Sha
    The run's commit; an artifact from another commit is refused.
.PARAMETER Name
    The exact artifact name.
.PARAMETER Token
    A token that can read the run's artifacts (GITHUB_TOKEN in a job, `gh auth token` by hand).
.OUTPUTS
    An object with Id, Digest (sha256:...) and Size.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9_-]+/[A-Za-z0-9_.-]+$')][string]$Repository,
    [Parameter(Mandatory)][ValidatePattern('^[1-9][0-9]*$')][string]$RunId,
    [Parameter(Mandatory)][ValidatePattern('^[0-9a-f]{40}$')][string]$Sha,
    [Parameter(Mandatory)][string]$Name,
    [Parameter(Mandatory)][string]$Token,
    [string]$ApiUrl = 'https://api.github.com'
)
$ErrorActionPreference = 'Stop'
$headers = @{ Authorization = "Bearer $Token"; Accept = 'application/vnd.github+json'; 'X-GitHub-Api-Version' = '2022-11-28' }
$result = Invoke-RestMethod -Uri "$ApiUrl/repos/$Repository/actions/runs/$RunId/artifacts?per_page=100&name=$([uri]::EscapeDataString($Name))" -Headers $headers
$found = @($result.artifacts | Where-Object { $_.name -ceq $Name -and -not $_.expired })
if ($found.Count -ne 1) { throw "Expected one unexpired artifact named $Name in run $RunId, found $($found.Count)" }
$artifact = $found[0]
if ($artifact.workflow_run.id -ne [long]$RunId -or $artifact.workflow_run.head_sha -cne $Sha -or
    $artifact.digest -cnotmatch '^sha256:[0-9a-f]{64}$' -or $artifact.size_in_bytes -le 0) {
    throw "Artifact $Name does not belong to run $RunId at $Sha"
}
[pscustomobject]@{ Id = [string]$artifact.id; Digest = [string]$artifact.digest; Size = [long]$artifact.size_in_bytes }
