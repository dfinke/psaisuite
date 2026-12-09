function ConvertTo-GoogleModelTurnContents {
    <#
    .SYNOPSIS
    Converts common model-turn messages to Gemini conversation content.
    #>
    param(
        [Parameter(Mandatory)][object[]]$Messages
    )

    $contents = [System.Collections.Generic.List[object]]::new()
    $modelParts = [System.Collections.Generic.List[object]]::new()
    $userParts = [System.Collections.Generic.List[object]]::new()
    $callNames = @{}
    $callMetadata = @{}

    foreach ($item in $Messages) {
        if ($item.type -eq 'function_call') {
            $callNames[[string]$item.call_id] = [string]$item.name
            $callMetadata[[string]$item.call_id] = $item.provider_metadata.google
        }
    }

    $flushModelParts = {
        if ($modelParts.Count) {
            $contents.Add(@{
                    role  = 'model'
                    parts = @($modelParts.ToArray())
                }
            )
            $modelParts.Clear()
        }
    }

    $flushUserParts = {
        if ($userParts.Count) {
            $contents.Add(@{
                    role  = 'user'
                    parts = @($userParts.ToArray())
                }
            )
            $userParts.Clear()
        }
    }

    foreach ($item in $Messages) {
        if ($item.type -eq 'function_call') {
            & $flushUserParts
            $arguments = if ($item.arguments -is [string]) {
                $item.arguments | ConvertFrom-Json
            }
            else {
                $item.arguments
            }
            if ($null -eq $arguments) { $arguments = @{} }
            $functionCall = @{
                name = [string]$item.name
                args = $arguments
            }
            $googleMetadata = $item.provider_metadata.google
            if ($googleMetadata.id) { $functionCall.id = $googleMetadata.id }
            $part = @{
                functionCall = $functionCall
            }
            if ($googleMetadata.thoughtSignature) { $part.thoughtSignature = $googleMetadata.thoughtSignature }
            $modelParts.Add($part)
            continue
        }

        if ($item.type -eq 'function_call_output') {
            & $flushModelParts
            $callId = [string]$item.call_id
            $name = [string]$callNames[$callId]
            if (-not $name) { throw "Google function result '$callId' has no matching function call." }
            $functionResponse = @{
                name     = $name
                response = @{
                    result = [string]$item.output
                }
            }
            $googleMetadata = $callMetadata[$callId]
            if ($googleMetadata.id) { $functionResponse.id = $googleMetadata.id }
            $userParts.Add(@{
                    functionResponse = $functionResponse
                }
            )
            continue
        }

        if ($item.role -notin @('user', 'assistant')) { continue }

        $text = if ($item.content -is [string]) {
            $item.content
        }
        elseif ($item.content -is [array]) {
            (@($item.content | Where-Object { $_.type -in @('input_text', 'output_text', 'text') } | ForEach-Object { [string]$_.text }) -join '')
        }
        else {
            [string]$item.content
        }
        if (-not $text) { continue }

        $part = @{
            text = $text
        }
        $googleMetadata = $item.provider_metadata.google
        if ($googleMetadata.thoughtSignature) { $part.thoughtSignature = $googleMetadata.thoughtSignature }

        if ($item.role -eq 'assistant') {
            & $flushUserParts
            $modelParts.Add($part)
        }
        else {
            & $flushModelParts
            & $flushUserParts
            $userParts.Add($part)
        }
    }

    & $flushModelParts
    & $flushUserParts
    return @($contents.ToArray())
}

function Invoke-GoogleModelTurn {
    <#
    .SYNOPSIS
    Makes one Gemini GenerateContent request and returns text or function calls.

    .DESCRIPTION
    Translates the shared model-turn contract to Gemini contents, preserves thought signatures, and normalizes usage.
    #>
    param(
        [Parameter(Mandatory)]$Request
    )

    $apiKey = if ($Request.ApiKey) {
        $Request.ApiKey
    }
    elseif ($env:GeminiKey) {
        $env:GeminiKey
    }
    else {
        $env:GEMINI_API_KEY
    }
    if (-not $apiKey) { throw 'Set GeminiKey or GEMINI_API_KEY, or pass -ApiKey to Invoke-ModelTurn.' }

    $base = if ($Request.ApiBase) {
        $Request.ApiBase
    }
    else {
        'https://generativelanguage.googleapis.com/v1beta'
    }
    $contents = @(ConvertTo-GoogleModelTurnContents -Messages $Request.Messages)
    if (-not $contents.Count) { throw 'Google Gemini requires at least one user or assistant message.' }

    $body = @{
        contents = $contents
    }
    if ($Request.Instructions) {
        $body.systemInstruction = @{
            parts = @(
                @{
                    text = $Request.Instructions
                }
            )
        }
    }
    if ($Request.Tools.Count) {
        $normalizedTools = foreach ($tool in $Request.Tools) {
            if ($tool.type -eq 'function' -and $tool.name) {
                @{
                    Name        = $tool.name
                    Description = $tool.description
                    Parameters  = $tool.parameters
                }
            }
            else {
                $tool
            }
        }
        $toolSchemas = @(ConvertTo-ProviderToolSchema -Tools @($normalizedTools) -Provider google)
        if ($toolSchemas.Count) {
            $body.tools = @(
                @{
                    functionDeclarations = $toolSchemas
                }
            )
            $body.toolConfig = @{
                functionCallingConfig = @{
                    mode = 'AUTO'
                }
            }
        }
    }

    $modelName = [Uri]::EscapeDataString([string]$Request.Model)
    $uri = '{0}/models/{1}:generateContent' -f $base.TrimEnd('/'), $modelName
    $response = Invoke-RestMethod -Uri $uri -Method Post -Headers @{
        'x-goog-api-key' = $apiKey
    } -ContentType 'application/json' -Body ($body | ConvertTo-Json -Depth 100 -Compress) -TimeoutSec $Request.TimeoutSec

    if (-not $response.candidates -or -not $response.candidates.Count) {
        $blockReason = [string]$response.promptFeedback.blockReason
        if ($blockReason) { throw "Google Gemini returned no candidates. Prompt block reason: $blockReason." }
        throw 'Google Gemini returned no candidates.'
    }

    $candidate = $response.candidates[0]
    $output = [System.Collections.Generic.List[object]]::new()
    foreach ($part in $candidate.content.parts) {
        if ($part.text) {
            $message = @{
                type    = 'message'
                role    = 'assistant'
                content = @(
                    @{
                        type = 'output_text'
                        text = [string]$part.text
                    }
                )
            }
            if ($part.thoughtSignature) {
                $message.provider_metadata = @{
                    google = @{
                        thoughtSignature = $part.thoughtSignature
                    }
                }
            }
            $output.Add($message)
        }
        if ($part.functionCall) {
            $functionCall = $part.functionCall
            $callId = if ($functionCall.id) {
                [string]$functionCall.id
            }
            else {
                'google-{0}-{1}' -f $response.responseId, [guid]::NewGuid().ToString('N')
            }
            $providerMetadata = @{}
            if ($functionCall.id) { $providerMetadata.id = [string]$functionCall.id }
            if ($part.thoughtSignature) { $providerMetadata.thoughtSignature = [string]$part.thoughtSignature }
            $call = @{
                type      = 'function_call'
                call_id   = $callId
                name      = [string]$functionCall.name
                arguments = if ($functionCall.args) { $functionCall.args | ConvertTo-Json -Depth 100 -Compress } else { '{}' }
            }
            if ($providerMetadata.Count) {
                $call.provider_metadata = @{
                    google = $providerMetadata
                }
            }
            $output.Add($call)
        }
    }

    $usage = $null
    if ($response.usageMetadata) {
        $promptTokens = [long]$response.usageMetadata.promptTokenCount
        $candidateTokens = [long]$response.usageMetadata.candidatesTokenCount
        $thoughtTokens = [long]$response.usageMetadata.thoughtsTokenCount
        $usage = @{
            input_tokens          = $promptTokens
            output_tokens         = $candidateTokens + $thoughtTokens
            total_tokens          = [long]$response.usageMetadata.totalTokenCount
            input_tokens_details  = @{
                cached_tokens = [long]$response.usageMetadata.cachedContentTokenCount
            }
            output_tokens_details = @{
                reasoning_tokens = $thoughtTokens
            }
        }
    }

    [pscustomobject]@{
        Provider   = 'google'
        Model      = $Request.Model
        Id         = $response.responseId
        Output     = @($output.ToArray())
        Usage      = $usage
        StopReason = $candidate.finishReason
        Raw        = $response
    }
}
