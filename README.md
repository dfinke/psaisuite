# PSAISuite

[![PowerShell Gallery Version](https://img.shields.io/powershellgallery/v/PSAISuite?color=blue)](https://www.powershellgallery.com/packages/PSAISuite)
[![PowerShell Gallery Downloads](https://img.shields.io/powershellgallery/dt/PSAISuite)](https://www.powershellgallery.com/packages/PSAISuite)

[![License](https://img.shields.io/github/license/dfinke/PSAISuite)](https://github.com/dfinke/PSAISuite/blob/main/LICENSE)
[![GitHub stars](https://img.shields.io/github/stars/dfinke/PSAISuite?style=social)](https://github.com/dfinke/PSAISuite)
[![GitHub last commit](https://img.shields.io/github/last-commit/dfinke/PSAISuite)](https://github.com/dfinke/PSAISuite/commits/main)
[![GitHub issues](https://img.shields.io/github/issues/dfinke/PSAISuite)](https://github.com/dfinke/PSAISuite/issues)

`PSAISuite` is a high-performance, unified interface designed for systems architects and developers to integrate multiple LLMs through a standardized engineering layer.

### Single model turns

`Invoke-ModelTurn` makes one request and returns pending function calls to the
caller. It does not execute tools or run an agent loop. OpenAI Responses,
Anthropic Messages, and Google Gemini GenerateContent are built-in adapters.
Additional adapters can be registered with
`Register-ModelTurnProvider -Name <provider> -Handler <scriptblock>`. Handlers
receive a request object containing `Provider`, `Model`, `Messages`, `Tools`,
`Instructions`, `ApiKey`, `ApiBase`, and `TimeoutSec`. Return an object with
`Output`, and optionally `Id`, `Usage`, and `Raw` properties.

For Google Gemini, set `GeminiKey` or `GEMINI_API_KEY` and use the `google:` model
prefix:

```powershell
$env:GeminiKey = 'your-gemini-api-key'
Invoke-ModelTurn -Model google:gemini-4-neon -Messages @(
    @{
        role    = 'user'
        content = 'What is the capital of France?'
    }
)
```

By providing a consistent abstraction—similar to OpenAI’s SDK—it allows teams to swap, test, and benchmark responses across 15+ providers without modifying core application logic. This "Interface-First" approach brings multi-decade software architecture principles to the rapidly evolving AI landscape.

## 🧪 Benchmark Suite

Wondering which model is fastest? Most instruction-compliant? Best at reasoning?

**[PSAISuiteBenchmarks](./PSAISuiteBenchmarks/README.md)** is a built-in benchmark 
suite that runs standardized tests across all your providers in parallel and prints 
a leaderboard.
```powershell
Import-Module .\PSAISuiteBenchmarks\PSAISuiteBenchmarks.psm1 -Force

Invoke-Benchmark -Models 'anthropic:claude-sonnet-4-6', 'xAI:grok-4-1-fast-non-reasoning', 'openai:gpt-4o' -Category 'InstructionFollowing'
```

Real results. Real latency. Across all 15 providers.

Currently supported providers are:

- [Anthropic](guides/anthropic.md)
- [Azure AI Foundry](guides/azureai.md)
- [DeepSeek](guides/deepseek.md)
- [GitHub](guides/github.md)
- [Google](guides/google.md)
- [Groq](guides/groq.md)
- [Inception](guides/inception.md)
- [Mistral](guides/mistral.md)
- [Nebius](guides/nebius.md)
- [Novita](guides/novita.md)
- [Ollama](guides/ollama.md)
- [OpenAI](guides/openai.md)
- [OpenRouter](guides/openrouter.md)
- [Poe](guides/poe.md)
- [Perplexity](guides/perplexity.md)
- [Vercel AI Gateway](guides/vercel.md)
- [xAI](guides/xai.md)

## In Action

![alt text](assets/InvokeChatCompletion.png)

## Installation
You can install the module from the PowerShell Gallery.

```powershell
Install-Module PSAISuite
```

🏗️ Architectural Core
Provider Agnostic: Designed to prevent vendor lock-in through a decoupled interface.

Parallel Execution: Built-in benchmarking for real-time latency and instruction-compliance testing.

Context-Aware Piping: Engineered to handle massive data streams as context directly from the PowerShell pipeline.

## Setup
To get started, you will need API Keys for the providers you intend to use.

The API Keys need to be be set as environment variables.

Set the API keys.

```powershell
$env:OpenAIKey="your-openai-api-key"
$env:AnthropicKey="your-anthropic-api-key"
$env:GeminiKey="your-google-gemini-api-key"
$env:NebiusKey="your-nebius-api-key"
$env:GITHUB_TOKEN="your-github-token" # Add GitHub token
# ... and so on for other providers
$env:INCEPTION_API_KEY="your-inception-api-key"
$env:AI_GATEWAY_API_KEY="your-vercel-ai-gateway-key"
```

### Azure AI Foundry

You will need to set the `AzureAIKey` and `AzureAIEndpoint` environment variables.

```powershell
$env:AzureAIKey = "your-azure-ai-key"
$env:AzureAIEndpoint = "your-azure-ai-endpoint"
```

## Usage

## Advanced Usage: Piping Data as Context

You can pipe data directly into `Invoke-ChatCompletion` (or its alias `icc`) to use it as context for your prompt. This is useful for summarizing files, analyzing command output, or providing additional information to the model.

For example:

```powershell
Get-Content .\README.md | icc -Messages "Summarize this document." -Model "openai:gpt-4o-mini"
```


You can also use the output of any command:

```powershell
Get-Process | Out-String | icc -Messages "What processes are running?" -Model "openai:gpt-4o-mini"
```



> **Tip:**
> - The `-Model` parameter supports tab completion for available providers and models. Start typing a provider (like `openai:` or `github:`) and press `Tab` to see suggestions.
> - You can use the `icc` or `generateText` alias instead of `Invoke-ChatCompletion` in all examples above.

See [PIPE-EXAMPLES.md](./PIPE-EXAMPLES.md) for more details and examples.

🛠️ Tool Calling (Function Orchestration)
PSAISuite implements native tool-calling patterns, allowing LLMs to interact with your local environment securely. This bridges the gap between static chat and high-agency autonomous actions.

- Native PowerShell Integration: Register any cmdlet or function as a tool instantly.
- Standardized Schemas: Pass custom JSON/Hashtable definitions for complex API interactions.
- Cross-Provider Support: Consistent implementation across OpenAI, Vercel, DeepSeek, xAI, Anthropic, and Google.

### Using Tools

You can pass tools to `Invoke-ChatCompletion` using the `-Tools` parameter. Tools can be specified as:
- Cmdlet objects: Pass the cmdlet directly (e.g., Get-ChildItem), and it will be registered as a tool
- Pre-defined tool schemas (hashtables): Custom tool definitions

Example using a built-in command:

```powershell
Invoke-ChatCompletion -Messages "List the files in the current directory" -Tools Get-ChildItem -Model "openai:gpt-4.1"
```

This will allow the AI model to call the `Get-ChildItem` cmdlet to list directory contents. The model may respond with something like:

```
The files in the current directory are:
- README.md
- LICENSE
- PSAISuite.psd1
- ...
```

Example with custom tool definition:

```powershell
$customTool = @{
    Name = "Get-Weather"
    Description = "Get current weather for a location"
    Parameters = @{
        type = "object"
        properties = @{
            location = @{
                type = "string"
                description = "City name"
            }
        }
        required = @("location")
    }
}

Invoke-ChatCompletion -Messages "What's the weather in New York?" -Tools $customTool -Model "openai:gpt-4o"
```

Currently, tool calling is supported for the OpenAI, Vercel, DeepSeek, xAI, Anthropic, and Google providers. Support for other providers will be added in future updates.

**New in v0.10.0:** DeepSeek uses its Responses API for local PowerShell tools. See the
[DeepSeek guide](guides/deepseek.md) for setup, thinking controls, and full
conversation continuation with reasoning and tool results.
Its built-in file tools stay inside the starting folder by default. Set
`-ToolRoot` to select another scope, and `-ToolPolicy` to configure budgets or
your own local permission callback; those decisions are separate from the model.

PSAISuite's shared PowerShell tool executor normalizes optional arguments
generated by the model. Empty values, disabled switches, and values outside a
command's declared validation range are omitted so commands such as `Get-Date`
can run reliably even when a model supplies placeholder arguments.

### Build a custom agent harness

Introduced in **v0.9.0** with prompt execution and an interactive mode; updated
in **v0.9.1** with shared provider progress and Anthropic token handling.
**v0.10.0** adds DeepSeek Responses tools, full conversation replay, and
configurable local tool policies.
**Migration:** calls that previously returned a harness object must now add
`-PassThru`; omitting `-Prompt` starts an interactive conversation.
For the original object-based walkthrough, see
[Build a Custom Agent Harness with PowerShell and PSAISuite](https://dfinke.github.io/powershell/ai/agents/automation/2026/09/12/build-a-custom-agent-harness-with-powershell-and-psaisuite.html).

`New-AgentHarness -Prompt` runs a request through PSAISuite's existing agent
loop, executes tool calls, and returns the final response:

```powershell
New-AgentHarness -Prompt 'List the files in the current directory.' -Tools Get-ChildItem
```

`Prompt` is the first positional parameter, so you can also write:

```powershell
New-AgentHarness 'What time is it?' -Tools Get-Date
```

Omit `-Prompt` to start an interactive conversation using `Read-Host`. Each
turn runs the same model/tool loop. User messages and final assistant replies
are retained for follow-up questions during the session; tool exchanges are
handled within each turn. DeepSeek also retains its full reasoning and tool
history across turns. Enter `exit`, `quit`, or an empty line to finish.

```powershell
New-AgentHarness -Model 'openai:gpt-5.6-luna' -Tools Get-Date -SystemPrompt 'Use tools when needed.' -MaxIterations 3
```

`-Model` supports the same provider and model tab completion as
`Invoke-ChatCompletion`.

OpenAI, Anthropic, DeepSeek, and Vercel show the same progress display during a request:
the model, current round, waiting status, tool starts and completions, elapsed
time, and failures. Add `-Verbose` to retain these updates as an activity log:

```powershell
New-AgentHarness 'What time is it?' -Model anthropic:claude-sonnet-5-5 -Tools Get-Date -Verbose
```

This also works in interactive mode and with `Invoke-ChatCompletion`. Progress
and verbose messages are separate from the response, so assigning or piping
the answer keeps it clean. Set `$ProgressPreference = 'SilentlyContinue'` to
hide the progress display. Updates occur at request and tool boundaries;
the waiting status is not a live thinking feed or a completion percentage.

To create an editable object without starting a request or reading input, use
`-PassThru`. Existing object-construction calls should add this switch:

```powershell
$harness = New-AgentHarness -PassThru -Model 'openai:gpt-5.6-luna' -Tools Get-ChildItem -SystemPrompt 'Use the tool to answer questions about files.' -MaxIterations 3
$harness.GetResponse('What files are here?')

$harness | Format-List Model, Tools, SystemPrompt, MaxIterations
$harness.MaxIterations = 5
```

Tools can be command names or the tool schemas accepted by
`Invoke-ChatCompletion`. The default is no tools, model `openai:gpt-5.6-luna`,
and five tool-calling rounds. Provider credentials, model overrides such as
`PSAISUITE_DEFAULT_MODEL`, and provider support follow `Invoke-ChatCompletion`.

Starting in **v0.9.1**, Anthropic requests allow up to 4,096 output tokens per response, including
thinking. If that limit is reached, the provider reports truncation and does
not execute tool calls from the incomplete response. This is separate from
`MaxIterations`, which limits the number of model/tool rounds.

`-PassThru` cannot be combined with `-Prompt`. Creating the object with
`-PassThru` makes no model request. Each `GetResponse` call uses the
current properties and starts a fresh conversation; it does not retain earlier
messages. Custom functions run with your session's permissions. DeepSeek's
built-in file tools additionally enforce `ToolRoot` and `ToolPolicy`; this is
not an operating-system sandbox. `MaxIterations` limits model requests,
including the final answer, rather than tokens or spending.

To verify prompt execution, real tool calls, interactive history, and live model
completion using your configured credentials, run the explicit live test:

```powershell
pwsh -NoProfile -File ./__tests__/Test-AgentHarnessLive.ps1
```

For the Anthropic file-reading and script-generation regression, run:

```powershell
pwsh -NoProfile -File ./__tests__/Test-AnthropicAgentHarnessLive.ps1
```

To verify progress during real OpenAI, Anthropic, DeepSeek, and Vercel requests, including tool
failures, iteration limits, and API failures:

```powershell
pwsh -NoProfile -File ./__tests__/Test-AgentProgressLive.ps1
```

### OpenAI instructions and tool workflows

OpenAI system and developer messages are sent as Responses API instructions and
remain available across tool-calling rounds. Structured text content is
supported as well:

```powershell
$messages = @(
    @{ role = 'system'; content = @(@{ type = 'input_text'; text = 'Use standard Markdown links.' }) }
    @{ role = 'developer'; content = 'Keep the response concise.' }
    @{ role = 'user'; content = 'Create an index of the project.' }
)

Invoke-ChatCompletion -Messages $messages -Model 'openai:gpt-5.6'
```

For OpenAI, Anthropic, DeepSeek, Google, and Vercel tool workflows, `-MaxIterations` controls the maximum
number of model requests, including tool rounds and the final answer, and defaults to 5:

```powershell
Invoke-ChatCompletion `
    -Messages 'Find the files and summarize their contents.' `
    -Model 'openai:gpt-5.6' `
    -Tools 'Get-ChildItem' `
    -MaxIterations 10
```

The same limit can be used with Anthropic models:

```powershell
Invoke-ChatCompletion `
    -Messages 'Find the files and summarize their contents.' `
    -Model 'anthropic:claude-3-5-sonnet-20241022' `
    -Tools 'Get-ChildItem' `
    -MaxIterations 10
```

OpenAI effort values are model-dependent. The accepted values are `none`,
`minimal`, `low`, `medium`, `high`, `xhigh`, and `max`. When an `AGENTS.md`
file is present in the current project path or one of its project ancestors,
it is loaded as project guidance and refreshed between tool rounds.

Anthropic models support adaptive thinking with `-EffortLevel` values of `low`,
`medium`, `high`, `xhigh`, and `max`. Use `-SpeedLevel fast` or
`-SpeedLevel priority` for the provider's priority-capable tier, or
`-SpeedLevel flex` to request standard-only capacity.

Using `PSAISuite` to generate chat completion responses from different providers.

### List Available Providers

You can list all available AI providers using the `Get-ChatProviders` function:

```powershell
# Get a list of all available providers
Get-ChatProviders
```

### List OpenRouter Models by Name and Get All Properties

You can list OpenRouter models by name using the `Get-OpenRouterModel` function. Use the `-Raw` switch to return all properties for matching models:

```powershell
# List all OpenRouter models with 'gpt' in their name
Get-OpenRouterModel -Name '*gpt*'

# List all OpenRouter models and return all properties
Get-OpenRouterModel -Raw

# List models by name and return all properties
Get-OpenRouterModel -Name '*gpt*' -Raw
```

The `-Raw` switch returns the full model object from the OpenRouter API, including all available properties.


### Generate Chat Completions

```powershell
# Import the module
Import-Module PSAISuite

$models = @("openai:gpt-4o", "anthropic:claude-3-5-sonnet-20240620", "azureai:gpt-4o", "nebius:meta-llama/Llama-3.3-70B-Instruct")

$message = New-ChatMessage -Prompt "What is the capital of France?"

foreach($model in $models) {
    Invoke-ChatCompletion -Messages $message -Model $model
}
```

### Generate Chat Completions - Get Full Response Object
```powershell
# Import the module
Import-Module PSAISuite

$message = New-ChatMessage -Prompt "What is the capital of France?"
Invoke-ChatCompletion -Messages $message -Raw

# You can also use the alias:
generateText -Messages $message -Raw
```
### Token usage

Starting in v0.11.0, OpenAI, Anthropic, and DeepSeek report token totals for
one completion, including follow-up requests after tool execution.

```powershell
$result = Invoke-ChatCompletion -Model 'openai:gpt-4o' -Messages 'Explain splatting.' -Raw
$result.Usage
```

`TotalTokens` is `InputTokens` plus `OutputTokens`. Input already includes
`CachedInputTokens` and `CacheWriteInputTokens`. If `ReportedRequests` is
less than `Requests`, the totals cover only requests with both counts.
`Usage` is `$null` for other providers or when no request reports both counts.
The `-Raw` switch does not pause tool execution.

See the [Google guide](guides/google.md#tool-schemas-and-follow-up-turns) for
the Gemini schema and conversation changes in this release.

### Generate Chat Completions - Using Custom Default Model
```powershell
# Import the module
Import-Module PSAISuite

$model = "openai:gpt-4o"
$message = New-ChatMessage  -Prompt "What is the capital of France?"
Invoke-ChatCompletion -Model $model -Messages $message 

# or by setting the environment variable
$env:PSAISUITE_DEFAULT_MODEL = "openai:gpt-4o"
$message = New-ChatMessage -Prompt "What is the capital of France?"
Invoke-ChatCompletion -Messages $message 
```


Note that the model name in the Invoke-ChatCompletion call uses the format - `<provider>:<model-name>`.

## Adding support for a provider

documentation coming soon

### Model completion for your commands

`Invoke-ChatCompletion` and `New-AgentHarness` have this completion registered
automatically. Register it for your own commands with a `-Model` parameter:

```powershell
Import-Module PSAISuite
Register-PSAIModelCompleter -CommandName Start-AgentWorkbench
# Multiple commands can be registered together:
Register-PSAIModelCompleter -CommandName Start-AgentWorkbench, Invoke-MyAgent
```

Keep PSAISuite imported in the session. Provider suggestions are local; model
suggestions query provider APIs and may require credentials. Completion is
advisory and does not validate the supplied model.
