BeforeAll {
    Import-Module "$PSScriptRoot/../PSAISuite.psd1" -Force
}

Describe 'Invoke-ModelTurn' {
    It 'returns one OpenAI Responses result and leaves function execution to the caller' {
        $call = @{ type='function_call'; name='powershell'; call_id='call_1'; arguments='{"command":"Get-Date"}' }
        Mock Invoke-RestMethod -ModuleName PSAISuite {
            [pscustomobject]@{ id='resp_1'; output=@($call); usage=@{input_tokens=12;output_tokens=3} }
        }
        $messages = @(@{role='user';content='What time is it?'})
        $tools = @(@{type='function';name='powershell';parameters=@{type='object'}})
        $result = Invoke-ModelTurn -Model openai:test-model -Messages $messages -Tools $tools -Instructions 'Use PowerShell.' -ApiKey test-key -ApiBase 'https://example.test/v1'

        $result.Provider | Should -Be 'openai'
        $result.Model | Should -Be 'test-model'
        $result.Id | Should -Be 'resp_1'
        $result.Output[0].name | Should -Be 'powershell'
        $result.Usage.input_tokens | Should -Be 12
        Should -Invoke Invoke-RestMethod -ModuleName PSAISuite -Times 1 -ParameterFilter {
            $Uri -eq 'https://example.test/v1/responses' -and $Headers.Authorization -eq 'Bearer test-key'
        }
    }

    It 'dispatches registered provider handlers once with normalized request fields' {
        Register-ModelTurnProvider -Name testprovider -Handler {
            param($request)
            [pscustomobject]@{ Provider=$request.Provider; Model=$request.Model; Output=@(); Instructions=$request.Instructions }
        }
        $result = Invoke-ModelTurn -Model testprovider:model-x -Messages @(@{role='user';content='hello'}) -Instructions 'do one turn'
        $result.Provider | Should -Be 'testprovider'
        $result.Model | Should -Be 'model-x'
        $result.Instructions | Should -Be 'do one turn'
    }
}
