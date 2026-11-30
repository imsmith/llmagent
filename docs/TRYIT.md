# Taking LLMAgent for a Spin

The tour follows the README: the substrate first, then the hub path, then
an agent. Each chapter stands alone once the application is running.

## Prerequisites

- Elixir ~> 1.20 and Erlang/OTP
- `tclsh` for the discovery shims (`apt install tcl`)
- An OpenAI-compatible model server for chapters 2 and 3. Ollama is the
  easiest: `ollama pull llama3.2`, and it serves on `http://localhost:11434/v1`
- `inotifywait` for the inotify tool (`apt install inotify-tools`), optional
- `avahi-utils` for mDNS discovery (chapter 4), optional

Start the application:

```sh
cd ~/github/llmagent
iex -S mix
```

The application boots a default agent reading `LLMAGENT_MODEL` (default
`gpt-4`), `LLMAGENT_API_HOST` (default `http://localhost:11434/v1`) and
`LLMAGENT_ROLE` (default `default`) from the environment. It also starts the
discovery shims listed in `config/runtime.exs`: the mDNS watcher and the
`~/bin` watcher. Nothing contacts a model server until something asks for a
generate.

## 1. The substrate: discover and dispatch under a Policy

Every built-in tool published an Ad at boot. Ask Discovery what is on offer:

```elixir
alias LLMAgent.{ToolQuery, Tools.Discovery, Tool.Policy, Tool.Dispatcher}

{:ok, ads} = Discovery.find_all(ToolQuery.new(%{coordinate: "function.*"}))
Enum.map(ads, & &1.coordinate)
```

Dispatch with no Policy and watch it refuse. Then allow the coordinate:

```elixir
Dispatcher.compute("function.crypto", "sha256", %{"data" => "hello"})
# {:error, ...}  the empty default Policy denies everything

policy = %Policy{allow: ["function.crypto"], fidelity_min: :authoritative}
Dispatcher.compute("function.crypto", "sha256", %{"data" => "hello"}, policy: policy)
```

The Dispatcher records every call as telemetry. Attach a handler before
dispatching and the call is reported:

```elixir
:telemetry.attach("tryit", [:llmagent, :tool, :compute],
  fn _event, measurements, metadata, _ -> IO.inspect({measurements, metadata}) end, nil)
Dispatcher.compute("function.crypto", "sha256", %{"data" => "hello"}, policy: policy)
```

The agent loop in chapter 3 additionally emits bus Events for each tool it
runs; a direct Dispatcher call does not (ISSUES.md).

Register a tool of your own. It joins by publishing an Ad, nothing else:

```elixir
defmodule Shout do
  @behaviour LLMAgent.Tool.Kinds.Compute
  def compute("upcase", %{"text" => t}), do: {:ok, String.upcase(t)}
end

ad = LLMAgent.ToolAd.new(%{
  id: "shout.1", coordinate: "function.text.shout", kinds: [:compute],
  binding: {:module, Shout},
  operational: %{actions: %{}}, constraint: %{idempotency: %{}, blast_radius: %{}},
  affordance: %{declared: [], learned: [], open: false}, fidelity: :authoritative,
  provenance: %{source: "iex", produced_at: DateTime.utc_now(), based_on: [], signature: nil},
  lease: :permanent
})
:ok = Discovery.register(ad)

policy = %Policy{allow: ["function.text.*"], fidelity_min: :authoritative}
Dispatcher.compute("function.text.shout", "upcase", %{"text" => "hi"}, policy: policy)
# {:ok, "HI"}
```

Subscribe to Discovery by pattern and you are told when an Ad matching it
comes or goes:

```elixir
Discovery.subscribe(ToolQuery.new(%{coordinate: "function.text.*"}), self())
Discovery.unregister("shout.1")
flush()
```

## 2. The hub path

`scripts/hub_probe.exs` runs the whole hub path inside this application: it
decodes a request captured from a real Claude Code client with
`LLMAgent.Codec.Anthropic`, dispatches it through
`LLMAgent.Tool.Dispatcher.generate/4` under a Policy to an
OpenAI-compatible performer, and writes the reply as the Anthropic SSE
stream the client would receive.

Against a known server:

```sh
mix run scripts/hub_probe.exs --host http://localhost:11434/v1 --model llama3.2 \
  --out /tmp/hub_probe.sse
cat /tmp/hub_probe.sse
```

With no `--host` it waits for an mDNS-discovered `compute.llm.chat` Ad
(chapter 4). Diagnostics go to stderr; a non-zero exit is an error result.

The same path from iex, with a Turn of your own:

```elixir
alias LLMAgent.{Turn, Tool.Policy, Tool.Dispatcher}

turn = %Turn{messages: [%{role: :user, content: [%{type: :text, text: "say hi", extra: %{}}], extra: %{}}]}
policy = %Policy{allow: ["compute.llm.chat"], fidelity_min: :authoritative}

Dispatcher.generate("compute.llm.chat", "chat", %{turn: turn},
  policy: policy, into: fn event -> IO.inspect(event); :cont end)
```

This needs a `compute.llm.chat` Ad in Discovery, which mDNS provides
(chapter 4). The codecs are pure, so you can watch a translation without any
server:

```elixir
{:ok, turn} = LLMAgent.Codec.Anthropic.decode_request(%{
  "model" => "claude", "max_tokens" => 64,
  "messages" => [%{"role" => "user", "content" => "hi"}]})
LLMAgent.Codec.OpenAI.encode_request(turn, "llama3.2")
```

The HTTP front that Claude Code or pi connect to is agento's; this
repository holds the Turn, the codecs and the dispatch.

## 3. An agent

Start an agent pointed at your model server and give it a prompt:

```elixir
LLMAgent.AgentSupervisor.start_agent(
  name: :test, role: :sysadmin, model: "llama3.2",
  api_host: "http://localhost:11434/v1")

LLMAgent.prompt({:global, :test}, "What's the hostname of this machine?")
```

`prompt/2` returns `:ok` at once. The agent sends the history to the
performer; a reply shaped like
`{"tool":"bash","action":"exec","args":{"command":"hostname"}}` is
dispatched, its result appended, and the loop runs until the reply is plain
text. Watch it happen:

```elixir
for topic <- ["agent.prompt", "agent.llm_response", "agent.tool_dispatch", "agent.message", "tool.bash"] do
  LLMAgent.EventBus.subscribe(topic)
end
LLMAgent.prompt({:global, :test}, "List the files in /tmp")
flush()
```

Inspect the history and the logs:

```elixir
:sys.get_state({:global, :test}).history |> List.last()
LLMAgent.DurableLog.messages_for(:test)
LLMAgent.EventLog.for_topic("agent.error")
```

Stop the agent and start it again under the same name. The history comes
back from the durable log:

```elixir
LLMAgent.AgentSupervisor.stop_agent(:test)
LLMAgent.AgentSupervisor.start_agent(name: :test, role: :sysadmin, model: "llama3.2",
  api_host: "http://localhost:11434/v1")
length(:sys.get_state({:global, :test}).history)
```

Several agents run at once with isolated histories:

```elixir
LLMAgent.AgentSupervisor.start_agent(name: :two, role: :default, model: "llama3.2",
  api_host: "http://localhost:11434/v1")
LLMAgent.prompt({:global, :two}, "What is the capital of France?")
LLMAgent.AgentSupervisor.list_agents()
```

What to watch for:

- **No tool JSON.** The sysadmin prompt states the exact shape. Small models
  comply unevenly; a reply with prose around the JSON is treated as plain
  text. Try a larger model if tool calls do not fire.
- **No auth header.** The shipped client sends none, which suits a local
  server. A vendor API needs an `LLMAgent.LLMClient` of your own.
- **The DETS file** is `data/llmagent_events.dets` under the project root.
  `LLMAgent.DurableLog.clear/0` empties it; deleting the file starts fresh.

## 4. LLM endpoints discovered over mDNS

A `llama.cpp` server announcing `_llama._tcp` on the LAN (through
`avahi-publish-service` or its own `--mdns`) is found by the
`avahi-llama.tcl` shim, which `config/runtime.exs` starts at boot outside the
test environment. Check it is running and what it found:

```elixir
DynamicSupervisor.which_children(LLMAgent.Discovery.AdapterSupervisor)
LLMAgent.Tools.Discovery.find_all(LLMAgent.ToolQuery.new(%{coordinate: "compute.llm.chat"}))
```

Each TXT record's `n_ctx` lands in `affordance.declared`, `slots` becomes
the `chat` action's concurrency, and the model id rides in the
`:openai_chat` binding payload, so a query for "an endpoint with 32k
context" is a `ToolQuery` filter. Dispatch to one as in chapter 2; the
performer is never named in configuration.

A shim is an external program writing EDN lines. You can be one:

```elixir
{:ok, line} = LLMAgent.Discovery.Wire.encode_register(ad)   # the ad from chapter 1
LLMAgent.Discovery.Wire.decode(line)
```

## 5. Local commands through the exec Binding

The `bin-watch.tcl` shim reads `~/bin` and advertises each executable as a
`command.local.*` Ad at `:speculative` fidelity. Find them, and see the
Policy refuse them by default:

```elixir
alias LLMAgent.{ToolQuery, Tools.Discovery, Tool.Policy, Tool.Dispatcher}

{:ok, [ad | _]} = Discovery.find_all(ToolQuery.new(%{coordinate: "command.local.*"}))
ad.operational.actions["run"]
ad.constraint.blast_radius

Dispatcher.act(ad, "run", %{"args" => []})
# refused: the default Policy has an empty allow list

policy = %Policy{allow: ["command.local.*"], fidelity_min: :speculative}
Dispatcher.act(ad, "run", %{"args" => ["--version"]}, nil, policy: policy)
```

Even under an allowing Policy the adapter refuses on the command's own
signals: wrong arity, a blast radius beyond the filesystem, or incomplete
extraction. No shell is ever involved; an argument containing `;` is text.

## 6. Coordination and child agents

The tuple space is the coordination medium between performers:

```elixir
LLMAgent.TupleSpace.out({:task, :pending, "build_report"})
{:ok, _} = LLMAgent.TupleSpace.in_({:task, :pending, :_}, 5_000)
{:ok, _} = LLMAgent.TupleSpace.start_space(:tasks)
LLMAgent.TupleSpace.out(:tasks, {:job, "compile"})
LLMAgent.TupleSpace.list_spaces()
```

A root agent spawns children through the `agent` tool. An asynchronous child
writes its result to the default space; a synchronous one returns it:

```elixir
LLMAgent.Tools.Agent.perform("spawn", %{
  "name" => "worker", "prompt" => "summarize the contents of /etc/hostname",
  "tools" => ["file"], "mode" => "async", "model" => "llama3.2"})
LLMAgent.TupleSpace.in_(:default, {:agent_result, :worker, :_}, 30_000)

LLMAgent.Tools.Agent.perform("spawn", %{
  "name" => "summarizer", "prompt" => "say hello",
  "tools" => ["bash"], "mode" => "sync", "timeout" => 30_000, "model" => "llama3.2"})
```

The same space from the LLM's side, with JSON arrays and `"_"` as the
wildcard:

```elixir
LLMAgent.Tools.TupleSpace.perform("write",
  %{"space" => "default", "tuple" => ["task", "worker", "do thing"]})
LLMAgent.Tools.TupleSpace.perform("take",
  %{"space" => "default", "pattern" => ["task", "_", "_"], "timeout" => 5_000})
```

## 7. Rules that hear and act

With an Anemos runtime beside the substrate, every Ad is a module and every
Event is a rule-visible event. In a host application's supervision tree:

```elixir
{Anemos.Runtime, name: :anemos},
{LLMAgent.Anemos, runtime: :anemos, policy: %LLMAgent.Tool.Policy{allow: ["resource.*"]}}
```

A rule can then say `[RESOURCE_NETWORK::ping :host "skynet001.local"]`, and a
`context "tool.inotify" { when ... }` fires on filesystem events. Ask a
module what it is from iex:

```elixir
LLMAgent.Anemos.describe("RESOURCE_NETWORK")
LLMAgent.Anemos.describe("NOTHING_HERE")
```

## Cleanup

```elixir
LLMAgent.DurableLog.clear()
LLMAgent.EventLog.clear()
LLMAgent.AgentSupervisor.stop_agent(:test)
LLMAgent.AgentSupervisor.stop_agent(:two)
```

```sh
rm data/llmagent_events.dets
```
