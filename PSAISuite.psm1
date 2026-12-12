#Requires -Version 5.1

# Get public and private function definition files
$Public = @(Get-ChildItem -Path $PSScriptRoot\Public\*.ps1 -ErrorAction SilentlyContinue)
$Providers = @(Get-ChildItem -Path $PSScriptRoot\Providers -Filter '*.ps1' -Recurse -ErrorAction SilentlyContinue)

# Dot source the files
foreach ($import in @($Public + $Providers)) {
    try {
        . $import.FullName
    }
    catch {
        Write-Error -Message "Failed to import function $($import.FullName): $_"
    }
}

if (-not $script:ModelTurnProviders) { $script:ModelTurnProviders = @{} }
Register-ModelTurnProvider -Name openai -Tooltip 'OpenAI Responses API' -Handler {
    param(
        $Request
    )
    $key = if ($Request.ApiKey) { $Request.ApiKey } elseif ($env:OPENAI_API_KEY) { $env:OPENAI_API_KEY } else { $env:OpenAIKey }
    if (-not $key) { throw 'Set OPENAI_API_KEY or OpenAIKey, or pass -ApiKey.' }
    $base = if ($Request.ApiBase) { $Request.ApiBase } else { 'https://api.openai.com/v1' }
    $body = @{ model=$Request.Model; instructions=$Request.Instructions; input=@($Request.Messages); tools=@($Request.Tools); parallel_tool_calls=$false } | ConvertTo-Json -Depth 100 -Compress
    $response = Invoke-RestMethod -Uri ($base.TrimEnd('/') + '/responses') -Method Post -Headers @{Authorization="Bearer $key"} -ContentType 'application/json' -Body $body -TimeoutSec $Request.TimeoutSec
    [pscustomobject]@{ Provider='openai'; Model=$Request.Model; Id=$response.id; Output=@($response.output); Usage=$response.usage; Raw=$response }
}
Register-ModelTurnProvider -Name anthropic -Tooltip 'Anthropic Messages API' -Handler {
    param(
        $Request
    )
    Invoke-AnthropicModelTurn -Request $Request
}
Register-ModelTurnProvider -Name google -Tooltip 'Google Gemini GenerateContent API' -Handler {
    param(
        $Request
    )
    Invoke-GoogleModelTurn -Request $Request
}

Set-Alias -Name icc -Value Invoke-ChatCompletion 
Set-Alias -Name generateText -Value Invoke-ChatCompletion 
