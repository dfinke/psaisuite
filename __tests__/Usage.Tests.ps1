BeforeAll {
    Import-Module "$PSScriptRoot/../PSAISuite.psd1" -Force
}

Describe 'Invoke-ChatCompletion -Raw token usage' {
    BeforeEach {
        $reply = @{
            status = 'completed'
            output = @(@{ type = 'message'; role = 'assistant'; content = @(@{ type = 'output_text'; text = 'Done' }) })
            usage = @{ input_tokens = 10; output_tokens = 2; input_tokens_details = @{ cached_tokens = 4 } }
        }
        Mock Invoke-RestMethod -ModuleName PSAISuite { $reply }
    }

    It 'counts DeepSeek cache hits as part of input' {
        $savedKey = $env:DeepSeekKey
        try {
            $env:DeepSeekKey = 'mock'
            $usage = (Invoke-ChatCompletion -Model deepseek:deepseek-chat -Messages 'Hi' -Raw).Usage
        } finally {
            $env:DeepSeekKey = $savedKey
        }
        $usage.InputTokens | Should -Be 10
        $usage.CachedInputTokens | Should -Be 4
        $usage.TotalTokens | Should -Be 12
    }

    It 'includes separate Anthropic cache reads and writes in input' {
        $reply = @{
            stop_reason = 'end_turn'
            content = @(@{ type = 'text'; text = 'Done' })
            usage = @{ input_tokens = 10; output_tokens = 2; cache_read_input_tokens = 4; cache_creation_input_tokens = 3 }
        }
        $usage = (Invoke-ChatCompletion -Model anthropic:claude-sonnet-4-5 -Messages 'Hi' -Raw).Usage
        $usage.CachedInputTokens | Should -Be 4
        $usage.CacheWriteInputTokens | Should -Be 3
        $usage.InputTokens | Should -Be 17
        $usage.TotalTokens | Should -Be 19
    }

    It 'aggregates OpenAI tool follow-ups and excludes incomplete counts' {
        $responses = [System.Collections.Generic.Queue[object]]::new()
        foreach ($n in 1, 2) {
            $responses.Enqueue(@{
                status = 'completed'
                output = @(@{ type = 'function_call'; name = 'Get-Date'; arguments = '{}'; call_id = "call$n" })
                usage = if ($n -eq 1) { @{ input_tokens = 7; output_tokens = 3; input_tokens_details = @{ cached_tokens = 1 } } }
                        else { @{ input_tokens = 100 } }
            })
        }
        $responses.Enqueue($reply)
        Mock Invoke-RestMethod -ModuleName PSAISuite { $responses.Dequeue() }
        Mock Invoke-OpenAITool -ModuleName PSAISuite { 'mock date' }
        $usage = (Invoke-ChatCompletion -Model openai:gpt-4o -Messages 'Date?' -Tools @{ Name = 'Get-Date'; Description = 'Return the date' } -Raw).Usage
        $usage.Requests | Should -Be 3
        $usage.ReportedRequests | Should -Be 2
        $usage.InputTokens | Should -Be 17
        $usage.OutputTokens | Should -Be 5
        $usage.TotalTokens | Should -Be 22
        $usage.CachedInputTokens | Should -Be 5
        $usage.CacheWriteInputTokens | Should -Be 0
    }

    It 'returns null when usage is absent' {
        $reply.Remove('usage')
        $result = Invoke-ChatCompletion -Model openai:gpt-4o -Messages 'Hi' -Raw
        $result.PSObject.Properties.Name | Should -Contain 'Usage'
        $result.Usage | Should -BeNullOrEmpty
    }

    It 'treats zero counts as reported usage' {
        $reply.usage = @{ input_tokens = 0; output_tokens = 0 }
        $usage = (Invoke-ChatCompletion -Model openai:gpt-4o -Messages 'Hi' -Raw).Usage
        $usage.ReportedRequests | Should -Be 1
        $usage.TotalTokens | Should -Be 0
    }
}
