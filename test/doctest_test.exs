defmodule LLMAgent.DoctestTest do
  @moduledoc false
  use ExUnit.Case, async: false

  # Core
  doctest LLMAgent.DurableLog
  doctest LLMAgent.EventBus
  doctest LLMAgent.EventLog
  doctest LLMAgent.Events
  doctest LLMAgent.RolePrompt

  # LLM Client
  doctest LLMAgent.LLMClient.OpenAI

  # Memory
  doctest LLMAgent.Memory.ETS

  # Supervisor
  doctest LLMAgent.AgentSupervisor

  # Tuple Space
  doctest LLMAgent.TupleSpace
  doctest LLMAgent.TupleSpace.Space
  doctest LLMAgent.TupleSpace.Pattern

  # Registries
  doctest LLMAgent.Tools
  doctest LLMAgent.Utils

  # Discovery substrate
  doctest LLMAgent.ToolAd
  doctest LLMAgent.ToolQuery
  doctest LLMAgent.Tool.Kinds
  doctest LLMAgent.Tool.Bindings
  doctest LLMAgent.Tool.Policy
  doctest LLMAgent.Tool.Adapter.Exec

  # Discovery shims
  doctest LLMAgent.Discovery.Wire

  # MCP
  doctest LLMAgent.MCP
  doctest LLMAgent.MCP.Connection
  doctest LLMAgent.MCP.ToolProxy

  # Introspection
  doctest LLMAgent.Anemos
  doctest LLMAgent.Anemos.Events

  # Tools
  doctest LLMAgent.Tools.Bash
  doctest LLMAgent.Tools.Crypto
  doctest LLMAgent.Tools.File
  doctest LLMAgent.Tools.Net
  doctest LLMAgent.Tools.Proc
  doctest LLMAgent.Tools.DBus
  doctest LLMAgent.Tools.Systemd
  doctest LLMAgent.Tools.Udev
  doctest LLMAgent.Tools.Web
  doctest LLMAgent.Tools.Inotify
  doctest LLMAgent.Tools.Inotify.Watcher

  # Utilities
  doctest LLMAgent.Utils.Encoder
  doctest LLMAgent.Utils.Decoder
  doctest LLMAgent.Utils.Time
  doctest LLMAgent.Utils.RequireBinary

  # Turn
  doctest LLMAgent.Turn
  doctest LLMAgent.Turn.Fold

  # Codecs
  doctest LLMAgent.Codec.SSE
  doctest LLMAgent.Codec.Anthropic
  doctest LLMAgent.Codec.OpenAI
end
