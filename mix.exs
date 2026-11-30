defmodule LLMAgent.MixProject do
  @moduledoc false

  use Mix.Project

  def project do
    [
      app: :LLMAgent,
      version: "0.3.0",
      elixir: "~> 1.20",
      start_permanent: Mix.env() == :prod,
      elixirc_paths: elixirc_paths(Mix.env()),
      deps: deps(),
      name: "LLMAgent",
      source_url: "https://github.com/imsmith/llmagent",
      docs: docs(),
      releases: [
        llmagent: [
          applications: [LLMAgent: :permanent]
        ]
      ]
    ]
  end

  def application do
    [
      extra_applications: [:logger],
      mod: {LLMAgent.Application, []}
    ]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  defp deps do
    [
      {:mix_test_watch, "~> 1.1", only: [:dev], runtime: false},
      {:ex_doc, "~> 0.40", only: :dev, runtime: false},
      {:bandit, "~> 1.8", only: :test},
      {:telemetry_test, "~> 0.1", only: :test},
      {:plug, "~> 1.16", only: [:test]},
      {:req, "~> 0.7"},
      {:jason, "~> 1.4"},
      {:b58, "~> 1.0"},
      {:ex_edn, github: "imsmith/ex_edn"},
      {:anemos, github: "imsmith/anemos"},
      {:comn, github: "imsmith/comn"}
    ]
  end

  # Groups follow the PRD's functional-requirement sections, substrate first.
  # test/tcl/docs_test.tcl fails when a public module is missing here.
  defp docs do
    [
      main: "readme",
      extras: [
        "README.md",
        "docs/TRYIT.md",
        "guides/factory.md",
        "arch/mrd.md",
        "arch/prd.md",
        "ISSUES.md"
      ],
      groups_for_extras: [
        "Getting started": ["README.md", "docs/TRYIT.md", "guides/factory.md"],
        Specification: ["arch/mrd.md", "arch/prd.md"],
        "Known drift": ["ISSUES.md"]
      ],
      groups_for_modules: [
        Substrate: [
          LLMAgent.ToolAd,
          LLMAgent.ToolQuery,
          LLMAgent.Tools.Discovery,
          LLMAgent.Tool,
          LLMAgent.Tool.Kinds,
          LLMAgent.Tool.Kinds.Query,
          LLMAgent.Tool.Kinds.Action,
          LLMAgent.Tool.Kinds.Stream,
          LLMAgent.Tool.Kinds.Compute,
          LLMAgent.Tool.Kinds.Coordinate,
          LLMAgent.Tool.Kinds.SpawnKind,
          LLMAgent.Tool.Kinds.Generate,
          LLMAgent.Tool.Bindings,
          LLMAgent.Tool.Adapter,
          LLMAgent.Tool.Adapter.Module,
          LLMAgent.Tool.Adapter.OpenAIChat,
          LLMAgent.Tool.Adapter.Exec,
          LLMAgent.Tool.Policy,
          LLMAgent.Tool.Dispatcher
        ],
        Hub: [
          LLMAgent.Turn,
          LLMAgent.Turn.Fold,
          LLMAgent.Codec.Anthropic,
          LLMAgent.Codec.OpenAI,
          LLMAgent.Codec.SSE,
          LLMAgent.LLMClient,
          LLMAgent.LLMClient.OpenAI
        ],
        Introspection: [
          LLMAgent.Anemos,
          LLMAgent.Anemos.Tools,
          LLMAgent.Anemos.Events,
          LLMAgent.Anemos.Channel,
          LLMAgent.Anemos.Event
        ],
        Coordination: [
          LLMAgent.TupleSpace,
          LLMAgent.TupleSpace.Space,
          LLMAgent.TupleSpace.Pattern
        ],
        Agents: [
          LLMAgent,
          LLMAgent.AgentSupervisor,
          LLMAgent.Memory,
          LLMAgent.Memory.ETS,
          LLMAgent.RolePrompt,
          LLMAgent.Prompts.Default,
          LLMAgent.Prompts.Sysadmin
        ],
        Events: [
          LLMAgent.Events,
          LLMAgent.EventBus,
          LLMAgent.EventLog,
          LLMAgent.DurableLog
        ],
        "Discovery shims": [
          LLMAgent.Discovery.AdapterSupervisor,
          LLMAgent.Discovery.PortAdapter,
          LLMAgent.Discovery.Wire,
          LLMAgent.OSProcess
        ],
        MCP: [
          LLMAgent.MCP,
          LLMAgent.MCP.Connection,
          LLMAgent.MCP.ToolProxy,
          LLMAgent.MCP.Transport,
          LLMAgent.MCP.Transport.HTTP
        ],
        "Native tools": [
          LLMAgent.Tools,
          LLMAgent.Tools.Builtins,
          LLMAgent.Tools.Agent,
          LLMAgent.Tools.Bash,
          LLMAgent.Tools.Crypto,
          LLMAgent.Tools.DBus,
          LLMAgent.Tools.File,
          LLMAgent.Tools.Inotify,
          LLMAgent.Tools.Inotify.Watcher,
          LLMAgent.Tools.Net,
          LLMAgent.Tools.Proc,
          LLMAgent.Tools.Systemd,
          LLMAgent.Tools.TupleSpace,
          LLMAgent.Tools.Udev,
          LLMAgent.Tools.Web
        ],
        Utilities: [
          LLMAgent.Util,
          LLMAgent.Utils,
          LLMAgent.Utils.Encoder,
          LLMAgent.Utils.Decoder,
          LLMAgent.Utils.Time,
          LLMAgent.Utils.RequireBinary
        ]
      ]
    ]
  end
end
