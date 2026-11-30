# LLMAgent

The runtime half of a personal software factory: a BEAM application that
schedules and supervises the performers that do the factory's work. An LLM is
one kind of performer. It is dispatched, policed, observed and replaceable
like any other, and the runtime is built to know when not to use one.

The product is a substrate. Tools describe themselves with an Ad. Discovery
holds every Ad on offer, fed by shims that watch mDNS, the filesystem and MCP
servers. A Dispatcher is the single choke point through which every tool
call and every LLM generate passes, and it refuses everything a Policy does
not explicitly allow. Performers coordinate through a Tuple space. Every
agent step is an Event on a bus and in a durable log, and a rules runtime can
hear any of them and act through the same Dispatcher.

The first consumer is the Hub: one always-on local service that coding
clients point at instead of a vendor, fronting the private LLMs on this
network. The second is the Agent: a supervised process that runs an
orchestration loop with a Policy, a loadout of tools and a history.

The market case is `arch/mrd.md`; the requirements are `arch/prd.md`, and
the FR ids below refer to it. The spec stack under `arch/` (YANG data
models, cpn-spec action models, Gherkin scenarios, LikeC4 diagrams) is
checked by `make spec`. `guides/factory.md` walks the floor from job to
event. `docs/TRYIT.md` is the hands-on tour.

**License:** AGPL-3.0

## The substrate

```text
                 shims (mDNS, bin-watch, MCP)
                            |
                            v   Ad
   caller --query-->   Discovery   <--register-- native tool
     |                      |
     | coordinate, action   | ranked Ads
     v                      v
            Dispatcher  --Policy?--> refuse
                 |
                 | Binding adapter (module | openai_chat | exec)
                 v
             performer ----------> Event (bus + durable log)
```

A tool is described by an `LLMAgent.ToolAd`: a coordinate such as
`function.crypto.sha256`, one or more Kinds, a Binding, and three layers of
description: operational (actions, inputs, outputs), constraint (per-action
idempotency and blast radius) and affordance (declared and learned
suitability). Fidelity ranks the description: authoritative over trained over
speculative (FR-SUB-1, FR-SUB-3).

`LLMAgent.Tools.Discovery` holds every Ad on offer. It answers an
`LLMAgent.ToolQuery` by coordinate pattern, exact or prefix-glob, with ranked
candidates and never a silent pick. Ads enter by direct registration or by
announcement through the Tuple space, and a caller can subscribe by pattern
(FR-SUB-2, FR-SUB-4, FR-SUB-5).

The seven Kinds are an open registry in `LLMAgent.Tool.Kinds`, one behaviour
each: `LLMAgent.Tool.Kinds.Query`, `LLMAgent.Tool.Kinds.Action`,
`LLMAgent.Tool.Kinds.Stream`, `LLMAgent.Tool.Kinds.Compute`,
`LLMAgent.Tool.Kinds.Coordinate`, `LLMAgent.Tool.Kinds.SpawnKind` and
`LLMAgent.Tool.Kinds.Generate`. Bindings are an open registry in
`LLMAgent.Tool.Bindings`, each an `LLMAgent.Tool.Adapter`:
`LLMAgent.Tool.Adapter.Module` for a module on this node,
`LLMAgent.Tool.Adapter.OpenAIChat` for a chat-completions endpoint, and
`LLMAgent.Tool.Adapter.Exec` for a local executable. A new Kind or Binding is
added as data, not as a release (FR-SUB-6, FR-SUB-7).

`LLMAgent.Tool.Dispatcher` is the choke point. Every call resolves the Ad,
consults the caller's `LLMAgent.Tool.Policy`, checks the Kind, finds the
adapter, invokes, and emits telemetry. A Policy is explicit data: allow and
deny rules over coordinate patterns, a fidelity floor and a provenance
filter. Deny rules win, a call matching no allow rule is refused, and a call
with no Policy is refused (FR-SUB-8 to FR-SUB-11).

```elixir
alias LLMAgent.{ToolAd, ToolQuery, Tool.Policy, Tool.Dispatcher, Tools.Discovery}

ad = ToolAd.new(%{
  id: "hash.1", coordinate: "function.crypto.sha256", kinds: [:compute],
  binding: {:module, MyHasher},
  operational: %{actions: %{}}, constraint: %{idempotency: %{}, blast_radius: %{}},
  affordance: %{declared: [], learned: [], open: false}, fidelity: :authoritative,
  provenance: %{source: "my_app", produced_at: DateTime.utc_now(), based_on: [], signature: nil},
  lease: :permanent
})
:ok = Discovery.register(ad)

policy = %Policy{allow: ["function.crypto.*"], fidelity_min: :authoritative}
{:ok, digest} = Dispatcher.compute("function.crypto.sha256", "sha256", %{"data" => "hello"}, policy: policy)

{:ok, ads} = Discovery.find_all(ToolQuery.new(%{coordinate: "function.*"}))
```

The Dispatcher has one function per Kind: `query/4`, `act/5`,
`subscribe/5`, `compute/4`, `generate/4`, `participate/4` and
`spawn_child/3`. A tool joins the system by publishing an Ad; it never edits
the runtime. `LLMAgent.Tool` is the behaviour a native tool implements:
`ad/0` plus the callbacks of each Kind it declares.

## The hub path

`LLMAgent.Turn` is the canonical shape of one LLM exchange, independent of
any vendor wire format: system blocks, messages of typed content blocks,
tool definitions, tool choice, sampling parameters, a stream flag, the
requested model verbatim, and an `extra` map at every level for fields the
model has no word for (FR-TURN-1, FR-TURN-7). Two pure Codecs translate at
the edges:

- `LLMAgent.Codec.Anthropic` reads an Anthropic Messages request into a
  Turn and writes canonical stream events back as the SSE stream a Messages
  client expects.
- `LLMAgent.Codec.OpenAI` writes a Turn as a Chat Completions request and
  reads the performer's stream into canonical events.

`LLMAgent.Codec.SSE` frames the byte stream and `LLMAgent.Turn.Fold` reduces
the events to the final assistant message, so a streamed reply and its
folded form cannot disagree (FR-TURN-3, FR-TURN-5).

Every generate, streaming or not, goes through the Dispatcher under a Policy
(FR-TURN-6):

```elixir
alias LLMAgent.{Turn, Tool.Dispatcher, Tool.Policy}

turn = %Turn{
  messages: [%{role: :user, content: [%{type: :text, text: "hi", extra: %{}}], extra: %{}}]
}
policy = %Policy{allow: ["compute.llm.chat"], fidelity_min: :authoritative}

{:ok, message, provenance} =
  Dispatcher.generate("compute.llm.chat", "chat", %{turn: turn},
    policy: policy,
    into: fn event -> IO.inspect(event); :cont end
  )
```

`into` is optional. It receives canonical events (`t:LLMAgent.Turn.event/0`)
as they arrive and returns `:cont`, or `:halt` to cancel upstream. The call
returns the folded message and `%{model:, stop_reason:, usage:, latency_ms:}`.
Without an allowing Policy the performer is never contacted.

The performer is reached through `LLMAgent.LLMClient`, a behaviour whose
shipped implementation is `LLMAgent.LLMClient.OpenAI` (FR-PERF-6). LLM
endpoints on the local network are discovered over mDNS as `compute.llm.chat`
Ads with the `:openai_chat` Binding, never pinned in configuration
(FR-PERF-5).

The hub's HTTP front, where Claude Code, pi, OpenCode and T3 Code connect,
lives in `agento`, which depends on this application. `scripts/hub_probe.exs`
drives the whole path here, from a request captured from a real Claude Code
client to the SSE stream it would receive. The design is
`docs/superpowers/specs/2026-10-02-private-llm-hub-design.md`.

## Introspection

`LLMAgent.Anemos` attaches an Anemos rules runtime to the substrate. Every
Ad in Discovery becomes a module named from its coordinate (`resource.network`
is `RESOURCE_NETWORK`), its actions are verbs, and a rule calls one as
`[RESOURCE_NETWORK::ping :host "skynet001.local"]`. The call goes through the
Dispatcher under the Policy the attachment was started with, in its own
process, under a deadline (FR-INTRO-1 to FR-INTRO-3). `LLMAgent.Anemos.Tools`
holds that Policy and the coordinate behind each name; stop it and every
verb answers `{:error, :detached}`.

Any name can be asked to describe itself and answers with a look, a recon
and choices, truthfully when nothing is advertising under it (FR-INTRO-4,
FR-INTRO-5).

`LLMAgent.Anemos.Events` feeds the substrate's Events into a runtime as
events named after their topic, with tool arrivals and departures as events
of their own. A rule emits back through `LLMAgent.Anemos.Event` (the `EVENT`
module) and `LLMAgent.Anemos.Channel`, and its emits are not dispatched back
into the runtime that made them. Every Event carries a correlation id, and a
chain past the hop limit is cut and logged once (FR-EVENT-4 to FR-EVENT-6).

```elixir
{Anemos.Runtime, name: :anemos},
{LLMAgent.Anemos, runtime: :anemos, policy: %LLMAgent.Tool.Policy{allow: ["resource.*"]}}
```

`LLMAgent.Anemos` is a supervisor that starts `LLMAgent.Anemos.Tools` and,
unless given `events: false`, `LLMAgent.Anemos.Events` beside it.

## Coordination

`LLMAgent.TupleSpace` is a Linda tuple space: `out/1`, blocking `in_/2` and
`rd/2`, and the `_nowait` variants. Patterns are tuples with `:_` wildcards,
compiled by `LLMAgent.TupleSpace.Pattern` to ETS match specs. Spaces are
named, created and destroyed at runtime, each an `LLMAgent.TupleSpace.Space`
process under a DynamicSupervisor; a `:default` space starts at boot.
Mutations emit Events, reads do not (FR-COORD-1 to FR-COORD-4).

```elixir
LLMAgent.TupleSpace.out({:task, :pending, "build_report"})
{:ok, {:task, :pending, "build_report"}} = LLMAgent.TupleSpace.in_({:task, :pending, :_}, 5_000)
{:error, :no_match} = LLMAgent.TupleSpace.rd_nowait({:task, :done, :_})

{:ok, _} = LLMAgent.TupleSpace.start_space(:tasks)
LLMAgent.TupleSpace.out(:tasks, {:job, "compile"})
LLMAgent.TupleSpace.list_spaces()
```

An agent reaches any space through the `tuple_space` tool,
`LLMAgent.Tools.TupleSpace`, with JSON arrays and `"_"` as the wildcard
(FR-COORD-5).

## Agents

`LLMAgent` is an Agent: one supervised process holding a Policy, a Loadout
and a history. A prompt goes to the performer; a reply that is a tool call
is dispatched through the Dispatcher under the agent's Policy; the result is
appended and the loop repeats until the reply is plain text (FR-AGENT-1).
`LLMAgent.AgentSupervisor` starts, stops and lists agents. A root agent can
spawn, kill, list and check children through the `agent` tool,
`LLMAgent.Tools.Agent`; a child cannot spawn further children, a synchronous
child returns its final message as the tool result, and an asynchronous
child writes it to the default Tuple space (FR-AGENT-2, FR-AGENT-3).

```elixir
LLMAgent.AgentSupervisor.start_agent(name: :ops, role: :sysadmin, model: "llama3.2",
  api_host: "http://localhost:11434/v1")
LLMAgent.prompt({:global, :ops}, "What services are running?")
LLMAgent.AgentSupervisor.list_agents()
LLMAgent.AgentSupervisor.stop_agent(:ops)
```

`prompt/2` returns `:ok` at once; the reply arrives as Events. The agent
expects a tool call as JSON in the reply:

```json
{"tool": "bash", "action": "exec", "args": {"command": "systemctl list-units --type=service"}}
```

Roles come from `LLMAgent.RolePrompt`, which holds the system prompts in
`LLMAgent.Prompts.Default` and `LLMAgent.Prompts.Sysadmin`. Memory is the
`LLMAgent.Memory` behaviour with `LLMAgent.Memory.ETS` shipped; the history
is rebuilt from the durable log on restart (FR-AGENT-5). The agent still
pins its performer by `:api_host` and `:model` and carries a whitelist
rather than a Policy; both are open in ISSUES.md.

### Configuration

| Option | Default | Description |
| --- | --- | --- |
| `:name` | `LLMAgent` | Registration name, via `:global` |
| `:role` | `:default` | Loads a role-specific system prompt; `:default` or `:sysadmin` |
| `:model` | `"gpt-4"` | Model name sent to the performer |
| `:api_host` | `"http://localhost:11434/v1"` | Base URL of an OpenAI-compatible API |
| `:llm_client` | `LLMAgent.LLMClient.OpenAI` | Module implementing `LLMAgent.LLMClient` |
| `:memory` | `LLMAgent.Memory.ETS` | Module implementing `LLMAgent.Memory` |
| `:allowed_tools` | `:all` | The Loadout, as tool atoms |

The default agent started at boot reads `LLMAGENT_MODEL`,
`LLMAGENT_API_HOST` and `LLMAGENT_ROLE` from the environment through
`config/runtime.exs`. The defaults point at a local model server (FR-OPS-1).

## Native tools

Twelve tools ship, each an `LLMAgent.Tool` that publishes its own
authoritative Ad through `LLMAgent.Tools.Builtins` at boot (FR-PERF-1). The
agent loop dispatches them through the Dispatcher by the coordinates in its
`@legacy_coordinate` map and falls back to the legacy atom registry,
`LLMAgent.Tools`, only when Discovery has no Ad; MCP tools still live in
that registry. Its retirement is Open Question 8 in the PRD.

| Tool | Module | Actions | Description |
| --- | --- | --- | --- |
| bash | `LLMAgent.Tools.Bash` | `exec` | Execute shell commands |
| file | `LLMAgent.Tools.File` | `read`, `write`, `delete` | File system operations |
| web | `LLMAgent.Tools.Web` | `get`, `post` | HTTP requests |
| net | `LLMAgent.Tools.Net` | `list_interfaces`, `ping`, `resolve` | Network inspection |
| proc | `LLMAgent.Tools.Proc` | `list`, `info` | Process inspection via /proc |
| systemd | `LLMAgent.Tools.Systemd` | `status`, `start`, `stop`, `restart`, `list` | Service management |
| dbus | `LLMAgent.Tools.DBus` | `list`, `introspect`, `call` | D-Bus messaging |
| udev | `LLMAgent.Tools.Udev` | `list`, `info`, `usb`, `pci` | Device management |
| crypto | `LLMAgent.Tools.Crypto` | `sha256`, `hmac`, `generate_key`, `generate_keypair`, `sign`, `verify` | Cryptographic operations |
| inotify | `LLMAgent.Tools.Inotify` | `watch`, `poll`, `stop`, `list` | Filesystem event monitoring, backed by `LLMAgent.Tools.Inotify.Watcher` |
| tuple_space | `LLMAgent.Tools.TupleSpace` | `write`, `read`, `take`, `read_nowait`, `take_nowait`, `list_spaces`, `create_space`, `destroy_space` | JSON-aware access to the tuple space |
| agent | `LLMAgent.Tools.Agent` | `spawn`, `kill`, `list`, `status` | Lifecycle for child agents |

A tool result is `{:ok, %{output: term(), metadata: map()}}` or
`{:error, %Comn.Errors.ErrorStruct{}}`.

### Tools behind MCP servers

`LLMAgent.MCP` connects to a Model Context Protocol server as a supervised
`LLMAgent.MCP.Connection`: it performs the `initialize` handshake, discovers
tools with `tools/list`, registers each as `:{server}_{tool}`, and proxies
`tools/call` through `LLMAgent.MCP.ToolProxy`. Disconnecting unregisters
them (FR-PERF-2, FR-PERF-3). The transport is the `LLMAgent.MCP.Transport`
behaviour; `LLMAgent.MCP.Transport.HTTP` (Streamable HTTP via Req) ships.

```elixir
{:ok, _pid} = LLMAgent.MCP.connect(:github, url: "https://api.github.com/mcp",
  headers: [{"authorization", "Bearer " <> token}])
LLMAgent.MCP.tools_for(:github)
LLMAgent.MCP.list_connections()
LLMAgent.MCP.disconnect(:github)
```

MCP tools register with the legacy registry today, not with Discovery; that
drift is recorded in ISSUES.md.

### Local commands through the exec Binding

The `bin-watch.tcl` shim reads the executables in `~/bin` and advertises
each as a `command.local.*` Ad at `:speculative` fidelity, by reading
source, never by running anything. `LLMAgent.Tool.Adapter.Exec` runs one
with a positional argument list and no shell, and refuses on the command's
own signals, in order: unknown action, wrong arity, blast radius beyond the
filesystem, incomplete extraction (FR-PERF-4). Those guards are defence in
depth. The Policy still runs first and denies by default, so discovery
alone never makes a local command callable. The design is
`docs/superpowers/specs/2026-08-05-exec-binding-adapter-design.md`.

## Discovery shims

Shims run outside the runtime as external programs that write EDN
register and expire lines on stdout. `LLMAgent.Discovery.PortAdapter`
supervises one as a port, decodes each line with `LLMAgent.Discovery.Wire`,
and drives Discovery; `LLMAgent.Discovery.AdapterSupervisor` starts one
PortAdapter per entry in the `:discovery_adapters` config. A shim that dies
is restarted and takes nothing else down (FR-OPS-2, FR-OPS-5).
`LLMAgent.OSProcess` signals a shim's OS process when its port closes, so
nothing is left holding the pipe.

Two shims ship in `priv/discovery/`: `avahi-llama.tcl` watches mDNS for
`_llama._tcp` services and advertises each as a `compute.llm.chat`
performer; `bin-watch.tcl` watches `~/bin`. Both are Tcl and are tested with
tcltest under `test/tcl/`.

## Events

Every agent step emits a `Comn.Events.EventStruct` through `LLMAgent.Events`
onto `LLMAgent.EventBus` (Registry pub/sub), into `LLMAgent.EventLog`
(in-memory, queryable) and into `LLMAgent.DurableLog` (DETS, survives
restart). Events are enriched with `request_id`, `trace_id` and
`correlation_id` from the process-scoped `Comn.Contexts` (FR-EVENT-1 to
FR-EVENT-3). A direct Dispatcher call is recorded as telemetry
(`[:llmagent, :tool, kind]`), not as a bus Event; the gap against FR-EVENT-1
is in ISSUES.md.

| Topic | Type | When |
| --- | --- | --- |
| `agent.prompt` | `:prompt` | A prompt is received |
| `agent.llm_response` | `:llm_response` | The performer replies |
| `agent.tool_dispatch` | `:tool_dispatch` | The agent dispatches a tool call |
| `agent.message` | `:message` | Any message appended to history |
| `agent.error` | `:error` | Any failure |
| `agent.orphaned` | `:orphaned` | A child's parent agent went down |
| `tool.{name}` | `:invocation` | A tool runs (includes `duration_ms`) |
| `tool.inotify` | `:watch_started`, `:watch_stopped` | An inotify watch opens or closes |
| `tool.inotify.event` | `:fs_event` | A filesystem event |

```elixir
LLMAgent.EventBus.subscribe("tool.bash")
receive do
  {:event, "tool.bash", event} -> IO.inspect(event.data)
end

LLMAgent.EventLog.for_topic("agent.error")
LLMAgent.DurableLog.messages_for(:ops)
LLMAgent.DurableLog.events_for(:ops, since: "2026-02-23T00:00:00Z")
LLMAgent.Events.emit(:my_event, "tool.mytool", %{key: "value"}, __MODULE__)
```

## Utilities

`LLMAgent.Util` is the behaviour and `LLMAgent.Utils` the registry for
pluggable utilities: `LLMAgent.Utils.Encoder` and `LLMAgent.Utils.Decoder`
(`base16`, `base64`, `base64url`, `base58`, `raw`), `LLMAgent.Utils.Time`
(`now_iso8601`) and `LLMAgent.Utils.RequireBinary` (`check`, `check_many`).

```elixir
{:ok, "68656c6c6f"} = LLMAgent.Utils.call(:encoder, "base16", %{"data" => "hello"})
```

## Supervision tree

```text
LLMAgent.Supervisor (one_for_one)
+-- Task.Supervisor (LLMAgent.TaskSup)
+-- LLMAgent.Tools.Inotify.Watcher
+-- DynamicSupervisor (LLMAgent.AgentSupervisor)
|   +-- LLMAgent (name: LLMAgent)          started at boot
|   +-- LLMAgent (name: :ops)              started at runtime
+-- Registry (LLMAgent.EventBus)
+-- LLMAgent.EventLog
+-- LLMAgent.DurableLog
+-- Registry (LLMAgent.MCP.Registry)
+-- DynamicSupervisor (LLMAgent.MCP.ConnectionSupervisor)
|   +-- LLMAgent.MCP.Connection (:github)  started at runtime
+-- Registry (LLMAgent.TupleSpace.Registry)
+-- DynamicSupervisor (LLMAgent.TupleSpace.Supervisor)
|   +-- LLMAgent.TupleSpace.Space (:default)
+-- LLMAgent.Tools.Discovery
+-- LLMAgent.Discovery.AdapterSupervisor
    +-- LLMAgent.Discovery.PortAdapter     one per configured shim
```

`LLMAgent.Anemos` and `LLMAgent.Anemos.Events` are started by the host
application next to the runtime they serve. Every child restarts
independently (FR-OPS-5).

## Building and testing

Requires Elixir ~> 1.20. Dependencies: `req`, `jason`, `b58`, `ex_edn`,
`anemos` and `comn` (shared errors, events and contexts), all from
`mix.exs`. System binaries used by tools: `bash`, `ip`, `ping`, `dig`,
`ps`, `systemctl`, `busctl`, `lsblk`, `lsusb`, `lspci`, `udevadm`,
`inotifywait`; a missing one logs a warning at startup.

```sh
make build      # mix deps.get && mix compile
make test       # ExUnit, the Tcl suites, and the spec stack
make test-ex    # ExUnit only, doctests included
make test-tcl   # shims, markdown lint, spec validator, spec stack, docs guards
make spec       # arch/ manifest, YANG, cpn-spec, Gherkin, traceability
make lint-md    # house markdown rules over the prose
make docs       # ex_doc into doc/, warnings fail
make release    # MIX_ENV=prod mix release llmagent
```

`test/tcl/docs_test.tcl` fails when a public module is missing from this
file or from the ex_doc groups in `mix.exs`, or when a module carries an
`iex>` example that `test/doctest_test.exs` does not run. Nine anemos tests
fail on a fresh clone against the locked anemos; ISSUES.md records why.
