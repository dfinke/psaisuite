function Invoke-ModelTurn {
    <# Makes exactly one model request and returns assistant content and any requested function calls without executing them. #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory,Position=0)][ValidatePattern('^([^:]+):(.+)$')][string]$Model,
        [Parameter(Mandatory)][object[]]$Messages,
        [object[]]$Tools = @(),
        [string]$Instructions,
        [string]$ApiKey,
        [string]$ApiBase,
        [int]$TimeoutSec = 600
    )
    if ($Model -notmatch '^([^:]+):(.+)$') { throw "Model must use 'provider:model' format." }
    $provider = $Matches[1].ToLowerInvariant()
    $modelName = $Matches[2]
    $registered = $script:ModelTurnProviders[$provider]
    if (-not $registered) { throw "No model-turn handler is registered for provider '$provider'. Use Register-ModelTurnProvider." }
    & $registered.Handler ([pscustomobject]@{ Provider=$provider; Model=$modelName; Messages=$Messages; Tools=$Tools; Instructions=$Instructions; ApiKey=$ApiKey; ApiBase=$ApiBase; TimeoutSec=$TimeoutSec })
}

