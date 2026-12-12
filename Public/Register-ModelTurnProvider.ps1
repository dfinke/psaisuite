function Register-ModelTurnProvider {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][ValidatePattern('^[a-zA-Z0-9_-]+$')][string]$Name,
        [Parameter(Mandatory)][scriptblock]$Handler,
        [string]$Tooltip = "Custom model turn provider: $Name"
    )
    if (-not $script:ModelTurnProviders) { $script:ModelTurnProviders = @{} }
    $script:ModelTurnProviders[$Name.ToLowerInvariant()] = @{ Handler = $Handler; Tooltip = $Tooltip }
    if ($script:ChatCompletionProviders -and -not $script:ChatCompletionProviders.ContainsKey($Name.ToLowerInvariant())) {
        $script:ChatCompletionProviders[$Name.ToLowerInvariant()] = @{ Tooltip = $Tooltip }
    }
}
