# Internal helpers shared by providers; these are not exported by the manifest.
function Add-AgentTokenUsage {
    param(
        [hashtable]$Totals,
        $Usage,
        [switch]$SeparateCacheTokens
    )

    if ($null -eq $Totals) {
        return
    }
    $Totals.Requests++
    $inputTokens = $Usage.input_tokens
    $outputTokens = $Usage.output_tokens
    if ($null -eq $inputTokens -or $null -eq $outputTokens) {
        return
    }

    $cached = [long]$Usage.input_tokens_details.cached_tokens
    $written = 0L
    if ($SeparateCacheTokens) {
        $cached = [long]$Usage.cache_read_input_tokens
        $written = [long]$Usage.cache_creation_input_tokens
        $inputTokens = [long]$inputTokens + $cached + $written
    }
    $Totals.InputTokens += [long]$inputTokens
    $Totals.OutputTokens += [long]$outputTokens
    $Totals.CachedInputTokens += $cached
    $Totals.CacheWriteInputTokens += $written
    $Totals.TotalTokens = $Totals.InputTokens + $Totals.OutputTokens
    $Totals.ReportedRequests++
}

function New-AgentActivity {
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Creates only an in-memory progress context and stopwatch.')]
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Provider,
        [Parameter(Mandatory)]
        [string]$Model,
        [Parameter(Mandatory)]
        [int]$MaxIterations
    )

    [pscustomobject]@{
        Id            = Get-Random -Minimum 1 -Maximum ([int]::MaxValue)
        Provider      = $Provider
        Label         = "$Provider agent: $Model"
        MaxIterations = $MaxIterations
        Round         = 1
        Stopwatch     = [System.Diagnostics.Stopwatch]::StartNew()
        Completed     = $false
    }
}

function Write-AgentActivity {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [psobject]$Activity,
        [Parameter(Mandatory)]
        [string]$Message,
        [int]$Round,
        [switch]$Completed
    )

    if ($Activity.Completed) { return }
    if ($Round -gt 0) { $Activity.Round = $Round }
    if ($Completed) {
        $Activity.Stopwatch.Stop()
        $Activity.Completed = $true
    }

    $elapsed = $Activity.Stopwatch.Elapsed.TotalSeconds.ToString('0.0', [System.Globalization.CultureInfo]::InvariantCulture)
    $status = "Round $($Activity.Round)/$($Activity.MaxIterations) | $Message | ${elapsed}s elapsed"
    Write-Verbose "[$($Activity.Provider)] $status"

    # A round limit is not a measure of work remaining. Use indeterminate progress.
    # A custom host may be unable to render progress; that must never fail the
    # model request or change its result. Keep pipeline cancellation observable.
    try {
        Write-Progress -Id $Activity.Id -Activity $Activity.Label -Status $status -PercentComplete -1 -Completed:$Completed -ErrorAction Stop
    }
    catch [System.Management.Automation.PipelineStoppedException] {
        throw
    }
    catch {
        Write-Verbose "[$($Activity.Provider)] Progress display unavailable: $($_.Exception.Message)"
    }
}
