defmodule LLMAgent.Tool do
  @moduledoc """
  Umbrella behaviour for LLMAgent tools.

  New tools implement `ad/0` returning their authoritative `LLMAgent.ToolAd`,
  plus one or more kind behaviours from `LLMAgent.Tool.Kinds.*`.

  Every built-in tool implements `ad/0` and is dispatched through
  `LLMAgent.Tool.Dispatcher`. The legacy `describe/0` and `perform/2`
  callbacks are still implemented by all of them: the agent loop falls back
  to them through `LLMAgent.Tools` when Discovery has no Ad, and MCP tools
  are reached only that way. They go when that registry is retired (PRD
  Open Question 8, ISSUES.md). See
  `docs/superpowers/specs/2026-05-03-tool-discovery-design.md`.
  """

  @type tool_result ::
          {:ok, %{output: term(), metadata: map()}}
          | {:error, Comn.Errors.ErrorStruct.t()}

  @doc "Return the authoritative tool advertisement. New tools implement this; legacy tools may omit during migration."
  @callback ad() :: LLMAgent.ToolAd.t()

  @doc "DEPRECATED. Human-readable description; superseded by ad/0. Kept until existing tools migrate."
  @callback describe() :: String.t()

  @doc "DEPRECATED. Perform a named action; superseded by per-kind callbacks. Kept until existing tools migrate."
  @callback perform(action :: String.t(), args :: map()) :: tool_result()

  @optional_callbacks ad: 0, describe: 0, perform: 2
end
