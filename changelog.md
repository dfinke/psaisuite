# v0.14.0

- Add a Google Gemini GenerateContent model-turn adapter with function-call
  handling, thought-signature preservation, and normalized usage metadata.

# v0.13.0

- Add an Anthropic Messages model-turn adapter that returns `tool_use` blocks
  in the common function-call shape and translates prior tool results.

# v0.12.0

- Add `Invoke-ModelTurn` for one provider request that returns assistant output
  and pending function calls without executing them. The OpenAI Responses
  adapter is built in. Register other providers with `Register-ModelTurnProvider`.
- Register the model argument completer for `Invoke-ModelTurn`.

# v0.11.0

- Add `Usage` to `Invoke-ChatCompletion -Raw` for OpenAI, Anthropic, and
  DeepSeek. Totals include tool follow-ups and show how many requests reported tokens.

- Send Google function parameters through the API's `parametersJsonSchema`
  field so MCP tool schemas retain JSON Schema keywords unsupported by the
  legacy typed `parameters` field.
- Map assistant messages to Gemini's `model` role so interactive harness
  follow-up turns retain their conversation history.

# v0.10.2

- Added configurable `MaxIterations` support to the Google provider so
  `New-AgentHarness` and integrations such as PSAgentLab can use their limit.
- Updated provider documentation and iteration-limit guidance.

# v0.10.1

- Added `Register-PSAIModelCompleter` so commands with a `-Model` parameter can
  reuse PSAISuite's provider and model suggestions. `Invoke-ChatCompletion` and
  `New-AgentHarness` continue to register automatically.
- Documented custom-command model completion and added coverage for provider
  suggestions and live model catalog lookup.

# v0.10.0

- Moved DeepSeek to the Responses API with PowerShell command/schema tools,
  bounded requests, effort controls, and shared progress reporting.
- Preserve DeepSeek reasoning and tool history across interactive harness turns.
  Raw completions expose Conversation for explicit stateless continuation,
  along with ToolRoot and IterationsUsed.
- Default DeepSeek's built-in file tools to the starting directory. ToolRoot
  selects another directory and remains pinned for the lifetime of a harness.
  Empty folders no longer lead to reading unrelated locations.
- Add a reusable local ToolPolicy, separate from model reasoning. Read, output,
  listing, scan, and file-count budgets can be raised or disabled; BeforeInvoke
  can allow or deny registered custom tools using resolved command metadata.
- Enforce built-in file-tool boundaries across relative/absolute paths,
  aliases, wildcard patterns, PSDrives, and links/junctions. Custom functions
  remain trusted session code; ToolRoot and ToolPolicy currently apply only
  to DeepSeek.
- Validate registered tool names, JSON arguments, and required PowerShell
  parameter sets before execution. Report incomplete responses, API failures,
  and exhausted request limits explicitly; label limited tool output.
- Keep provider requests independent of progress-rendering failures in custom
  PowerShell hosts while preserving cancellation and verbose diagnostics.
- Updated the DeepSeek guide, README, and provider guides with setup,
  migration, tool policy, continuation, and progress details.
- Added live DeepSeek tool, conversation, empty-folder, and pinned-root checks,
  plus offline filesystem/policy and PowerShell-host integration checks.

# v0.9.1

- Unified OpenAI, Anthropic, and Vercel progress reporting for request rounds, waiting,
  tool starts/completions, elapsed time, and failures. `-Verbose` retains the
  activity log without adding messages to the returned answer.
- Clear progress when a request completes or stops, and report iteration/output
  limits explicitly. Progress no longer treats the round limit as a percentage.
- Added live progress checks for OpenAI, Anthropic, and Vercel, including real tool failures,
  iteration limits, API failures, and response-stream separation.
- Increased Anthropic's per-response output limit from 1,024 to 4,096 tokens
  to leave room for thinking and the final answer during agent tool workflows.
- Report Anthropic output-token truncation explicitly instead of returning
  `No text content in response.` or executing potentially incomplete tool calls.
- Added a live Anthropic regression test that reads CSV files, identifies the
  top customer, and checks the returned PowerShell script for syntax errors.

# v0.9.0

- Added provider/model tab completion to `New-AgentHarness -Model`.
- Added `New-AgentHarness -Prompt` to run a prompt and its tool calls immediately.
- `Prompt` is the first positional parameter, so `New-AgentHarness 'Hello'`
  runs a prompt without naming the parameter.
- Without a prompt, `New-AgentHarness` now reads an interactive conversation with
  `Read-Host`, retaining user messages and final replies between turns. Enter
  `exit`, `quit`, or an empty line to finish.
- **Breaking change:** existing callers that only need the editable harness object must add
  `-PassThru`; its `GetResponse` method continues to start a fresh conversation.
- Added an explicit live test for model completion, prompt execution, tool calls,
  and interactive conversation history using configured provider credentials.

# v0.8.10

- Added the Vercel AI Gateway provider with OpenAI-compatible chat completions,
  tool calling, and bounded tool-calling rounds.
- Added the Vercel provider guide and README setup/configuration examples.

# v0.8.9

- Added `New-AgentHarness`, a configurable object with a `GetResponse` method that delegates to `Invoke-ChatCompletion`.
- New harnesses default to `openai:gpt-5.6-luna`.
- Harnesses support command names or tool schemas, editable instructions and model settings, and a tool-round limit. Each request starts a fresh conversation.
- Added README examples and regression tests for request forwarding, configuration changes, independent harnesses, tool schemas, validation, and error propagation.

# v0.8.8

- Normalize model-generated optional tool arguments before invoking PowerShell commands.
- Prevent invalid placeholder values from causing repeated tool calls, including `Get-Date` calls with zero-valued date components.
- Added regression coverage for normalized arguments and successful date-tool execution.

# v0.8.7

- Reissued the latest `main` implementation as a new release so the package includes Anthropic workflow controls.
- Added configurable Anthropic `-MaxIterations` support for successive tool-calling rounds.
- Exposed Anthropic effort, speed, and effective response metadata through `Invoke-ChatCompletion -Raw`.

# v0.8.6

- Added `-MaxIterations` support to the Anthropic provider for limiting successive tool-calling rounds.
- Added Anthropic `-EffortLevel` and `-SpeedLevel` support for adaptive thinking and service-tier selection.
- Updated the README and provider guides with Anthropic tool workflow examples.

# v0.8.5

- Preserve structured system and developer message content when sending OpenAI Responses API instructions.
- Remove stale `instructions` data when an `AGENTS.md` file is deleted during a tool workflow.
- Restore the model-dependent OpenAI `minimal` reasoning effort value.
- Add OpenAI instruction, tool workflow, and project instruction examples to the README and guide.

# v0.8.4

- OpenAI system and developer messages are sent through the Responses API `instructions` field.
- OpenAI project instruction refreshes now update the instruction context instead of appending stale developer messages to the input history.
- Improved the blueprint-driven harness workflow example to support alternate blueprint files and standard Markdown output.
- Aligned OpenAI effort validation with GPT-5.6 Luna support: `none`, `low`, `medium`, `high`, `xhigh`, and `max`.

# v0.8.3

- Added OpenAI `-MaxIterations` to control the maximum number of tool-calling rounds.
- OpenAI tool calls now return PowerShell command errors to the model for recovery.
- Added timestamped OpenAI tool workflow progress and automatic `AGENTS.md` project instruction discovery and refresh.

# v0.8.2

- Added OpenAI `-EffortLevel` and `-SpeedLevel` options to `Invoke-ChatCompletion`.
- OpenAI raw results now surface the requested levels and the effective reasoning effort and service tier returned by the Responses API.

# v0.8.1

- Thank you to Paul Naughton [GitHub](https://github.com/pauljnav) for the model tooltip and Anthropic documentation fixes PR.
- Improved `-Model` argument completion by showing provider tooltips and model description tooltips.
- Refactored provider/model registration in `Register-Models` to use a shared provider catalog and normalized model metadata for completions.
- Fixed the Anthropic guide filename and updated the README link to `guides/anthropic.md`.

# v0.8.0

- Thank you to Paul Naughton [GitHub](https://github.com/pauljnav) for the Novita and Poe provider PRs.
- Added the `Novita` provider for `Invoke-ChatCompletion`.
- Added the `Poe` provider for `Invoke-ChatCompletion`.
- Added `Novita` and `Poe` model discovery to `-Model` tab completion.
- Added setup and usage documentation for `Novita` and `Poe`, including README guide links.

# v0.7.0

- Added the `FireworksAI` provider for `Invoke-ChatCompletion`, including tool support and simplified Fireworks model naming.
- Added FireworksAI model discovery to `-Model` tab completion and documentation for setup and usage.
- Thank you to Paul Naughton [GitHub](https://github.com/pauljnav) for the FireworksAI provider PR.

# v0.6.0

- OpenAI provider migrated to use the new Responses API endpoint for improved functionality and future compatibility.
- Added tool/function calling support across the module:
  - New `-Tools` parameter in `Invoke-ChatCompletion` for specifying tool definitions.
  - OpenAI provider now supports function calling with automatic tool execution.
- Added `Invoke-WebSearch` tool using Tavily API for web search capabilities.
- Updated tests and documentation to reflect new tool support features.
- Added tool/function calling support for the xAI provider (chat completions).
- Added tool/function calling support for the Anthropic provider.
- Added tool/function calling support for the Google provider.
- Fixed Google Gemini tool handling: provide defaults for missing description/parameters instead of skipping tools.
- Added `Invoke-AICompare.ps1` demo script for comparing responses from multiple AI providers in parallel with a GUI interface.
- Added `demo-InvokeAICompare.ps1` wrapper script for easy execution of the AI comparison demo.

# v0.5.4

- Thank you to Daniel Bradley [GitHub](https://github.com/DanielBradley1), [X](https://x.com/DanielatOCN)

    - Update environment variable name for Groq API key from `GROQ_API_KEY` to `GROQ_KEY` for consistency.

# v0.5.2

- Invoke-ChatCompletion:
    - You can omit `-Messages`/`-Prompt` when piping context into `-Context`; piped input becomes the user message.
    - When both `-Messages` and piped `-Context` are provided, the context is added as a separate user message prefixed with "Context:".
- Get-OpenRouterModel improvements:
    - Added -LastWeeks to filter models by recent creation date.
    - Added -Raw to return full model metadata; default view shows Id and Created date.
    - Sorting and simple date filtering for quick discovery of new models.
- Get-GitHubModel improvements:
    - Added -Raw to return full model metadata in addition to simple Id listing.
    - Minor endpoint/format alignment and sorting.
- Azure AI provider updates:
    - Auto-select API version; uses 2024-12-01-preview for o3-mini deployments.
    - Uses max_completion_tokens and removes unsupported parameters; clearer error messages.
- Argument completer:
    - Expanded live model completion for providers: openai, google, github, openrouter, anthropic, deepseek, xai, mistral.
- Misc: small documentation touch-ups and provider consistency fixes.

# v0.5.1

- Added `Get-OpenRouterModel` function to list OpenRouter models supporting tools, with wildcard search capability.
- Added `Get-GitHubModel` function to list GitHub AI models with wildcard search capability.

# v0.4.0

- Added `generateText` alias for `Invoke-ChatCompletion` for easier usage.
- Changed default output of `Invoke-ChatCompletion` to return response text (use `-Raw` to get the full object).
- Removed `-TextOnly` parameter, added `-Raw` parameter for full response object.
- Updated help and examples for `Invoke-ChatCompletion` to reflect new behavior and parameters.
- Improved context handling and message ordering in `Invoke-ChatCompletion`.
- Minor documentation and provider updates.

# v0.3.1

- Added tab completion for the `Mistral` provider to quickly select available models.
- Renamed to Gemini to Google provider.
- Fixed order of messages in the `Invoke-ChatCompletion` function to ensure the correct sequence of user and assistant messages.

# v0.3.0

- Added support for piping data into `Invoke-ChatCompletion` (and `icc` alias) as context for prompts.
- Introduced `icc` alias for `Invoke-ChatCompletion` for easier usage.
- Added tab completion for the `-Model` parameter to quickly select available providers and models.
- Updated documentation and examples to reflect these new features.

# v0.2.5

- Added GitHub provider
- Added documentation for using GitHub models
- See [guides](guides/github.md) for setup and usage

Big thank you to [the-mentor](https://github.com/the-mentor)
- You can now use $env:OLLAMA_HOST and $env:OllamaKey

# v0.2.4 
Big thank you to [the-mentor](https://github.com/the-mentor)
- Added the OpenRouter provider and all related materials

# v0.2.3

Big thank you to [the-mentor](https://github.com/the-mentor)
- Added the Ollama provider and all related materials
- Added the environment variable `PSAISUITE_DEFAULT_MODEL` to set a default model for the module.
- Added the environment variable `PSAISUITE_TEXT_ONLY` to return only the text from the response.

# v0.2.2

- Updated `Invoke-ChatCompletion` to accept a string as input for the `message` parameter, in addition to the existing hashtable format. This allows users to pass a simple string directly, making it easier to use without needing to create a hashtable first.

# v0.2.1

- Added Perplexity provider
- See [guides](guides/perplexity.md)

# v0.2.0

Big thank you to [the-mentor](https://github.com/the-mentor)
- Added `messages` parameter to `Invoke-ChatCompletion` for multiple messages/roles
- Updated all 
    - Providers 
    - Guides
    - Examples

Great work, great contribution!

# v0.1.1

- Added Nebius provider
- Added documentation for using Nebius models
- See [guides](guides/nebius.md) for Nebius setup and usage

- Added Mistral provider
- Added documentation for using Mistral models
- See [guides](guides/mistral.md) for Mistral setup and usage

# v0.1.0

- Changed function name from `Invoke-Completion` to `Invoke-ChatCompletion` for better clarity
- Updated all examples and documentation to use new function name
- Updated module version to reflect breaking change

# v0.0.3

- Added Groq provider
- See [examples](Examples/tryGroq.ps1)
- Added IncludeElapsedTime switch to Invoke-CodeCompletion to measure API request duration
- Added prompt to output in Invoke-CodeCompletion response object

# v0.0.2

- Added AzureAI provider
