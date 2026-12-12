function Invoke-AnthropicModelTurn {
    param($Request)

    $key = if ($Request.ApiKey) { $Request.ApiKey } else { $env:AnthropicKey }
    if (-not $key) { throw 'Set AnthropicKey or pass -ApiKey to Invoke-ModelTurn.' }
    $base = if ($Request.ApiBase) { $Request.ApiBase } else { 'https://api.anthropic.com/v1' }

    $messages = [System.Collections.Generic.List[object]]::new()
    $pendingResults = [System.Collections.Generic.List[object]]::new()
    foreach ($item in $Request.Messages) {
        if ($item.role -eq 'system') { continue }
        if ($item.type -eq 'function_call_output') {
            $pendingResults.Add(@{ type='tool_result'; tool_use_id=$item.call_id; content=[string]$item.output })
            continue
        }
        if ($pendingResults.Count) {
            $messages.Add(@{ role='user'; content=@($pendingResults.ToArray()) })
            $pendingResults.Clear()
        }
        if ($item.type -eq 'function_call') {
            $input = if ($item.arguments -is [string]) { $item.arguments | ConvertFrom-Json -AsHashtable } else { $item.arguments }
            $messages.Add(@{ role='assistant'; content=@(@{type='tool_use';id=$item.call_id;name=$item.name;input=$input}) })
            continue
        }
        if ($item.role -in @('user','assistant')) {
            $content = if ($item.content -is [string]) {
                $item.content
            } elseif ($item.content -is [array]) {
                $textParts = @($item.content | Where-Object { $_.type -eq 'output_text' -or $_.type -eq 'text' } | ForEach-Object { [string]$_.text })
                $textParts -join ''
            } else { [string]$item.content }
            if ($content) { $messages.Add(@{ role=$item.role; content=$content }) }
        }
    }
    if ($pendingResults.Count) { $messages.Add(@{ role='user'; content=@($pendingResults.ToArray()) }) }

    $body = @{ model=$Request.Model; max_tokens=4096; messages=@($messages.ToArray()) }
    if ($Request.Instructions) { $body.system = $Request.Instructions }
    if ($Request.Tools.Count) {
        $normalizedTools = foreach ($tool in $Request.Tools) {
            if ($tool.type -eq 'function' -and $tool.name) {
                @{ Name=$tool.name; Description=$tool.description; Parameters=$tool.parameters }
            } else { $tool }
        }
        $body.tools = @(ConvertTo-ProviderToolSchema -Tools @($normalizedTools) -Provider anthropic)
        $body.tool_choice = @{type='auto'}
    }
    $response = Invoke-RestMethod -Uri ($base.TrimEnd('/') + '/messages') -Method Post -Headers @{
        'x-api-key'=$key; 'anthropic-version'='2023-06-01'; 'content-type'='application/json'
    } -Body ($body | ConvertTo-Json -Depth 100 -Compress) -TimeoutSec $Request.TimeoutSec

    $output = [System.Collections.Generic.List[object]]::new()
    foreach ($block in $response.content) {
        if ($block.type -eq 'text') {
            $output.Add(@{type='message';role='assistant';content=@(@{type='output_text';text=$block.text})})
        } elseif ($block.type -eq 'tool_use') {
            $output.Add(@{type='function_call';call_id=$block.id;name=$block.name;arguments=($block.input | ConvertTo-Json -Depth 100 -Compress)})
        }
    }
    [pscustomobject]@{Provider='anthropic';Model=$Request.Model;Id=$response.id;Output=@($output.ToArray());Usage=$response.usage;StopReason=$response.stop_reason;Raw=$response}
}
