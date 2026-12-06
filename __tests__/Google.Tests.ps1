BeforeAll {
    Import-Module "$PSScriptRoot\..\PSAISuite.psd1" -Force
}

Describe 'ConvertTo-GoogleConversation' {
    It 'maps assistant turns to Gemini model turns and keeps system instructions separate' {
        $messages = @(
            @{ role = 'system'; content = 'Be concise.' }
            @{ role = 'user'; content = 'First question' }
            @{ role = 'assistant'; content = 'First answer' }
            @{ role = 'user'; content = 'Follow-up question' }
        )
        $conversation = & (Get-Module PSAISuite) {
            param($inputMessages)
            ConvertTo-GoogleConversation -Messages $inputMessages
        } $messages

        $conversation.SystemInstruction | Should -Be 'Be concise.'
        $conversation.Contents.Count | Should -Be 3
        $conversation.Contents[0].role | Should -Be 'user'
        $conversation.Contents[0].parts[0].text | Should -Be 'First question'
        $conversation.Contents[1].role | Should -Be 'model'
        $conversation.Contents[1].parts[0].text | Should -Be 'First answer'
        $conversation.Contents[2].role | Should -Be 'user'
        $conversation.Contents[2].parts[0].text | Should -Be 'Follow-up question'
    }

    It 'rejects unsupported roles' {
        { & (Get-Module PSAISuite) {
            param($inputMessages)
            ConvertTo-GoogleConversation -Messages $inputMessages
        } @(@{ role = 'tool'; content = 'Result' }) } |
            Should -Throw 'Invalid message role: tool'
    }
}
