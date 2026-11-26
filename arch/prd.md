# llmagent Product Requirements Document

**Date:** 2026-11-26 · **Status:** Retroactive, written against the as-built
tree at `bee72b1` from the design record. Companion: `arch/mrd.md`.

## Executive Summary

llmagent is the runtime half of a personal software factory: the part that
schedules and supervises the performers that do the factory's work. It is a
BEAM application. Its organizing discipline is orchestration, defined as
scheduling tasks to task performers. An LLM is one kind of performer and may
also serve as an orchestrator; neither role is intrinsic to it, and the
runtime must know when not to use one. See `arch/mrd.md` for the market case.

The product is a substrate. Tools describe themselves with an Ad; Discovery
holds every Ad on offer, fed by shims that watch mDNS, the filesystem, MCP
servers, and the local service registry; a Dispatcher is the single choke
point through which every tool call and every LLM generate passes, and it
refuses everything a Policy does not explicitly allow. Coordination between
performers goes through a Tuple space. Every action emits an Event onto a bus
and into a durable log, and a rules runtime can subscribe to any of them and
act through the same Dispatcher. Introspection verbs let a human or a rule
ask any tool what it is, what governs it, and what it can do.

The first consumer is the Hub: one always-on local service that coding
clients point at instead of a vendor, fronting the private LLMs on this
network. Vendor wire formats are Codecs at both edges; one canonical Turn
sits in the middle; every Turn flows through the Dispatcher under a Policy.
Daily use by Claude Code, pi, OpenCode, and T3 Code with no per-session setup
is the success condition.

## Vocabulary

One term per concept, used identically in conversation, documentation, and
code. These definitions are this document's own, approved by Ian on
2026-11-26 from the design doc
`docs/superpowers/specs/2026-11-26-retroactive-mrd-prd-design.md`. Terms are
never renamed; new terms are appended and cite the extract block that needs
them.

- **Job**: a thing to be done, as handed to an orchestrator.
- **Orchestrator**: decomposes a job into a plan. May be code, an LLM, a
  hybrid, or recursive.
- **Plan**: the graph of tasks an orchestrator produces from a job. Its
  shape is a Coloured Petri Net in `cpn-spec` form: places typed by YANG,
  transitions are tasks, performers bind to transitions. A plan and an
  action model are the same kind of artifact.
- **Scheduler**: routes tasks to performers; owns parallelism, ordering,
  dependencies.
- **Task**: one unit a performer can do.
- **Performer**: anything that does a task: a function, an LLM, a
  sub-orchestrator, an external service, a human.
- **Tool**: a performer the substrate can discover, describe, and dispatch
  to.
- **Ad**: a tool's self-description: id, kinds, binding, actions, blast
  radius.
- **Kind**: one of the seven canonical tool categories: query, action,
  stream, compute, coordinate, spawn, generate.
- **Binding**: how a tool is reached: module, process, remote, HTTP, MCP,
  or exec.
- **Policy**: the explicit, inspectable data that decides whether a caller
  may dispatch a given action. Deny by default.
- **Dispatcher**: the single choke point through which every tool call and
  every LLM generate passes, under a Policy.
- **Turn**: the canonical shape of one LLM exchange, independent of vendor
  wire format.
- **Codec**: a translation between a vendor wire format and a Turn.
- **Event**: a fact about something that happened, published on the bus and
  appended to the log.
- **Tuple space**: the coordination medium between performers.
- **Agent**: a supervised process that runs an orchestration loop with a
  Policy, a loadout of tools, and a history. Not a synonym for LLM.
- **Hub**: the always-on local service that fronts private LLMs for coding
  clients. llmagent's first consumer.
- **Loadout**: the set of tools an agent may dispatch to, fixed when the
  agent starts and narrowed, never widened, by its Policy. (Needed by the
  agent orchestration spec; see extract "Agent orchestration: composable
  primitives, not a monolith".)
- **Blast radius**: an action's declared reach if it misbehaves: pure, local,
  system, external, or unknown. Advisory metadata on an Ad that a Policy may
  rank on and a Binding adapter may refuse on; never a substitute for a
  Policy. (Needed by the exec binding spec; see
  extract "Discovered local commands must be invokable through a binding
  adapter".)
- **Discovery**: the registry that holds every Ad currently on offer and
  the shims that feed it from mDNS, the filesystem, MCP servers, and
  busybody. (Needed by the tool discovery spec; see extract "Tool discovery
  is service discovery, done seriously".)
- **Daemon**: a program that works without human supervision and does not
  use an LLM. An agent with the LLM removed. (Ian, extract "Agent versus
  daemon: the LLM is the only difference".)

### Words we do not use

- *assistant*: say *client* for the thing a person types into, or
  *performer* for the thing that does work.
- *copilot*: say *client*.
- *prompt engineering*: say *turn construction*.
- *agentic*: say *orchestrated*, or name the component that acts.

## Product Goals

- Every tool call and every LLM generate passes one Dispatcher under one
  named Policy, deny by default, and is recorded as an Event.
- A tool joins the system by publishing an Ad, never by editing the runtime.
- Tools on the network, on the filesystem, and behind MCP servers are
  discovered, not configured.
- An LLM is a performer like any other: dispatched, policed, observed, and
  replaceable by a daemon where the task is deterministic.
- Vendor wire formats are confined to Codecs at the edges; the canonical
  Turn is vendor-neutral and lossless within a protocol.
- A rules runtime can hear every Event and act through every tool, under
  the same Policy as everything else.
- Any tool can be asked what it is, what governs it, and what it can do, and
  answers truthfully when Discovery is down.
- The hub is boring: coding clients work against it daily with no
  per-session setup.

## Functional Requirements

Each requirement is one sentence in the Vocabulary. Ids are stable; a
requirement is withdrawn by marking it, never renumbered.

### Tool substrate

- **FR-SUB-1** A tool is described by an Ad carrying a coordinate, one or more Kinds, a Binding, an operational layer (actions, inputs, outputs), a constraint layer (per-action idempotency and blast radius), and an affordance layer (declared and learned suitability).
- **FR-SUB-2** Discovery holds every Ad on offer and answers queries by coordinate pattern, exact or prefix-glob, returning ranked candidates and never a silent pick or merge.
- **FR-SUB-3** Ads are ranked by fidelity (authoritative over trained over speculative), then confidence, then recency, and several Ads for one coordinate are normal.
- **FR-SUB-4** An Ad enters Discovery by direct registration from a trusted caller or by announcement through the Tuple space, and both paths produce identical Ads with a lease that is permanent for registered and expiring for announced.
- **FR-SUB-5** A caller can subscribe to Discovery by pattern and is told when a matching Ad is added, updated, or removed, with cleanup when the subscriber exits.
- **FR-SUB-6** Kinds are an open registry: seven canonical Kinds ship, and a new Kind is added as data, not as a runtime release.
- **FR-SUB-7** Bindings are an open registry: module, process, remote, HTTP, MCP, and exec adapters ship, and a new Binding is added as data.
- **FR-SUB-8** The Dispatcher is the single trust and observability choke point: no tool is invoked except through it, the caller's Policy is consulted before any invocation, and every call is recorded.
- **FR-SUB-9** A Policy is explicit data of allow and deny rules over coordinate patterns, plus a fidelity floor and a provenance filter; deny rules always win, and a call that matches no allow rule is refused.
- **FR-SUB-10** A Dispatcher call with no Policy is refused.
- **FR-SUB-11** The Dispatcher's authorization decision is the Policy alone; blast radius informs ranking and lets a Binding adapter refuse on a tool's own declared signals, but never stands in for a Policy.
- **FR-SUB-12** An Ad that arrives over a wire keeps every field it carried, including its honesty signals about incomplete extraction.

### Performers

- **FR-PERF-1** A native tool is a module that publishes its own authoritative Ad and implements the callbacks of each Kind it declares.
- **FR-PERF-2** A tool exposed by an MCP server is dispatched identically to a native tool: same Dispatcher, same result shape, same Events.
- **FR-PERF-3** An MCP connection is a supervised process; its tools are registered with Discovery on connect and removed on disconnect.
- **FR-PERF-4** A local command discovered on the filesystem is invokable through the exec Binding with a positional argument list, and refused on the command's own signals: unknown action, wrong arity, system-wide blast radius, or incomplete extraction.
- **FR-PERF-5** An LLM endpoint is a performer of the generate Kind, discovered on the local network and never pinned in configuration.
- **FR-PERF-6** A generate performer is reached through a pluggable client behaviour, and the OpenAI-compatible client is the shipped default.

### Introspection

- **FR-INTRO-1** Every Ad in Discovery is reachable from a rules runtime under a name derived from its coordinate, with actions as verbs and arguments as key-value pairs.
- **FR-INTRO-2** Every rules-runtime call goes through the Dispatcher under the Policy the attachment was started with, and the Kind is chosen side-effect-free first: query, compute, generate, then action.
- **FR-INTRO-3** A tool invoked from a rule runs in its own process under a deadline, and any failure returns to the rule as an error without harming the dispatcher.
- **FR-INTRO-4** Any tool name can be asked to describe itself and answers with a look (declared intent), a recon (kinds and constraints), and choices (verbs and argument form).
- **FR-INTRO-5** Describe answers truthfully when Discovery is unavailable, saying no tool is advertising under that name.
- **FR-INTRO-6** The attachment lists every verb a rule could call, with coordinate, Kinds, idempotency, and blast radius, for a rules viewer to show beside the rule.

### Turn and codecs

- **FR-TURN-1** A Turn carries system blocks, messages with roles and typed content blocks, tool definitions, tool choice, sampling parameters, a stream flag, the requested model verbatim, and an extra map at every level for fields the canonical model has no word for.
- **FR-TURN-2** Content blocks are text, image, tool call, tool result, and reasoning; a block of unknown type outside a tool result is refused with an error naming it.
- **FR-TURN-3** A Codec decodes a vendor request into a Turn and encodes a Turn into a vendor request, and the Anthropic Messages and OpenAI Chat codecs ship.
- **FR-TURN-4** Within one protocol, extra is re-emitted so prompt caching and reasoning signatures survive; across protocols, extra is dropped and that is the only silent loss.
- **FR-TURN-5** A streaming generate yields canonical stream events (start, block start, text delta, reasoning delta, tool arguments delta, block stop, stop, error) that each Codec renders in its own wire form.
- **FR-TURN-6** Every generate, streaming or not, passes the Dispatcher under a Policy.
- **FR-TURN-7** Unknown fields are never a reason to refuse a Turn.

### Coordination

- **FR-COORD-1** A Tuple space offers full Linda semantics: write, blocking destructive take, blocking non-destructive read, and non-blocking variants of each.
- **FR-COORD-2** Patterns are tuples with wildcards, and a waiting take is satisfied before a waiting read when a matching tuple arrives.
- **FR-COORD-3** Tuple spaces are named, created and destroyed at runtime, each a supervised process.
- **FR-COORD-4** Mutations of a Tuple space emit Events; reads do not.
- **FR-COORD-5** An agent can use any Tuple space through a tool, including patterns with wildcards.

### Agents

- **FR-AGENT-1** An Agent is a supervised process holding a Policy, a Loadout, and a history, and dispatches every tool call through the Dispatcher under that Policy.
- **FR-AGENT-2** A root Agent can spawn, kill, list, and check the status of child Agents through a tool; a child cannot spawn further children.
- **FR-AGENT-3** A child spawned synchronously returns its final message as the tool result; a child spawned asynchronously writes its result to the default Tuple space and terminates.
- **FR-AGENT-4** A child's Loadout is a subset of its parent's; a Loadout is never widened by spawning (from the MRD's authority requirement: the floor and ceiling are set before role or mission).
- **FR-AGENT-5** An Agent's history is restored from the durable Event log on restart.
- **FR-AGENT-6** An Agent may be started with any generate performer and any role prompt, and many Agents run independently at once.

### Events

- **FR-EVENT-1** Every action in the substrate emits an Event with a topic, a type, a source, an id, and data onto a bus.
- **FR-EVENT-2** Every Event is appended to a durable log that survives restart and can be queried by agent, by topic, and by time.
- **FR-EVENT-3** Any process can subscribe to a topic or to every topic.
- **FR-EVENT-4** A rules runtime hears every Event as an event named after its topic, with the topic as context path, and tool arrivals and departures as events of their own.
- **FR-EVENT-5** A rule can emit an Event on any topic; the Event's source names the rule, and a runtime's own emits are not dispatched back into it.
- **FR-EVENT-6** Every Event carries a correlation id inherited by whatever it causes, and a chain longer than the hop limit is cut and logged once.

### Operational

- **FR-OPS-1** The default generate performer, model, role, and discovery shims are configurable, and the defaults point at a local private model server.
- **FR-OPS-2** Discovery shims run outside the runtime, and the runtime survives their loss and restarts them.
- **FR-OPS-3** Performers and shims are found by name through discovery, never by a pinned port or hard-coded URL.
- **FR-OPS-4** The application ships as a release and as a container image.
- **FR-OPS-5** Every supervised child restarts independently; the loss of a shim, an MCP connection, an Agent, or a Tuple space takes nothing else down.

## Non-Functional Requirements

### Performance

- **NFR-1** A Dispatcher decision (resolve, policy, kind, adapter lookup) completes without network I/O; only the invoked Binding may block.
- **NFR-2** Tuple space reads bypass process serialization; only mutations are serialized.
- **NFR-3** A streaming generate forwards each stream event as it arrives; the substrate adds no buffering beyond one event.

### Reliability

- **NFR-4** No single tool, shim, connection, or Agent failure propagates past its supervisor.
- **NFR-5** A tool called from a rule cannot stall or crash the rules dispatcher.
- **NFR-6** Event causation chains are bounded; two runtimes feeding each other stop the same way one does.

### Maintainability

- **NFR-7** Kinds and Bindings are extended as data without a runtime release.
- **NFR-8** Every module is documented, and every documented example is executable and run by the test suite.
- **NFR-9** Vendor-specific behavior is confined to Codecs and discovery shims.

### Observability

- **NFR-10** Every dispatched call and every generate is traceable from Event log to Policy decision to performer.
- **NFR-11** Rule execution is observable and replayable from the Event log.
- **NFR-12** A refused call says why: explicit deny, not allowed, fidelity too low, provenance, or no policy.

### Security

- **NFR-13** Deny by default at the Dispatcher; a missing Policy refuses everything.
- **NFR-14** Policy text and rule emits are untrusted input; a consumer acting on a topic checks the source.
- **NFR-15** The substrate opens no network listener of its own; a consumer that does starts loopback-only until TLS is designed.
- **NFR-16** Discovered local commands are refused on their own declared signals before any execution.

## Data Models

One sketch per aggregate, in the list form `comn/arch/prd.md` uses. Fields
come from the owning spec, not from the code; where the code differs, an
HTML comment under the fence records the drift for `ISSUES.md`. Project 2
turns these into YANG under `arch/data-models/`.

### Ad

Owner: FR-SUB-1. Spec: `2026-05-03-tool-discovery-design.md` §1.

```text
Ad:
  - id: string                       # uuid or content hash
  - coordinate: string               # dotted, e.g. resource.net
  - kinds: [enum query|action|stream|compute|coordinate|spawn|generate]
  - binding: {kind: enum module|process|remote|http|mcp|exec, payload: any} | null
  - operational:
      actions: map action -> {inputs: schema, outputs: schema, pre: any, post: any}
  - constraint:
      auth: any
      rate: any
      idempotency: map action -> enum idempotent|non_idempotent|unknown
      blast_radius: map action -> enum pure|local|system|external|unknown
      sequencing: any
      retry: any
  - affordance:
      declared: [{intent: string, suits: string, avoid_when: string | null}]
      learned: [any]                 # shape deferred to trained-ad spec
      open: boolean
  - fidelity: enum authoritative|trained|speculative
  - confidence: float | null
  - provenance: {source: any, produced_at: datetime, based_on: [string], signature: bytes | null}
  - lease: enum permanent | {expires_at: datetime}
  - meta: map                        # honesty signals, e.g. extraction: incomplete
```

<!-- drift: blast_radius is a per-action map (action -> scope) in the spec and in lib/tools/file.ex, but a flat {scope, ...} map in bin-watch.tcl and Adapter.Exec; ISSUES.md "Two blast_radius shapes coexist repo-wide". -->

### Policy

Owner: FR-SUB-9. Spec: `2026-05-03-tool-discovery-design.md` §6.

```text
Policy:
  - allow: [Rule]
  - deny: [Rule]
  - require_approval: [Rule]         # refused by the rules attachment at start
  - fidelity_min: enum authoritative|trained|speculative   # default trained
  - provenance: {source: [string] | any, signed: boolean} | null

Rule:
  - coordinate: string               # exact or prefix-glob; "*" is everything
  - kinds: any | [enum]
  - actions: any | [string]
```

### Turn

Owner: FR-TURN-1. Spec: `2026-10-02-private-llm-hub-design.md`, "LLMAgent.Turn".

```text
Turn:
  - model: string                    # as the client asked, verbatim
  - system: [Block]
  - messages: [Message]
  - tools: [ToolDef]
  - tool_choice: enum auto|none|required | {tool: string} | null
  - params: {max_tokens, temperature, top_p, stop}   # absent keys stay absent
  - stream: boolean
  - extra: map                       # protocol fields the model has no word for

Message:
  - role: enum user|assistant|system
  - content: [Block]
  - extra: map

Block (one of):
  - text: {text: string, extra: map}
  - image: {source: any, extra: map}
  - tool_call: {id: string, name: string, input: map, extra: map}
  - tool_result: {tool_call_id: string, content: [Block], is_error: boolean, extra: map}
  - reasoning: {text: string, extra: map}   # carries vendor signatures in extra

ToolDef:
  - name: string
  - description: string
  - input_schema: schema
  - extra: map
```

### Event

Owner: FR-EVENT-1. Spec: `2026-10-02-anemos-events-design.md`; struct from `comn`.

```text
Event:
  - id: string
  - type: string                     # e.g. tool.call, hub.request
  - topic: string                    # dotted; also the rules context path
  - source: any                      # module, {module, runtime}, or rule
  - timestamp: datetime
  - data: map                        # payload
  - schema: string | null
  - correlation_id: string | null    # inherited by whatever this Event causes
  - request_id: string | null
  - version: integer                 # 1
  - tags: [string]
```

### Tuple

Owner: FR-COORD-1. Spec: `2026-04-10-tuple-space-design.md`.

```text
Tuple:
  - space: string                    # named space; "default" exists at start
  - elements: [any]                  # ordered; identical tuples may coexist
```

### Pattern

Owner: FR-COORD-2. Spec: `2026-04-10-tuple-space-design.md`, "Pattern Matching".

```text
Pattern:
  - space: string
  - elements: [any | wildcard]       # "_" on the wire, :_ inside
  - mode: enum take|read             # destructive or not
  - blocking: boolean
```

### AgentState

Owner: FR-AGENT-1. Spec: `2026-04-11-agent-orchestration-design.md`, "Agent State Changes", read with this document's Vocabulary.

```text
AgentState:
  - name: string
  - role: string                     # role prompt key
  - policy: Policy
  - loadout: [string]                # coordinates this agent may dispatch to
  - performer: string                # coordinate of the generate performer
  - history: [Message]
  - parent: string | null            # spawning agent; null for root
```

<!-- drift: lib/LLMAgent.ex state holds allowed_tools (atom list | :all) and api_host/model/llm_client pinned per agent, not a Policy and a discovered generate performer; FR-AGENT-1, FR-PERF-5. -->

### Call

Owner: FR-SUB-8. Spec: `2026-05-03-tool-discovery-design.md` §4.3.

```text
Call:
  - coordinate: string               # what the caller asked for
  - action: string
  - kind: enum                       # the Kind the caller wants
  - args: map
  - policy: Policy                   # the caller's; absent means refused
  - caller: any                      # agent name, rule, or hub route
  - ad: Ad | null                    # resolved by the Dispatcher
  - outcome: enum ok|refused|failed | null
  - refusal: enum explicit_deny|not_allowed|fidelity_too_low|provenance|no_policy | null
```

### ToolCall

Owner: FR-AGENT-1. Spec: `2026-10-02-private-llm-hub-design.md` (tool_call and tool_result blocks); `2026-04-11-agent-orchestration-design.md`.

```text
ToolCall:
  - id: string                       # the performer's call id
  - name: string                     # tool name as the performer said it
  - input: map
  - result: [Block] | null
  - is_error: boolean
```

### StreamEvent

Owner: FR-TURN-5. Spec: `2026-10-02-private-llm-hub-design.md`, "Canonical stream events".

```text
StreamEvent (one of):
  - start: {model: string, input_usage: map | null}
  - block_start: {index: integer, type: enum, id: string | null, name: string | null}
  - text_delta: {index: integer, text: string}
  - reasoning_delta: {index: integer, text: string}
  - tool_args_delta: {index: integer, json: string}
  - block_stop: {index: integer}
  - stop: {reason: enum end_turn|tool_use|max_tokens|stop_sequence, usage: map}
  - error: {reason: any}
```

## Action Models

One sketch per flow in `cpn-spec 1.0` form, as `ex_cpn` parses it. Places
are typed against the Data Models above as `llmagent:<Aggregate>`. Guards,
initial markings, and priorities are omitted; project 2 adds them under
`arch/action-models/`.

### dispatch-under-policy

Spec: `2026-05-03-tool-discovery-design.md` §4.3. FR-SUB-8, FR-SUB-9, FR-SUB-10.

```tcl
cpn-spec 1.0

yang import llmagent

place call-requested      -type llmagent:Call
place ad-resolved         -type llmagent:Call
place policy-passed       -type llmagent:Call
place kind-checked        -type llmagent:Call
place adapter-found       -type llmagent:Call
place call-refused        -type llmagent:Call
place call-done           -type llmagent:Call
place telemetry-emitted   -type llmagent:Event

transition resolve {
  in    {call-requested req}
  out   {ad-resolved $req}
  label "Coordinate becomes the best Ad under the caller's fidelity floor"
}

transition refuse-no-policy {
  in    {call-requested req}
  out   {call-refused $req}
  label "No Policy on the call: refuse everything"
}

transition trust-check {
  in    {ad-resolved req}
  out   {policy-passed $req}
  label "No deny matches and an allow matches; fidelity and provenance hold"
}

transition refuse-by-policy {
  in    {ad-resolved req}
  out   {call-refused $req} {telemetry-emitted {}}
  label "Explicit deny, not allowed, fidelity too low, or provenance; recorded"
}

transition kind-check {
  in    {policy-passed req}
  out   {kind-checked $req}
  label "Requested Kind is in the Ad's kinds"
}

transition adapter-lookup {
  in    {kind-checked req}
  out   {adapter-found $req}
  label "Binding kind resolves to an adapter"
}

transition invoke-and-emit {
  in    {adapter-found req}
  out   {call-done $req} {telemetry-emitted {}}
  label "Adapter callback runs; telemetry Event carries provenance and fidelity"
}
```

### hub-generate-turn

Spec: `2026-10-02-private-llm-hub-design.md`, "Data flow". FR-TURN-3, FR-TURN-5, FR-TURN-6.

```tcl
cpn-spec 1.0

yang import llmagent

place wire-request        -type llmagent:Turn
place turn-decoded        -type llmagent:Turn
place performer-chosen    -type llmagent:Ad
place turn-routed         -type llmagent:Turn
place turn-dispatched     -type llmagent:Turn
place stream-event        -type llmagent:StreamEvent
place wire-response       -type llmagent:StreamEvent
place request-refused     -type llmagent:Event

transition decode {
  in    {wire-request req}
  out   {turn-decoded $req}
  label "Client Codec decodes the vendor request into a Turn; unknown fields go to extra"
}

transition refuse-unknown-block {
  in    {wire-request req}
  out   {request-refused {}}
  label "A block of unknown type or a vendor server-side tool: 400 naming it"
}

transition route {
  in    {turn-decoded turn}
  out   {performer-chosen {}} {turn-routed $turn}
  label "Hub picks a generate performer Ad for the requested model"
}

transition dispatch-generate {
  in    {performer-chosen ad} {turn-routed turn}
  out   {turn-dispatched $turn}
  label "Dispatcher.generate under the hub's Policy against the chosen Ad"
}

transition stream {
  in    {turn-dispatched turn}
  out   {stream-event {}}
  label "Performer Codec yields canonical stream events"
}

transition encode {
  in    {stream-event ev}
  out   {wire-response $ev}
  label "Client Codec renders each event in its own wire form; extra re-emitted within a protocol"
}
```

### tool-discovery-and-registration

Spec: `2026-05-03-tool-discovery-design.md` §5; `2026-05-07-mdns-llm-discovery.md`. FR-SUB-4, FR-SUB-5, FR-PERF-5.

```tcl
cpn-spec 1.0

yang import llmagent

place shim-line           -type llmagent:Ad
place ad-decoded          -type llmagent:Ad
place ad-announced        -type llmagent:Ad
place ad-validated        -type llmagent:Ad
place ad-registered       -type llmagent:Ad
place ad-expired          -type llmagent:Ad
place subscriber-told     -type llmagent:Event

transition decode-wire {
  in    {shim-line line}
  out   {ad-decoded $line}
  label "Port adapter decodes one wire line into an Ad, keeping meta"
}

transition announce {
  in    {ad-decoded ad}
  out   {ad-announced $ad}
  label "Untrusted party writes the Ad to the Tuple space"
}

transition register-direct {
  in    {ad-decoded ad}
  out   {ad-validated $ad}
  label "Trusted caller registers directly"
}

transition validate-announced {
  in    {ad-announced ad}
  out   {ad-validated $ad}
  label "Announcement path validates and produces an identical Ad with an expiring lease"
}

transition store {
  in    {ad-validated ad}
  out   {ad-registered $ad} {subscriber-told {}}
  label "Discovery stores the Ad; subscribers hear added or updated"
}

transition renew {
  in    {ad-registered ad}
  out   {ad-validated $ad}
  label "Re-assertion renews the lease; no separate heartbeat"
}

transition evict {
  in    {ad-registered ad}
  out   {ad-expired $ad} {subscriber-told {}}
  label "Lease passes; subscribers hear removed"
}
```

### agent-orchestration-loop

Spec: `2026-04-11-agent-orchestration-design.md`. FR-AGENT-1 through FR-AGENT-5.

```tcl
cpn-spec 1.0

yang import llmagent

place prompt-received     -type llmagent:AgentState
place agent-live          -type llmagent:AgentState
place turn-built          -type llmagent:Turn
place reply-received      -type llmagent:Turn
place tool-call-wanted    -type llmagent:ToolCall
place tool-result         -type llmagent:ToolCall
place child-requested     -type llmagent:AgentState
place child-result        -type llmagent:Tuple
place history-appended    -type llmagent:AgentState
place conversation-done   -type llmagent:AgentState

transition build-turn {
  in    {prompt-received st}
  out   {turn-built {}} {agent-live $st}
  label "History plus prompt plus Loadout become a Turn"
}

transition generate {
  in    {turn-built turn}
  out   {reply-received $turn}
  label "Dispatcher.generate against the agent's performer under its Policy"
}

transition want-tool {
  in    {reply-received turn}
  out   {tool-call-wanted {}}
  label "Reply contains a tool call"
}

transition dispatch-tool {
  in    {tool-call-wanted call}
  out   {tool-result $call}
  label "Dispatcher under the agent's Policy; refused calls are results too"
}

transition spawn-child {
  in    {tool-call-wanted call}
  out   {child-requested {}} {tool-result $call}
  label "Root agent spawns a child with a narrower Loadout; a child may not"
}

transition child-finishes {
  in    {child-requested st}
  out   {child-result {}}
  label "Async child writes {agent_result, name, result} to the default space and stops"
}

transition append-history {
  in    {tool-result call} {agent-live st}
  out   {history-appended $st}
  label "Result and Event appended; durable log written"
}

transition continue {
  in    {history-appended st}
  out   {turn-built {}} {agent-live $st}
  label "Another generate with the result in history"
}

transition finish {
  in    {reply-received turn} {agent-live st}
  out   {conversation-done $st}
  label "Reply has no tool call; final message returned"
}
```

### tuple-space-handoff

Spec: `2026-04-10-tuple-space-design.md`; `2026-04-11-agent-orchestration-design.md`, "Communication Patterns". FR-COORD-1, FR-COORD-2, FR-COORD-4.

```tcl
cpn-spec 1.0

yang import llmagent

place producer-ready      -type llmagent:Tuple
place tuple-written       -type llmagent:Tuple
place take-waiting        -type llmagent:Pattern
place read-waiting        -type llmagent:Pattern
place taken               -type llmagent:Tuple
place read                -type llmagent:Tuple
place mutation-event      -type llmagent:Event

transition write {
  in    {producer-ready t}
  out   {tuple-written $t} {mutation-event {}}
  label "out: tuple stored; mutation emits an Event"
}

transition satisfy-take {
  in    {tuple-written t} {take-waiting p}
  out   {taken $t} {mutation-event {}}
  label "A waiting take wins over a waiting read; tuple removed"
}

transition satisfy-read {
  in    {tuple-written t} {read-waiting p}
  out   {read $t} {tuple-written $t}
  label "Non-destructive read; tuple stays; no Event"
}
```

## Acceptance Criteria

One criterion per requirement, in the Vocabulary, each a Given/when/then
that project 2 turns into a Gherkin scenario under `arch/features/`.

### Tool substrate criteria

- [ ] **FR-SUB-1** Given a native tool, when its Ad is read, then it carries a coordinate, kinds, a binding, and operational, constraint, and affordance layers.
- [ ] **FR-SUB-2** Given three Ads under resource.net.* and a query for resource.net.*, when Discovery is asked, then all three are returned ranked and none is merged or silently chosen.
- [ ] **FR-SUB-3** Given an authoritative Ad and a trained Ad for one coordinate, when Discovery ranks them, then the authoritative Ad is first.
- [ ] **FR-SUB-4** Given one Ad registered directly and the same Ad announced through the Tuple space, when both are stored, then they differ only in lease.
- [ ] **FR-SUB-5** Given a subscriber on resource.*, when an Ad for resource.net is added and then removed, then the subscriber hears added and removed, and hears nothing after it exits.
- [ ] **FR-SUB-6** Given a new Kind registered as data, when an Ad declares it, then the Ad is callable without a runtime release.
- [ ] **FR-SUB-7** Given a new Binding adapter registered as data, when an Ad uses that binding, then the Dispatcher reaches it.
- [ ] **FR-SUB-8** Given a permitted call, when the Dispatcher runs, then resolve, trust check, kind check, adapter lookup, invoke, and telemetry happen in that order and an Event records the call.
- [ ] **FR-SUB-9** Given a Policy that allows resource.* and denies resource.net, when a call to resource.net is dispatched, then it is refused as an explicit deny.
- [ ] **FR-SUB-10** Given a call with no Policy, when it is dispatched, then it is refused.
- [ ] **FR-SUB-11** Given an Ad whose action declares an external blast radius and no Policy that allows it, when the call is dispatched, then it is refused by the Policy and the blast radius is reported, not decided on.
- [ ] **FR-SUB-12** Given a shim line whose meta says extraction is incomplete, when it is decoded, then the resulting Ad still says extraction is incomplete.

### Performers criteria

- [ ] **FR-PERF-1** Given a module that publishes an Ad declaring query, when it is registered, then the query callbacks are what the Dispatcher calls.
- [ ] **FR-PERF-2** Given an MCP tool and a native tool, when each is dispatched, then both pass the Dispatcher, return the same result shape, and emit the same Events.
- [ ] **FR-PERF-3** Given a connected MCP server, when the connection drops, then its Ads leave Discovery.
- [ ] **FR-PERF-4** Given a discovered command with arity two, when it is called with three arguments, then the exec adapter refuses before executing anything.
- [ ] **FR-PERF-5** Given a llama.cpp server advertising on the LAN, when the mDNS shim sees it, then a generate Ad appears in Discovery without any configuration edit.
- [ ] **FR-PERF-6** Given a client behaviour other than the default, when an Agent is started with it, then generates go through that client.

### Introspection criteria

- [ ] **FR-INTRO-1** Given an Ad at resource.net with action ping, when a rule names RESOURCE_NET ping with a host, then the ping action is dispatched with that argument.
- [ ] **FR-INTRO-2** Given a tool declaring query and action, when a rule calls it, then the query Kind is tried first and action only if query yields.
- [ ] **FR-INTRO-3** Given a tool that sleeps past the deadline, when a rule calls it, then the rule receives an error and the dispatcher keeps running.
- [ ] **FR-INTRO-4** Given a tool name, when describe is called, then the answer has a look, a recon, and choices.
- [ ] **FR-INTRO-5** Given Discovery stopped, when describe is called, then the look says no tool is advertising under that name.
- [ ] **FR-INTRO-6** Given an attachment with two Ads, when its verbs are listed, then each verb shows coordinate, kinds, idempotency, and blast radius.

### Turn and codecs criteria

- [ ] **FR-TURN-1** Given an Anthropic request with unknown top-level fields, when it is decoded, then those fields are in the Turn's extra and nothing else is lost.
- [ ] **FR-TURN-2** Given a request with a content block of unknown type in a user message, when it is decoded, then the response is an error naming the block type.
- [ ] **FR-TURN-3** Given a Turn, when it is encoded for OpenAI Chat and decoded again, then the messages, tools, and parameters round-trip.
- [ ] **FR-TURN-4** Given an Anthropic client and an Anthropic performer, when a Turn with cache control passes, then cache control arrives at the performer; and given an OpenAI performer instead, then it is dropped.
- [ ] **FR-TURN-5** Given a streaming generate, when the performer sends tokens, then the client receives start, text deltas, block stop, and stop in its own wire form.
- [ ] **FR-TURN-6** Given a hub whose Policy denies compute.llm.chat, when a generate is requested, then it is refused and no performer is contacted.
- [ ] **FR-TURN-7** Given a request with a field no Codec knows, when it is decoded, then it is not refused.

### Coordination criteria

- [ ] **FR-COORD-1** Given an empty space, when a tuple is written and then taken, then the take returns it and the space is empty again.
- [ ] **FR-COORD-2** Given one waiting take and one waiting read on the same pattern, when a matching tuple is written, then the take is satisfied first.
- [ ] **FR-COORD-3** Given a named space is created and destroyed, when spaces are listed, then it appears and then does not.
- [ ] **FR-COORD-4** Given a subscriber on tuple space Events, when a tuple is written and then read, then one Event arrives for the write and none for the read.
- [ ] **FR-COORD-5** Given an Agent, when it writes a tuple through the tool as an array, then another Agent can take it with a pattern array containing a wildcard.

### Agents criteria

- [ ] **FR-AGENT-1** Given an Agent with a Policy that denies resource.proc, when its performer requests a resource.proc call, then the Dispatcher refuses it and the refusal is in the Agent's history.
- [ ] **FR-AGENT-2** Given a child Agent, when it tries to spawn, then it is refused as a child.
- [ ] **FR-AGENT-3** Given a root Agent spawning asynchronously, when the child finishes, then its result is a tuple in the default space and the child is gone.
- [ ] **FR-AGENT-4** Given a parent whose Loadout lacks resource.net, when it spawns a child asking for resource.net, then the child's Loadout still lacks it.
- [ ] **FR-AGENT-5** Given an Agent with three messages of history, when it is killed and restarted under the same name, then its history has three messages.
- [ ] **FR-AGENT-6** Given two Agents started with different performers, when each is prompted, then each uses its own performer and neither sees the other's history.

### Events criteria

- [ ] **FR-EVENT-1** Given any dispatched call, when it completes, then an Event with topic, type, source, id, and data is on the bus.
- [ ] **FR-EVENT-2** Given Events emitted before a restart, when the durable log is queried after, then they are returned by agent and by time.
- [ ] **FR-EVENT-3** Given a subscriber on every topic, when any Event is emitted, then the subscriber receives it.
- [ ] **FR-EVENT-4** Given a rule in context tool.inotify waiting on TOOL_INOTIFY_EVENT, when inotify emits, then the rule fires with the topic as its context path.
- [ ] **FR-EVENT-5** Given a rule that emits on system.config.network, when it fires, then the Event's source names the rule and the same runtime does not fire on it.
- [ ] **FR-EVENT-6** Given two runtimes whose rules emit to each other, when one fires, then the chain stops at the hop limit and the log says so once.

### Operational criteria

- [ ] **FR-OPS-1** Given no configuration, when the application starts, then the default performer is a local private model server.
- [ ] **FR-OPS-2** Given a running shim, when its process is killed, then the runtime stays up and the shim is restarted.
- [ ] **FR-OPS-3** Given a generate performer on the network, when an Agent needs one, then it is found through Discovery and not from a fixed address.
- [ ] **FR-OPS-4** Given the release build, when it runs in its container image, then the application starts.
- [ ] **FR-OPS-5** Given a crashed MCP connection, when it restarts, then no Agent, Tuple space, or shim restarted with it.

## Open Questions

1. **The agent loop's shape.** The brainstorming essay of 2026-05-19
   (`arch/2026-05-19-orchestration-and-the-role-of-llms.md`) argues that the
   prompt-to-LLM-to-dispatch loop the Agents subsystem describes is the
   inverted framing: orchestration should schedule tasks to performers and
   the LLM should be one of them. This document keeps the orchestration frame
   as Vocabulary only and writes the Agents requirements from the
   2026-04-11 spec as designed, by Ian's decision of 2026-11-26. The next
   revision should decide whether Job, Plan, and Scheduler become
   requirements. One requirement waits on that decision and is recorded here
   rather than numbered: where a task is deterministic, the orchestrator
   dispatches to a tool and not to an LLM (extract "Know when not to use the
   LLM", 2026-05-19).
2. **Term collision: Policy.** In
   `docs/superpowers/specs/2026-04-11-agent-orchestration-design.md` the word
   means the allowed-tools whitelist; `2026-05-03-tool-discovery-design.md`
   generalizes it to a structured Policy. The later meaning is this
   document's.
3. **Term collision: Kind.** `docs/superpowers/specs/2026-05-07-mdns-llm-discovery.md`
   counts six canonical kinds; generate was added later and the code has
   seven. Seven is this document's.
4. **Term collision: Agent.** In
   `docs/superpowers/specs/2026-05-19-native-function-calling.md` the agent
   is the LLM choosing endpoints. That spec is superseded by the essay of the
   same date; here an agent is a supervised process and the LLM is a
   performer.
5. **Model quality at the hub.** Small local models are weak at a twenty-tool
   loadout and some have no tool-calling template. The hub cannot fix that;
   which model a host serves is the operator's choice.
6. **Slot contention.** Coding clients issue background requests in parallel
   with the main one and slots per host are finite. Routing background
   traffic to a second host mitigates it; queueing is not designed.
7. **Reasoning signatures across protocols.** Reasoning blocks in the performer's
   prior messages are dropped when a Turn crosses protocols. A performer
   that requires them may refuse, and the hub returns that refusal as it is.
8. **The legacy tool registry.** The pre-substrate registry and the
   substrate coexist. The spec said the legacy path goes when the last tool
   migrates; no date is set.
9. **Session management, cross-runtime messaging, retrieval.** Listed open
   since the gaps note of 2026-04; none has a spec.

## Release Plan

Status re-verified on 2026-11-26 by opening the named file, not copied from
`arch/Remaining gaps, roughly ordered by impact.md`, whose status column is
stale.

| Item | Source | Status | Verified against |
| --- | --- | --- | --- |
| Tool substrate: ads, kinds, bindings, policy, dispatcher, discovery | FR-SUB-1 to FR-SUB-12 | Done, drift open (ISSUES.md: blast_radius; MCP on legacy registry) | `lib/llmagent/tool/dispatcher.ex` |
| Tuple space | FR-COORD-1 to FR-COORD-5 | Done | `lib/llmagent/tuple_space/space.ex` |
| Tool access control | FR-SUB-9, FR-SUB-10 | Done | `lib/llmagent/tool/policy.ex` |
| Agent orchestration | FR-AGENT-1 to FR-AGENT-6 | Done, drift open (ISSUES.md: agents pin performer; child Loadout widening) | `lib/LLMAgent.ex` |
| MCP client | FR-PERF-2, FR-PERF-3 | Done, drift open (ISSUES.md: MCP on legacy registry) | `lib/llmagent/mcp/connection.ex` |
| Exec binding adapter | FR-PERF-4 | Done | `lib/llmagent/tool/adapter/exec.ex` |
| mDNS LLM discovery | FR-PERF-5 | Done, drift open (ISSUES.md: agents pin performer) | `lib/llmagent/discovery/port_adapter.ex` |
| Introspection verbs and describe | FR-INTRO-1 to FR-INTRO-6 | Done | `lib/llmagent/anemos.ex` |
| Events into and out of a rules runtime | FR-EVENT-4 to FR-EVENT-6 | Done | `lib/llmagent/anemos/events.ex` |
| Streaming (canonical turn, codecs, stream events) | FR-TURN-1 to FR-TURN-7 | Done | `lib/llmagent/turn.ex` |
| Extension model: substrate | FR-SUB-6, FR-SUB-7 | Done | `lib/llmagent/tool/kinds.ex` |
| Extension model: legacy registry retired | Open Question 8 | Open | `lib/tools.ex` |
| Hub sub-project 1, hub half | consumer milestone | Code merged; service not installed | agento |
| Hub sub-project 2: substrate tools as MCP to clients | consumer milestone | Not started | agento |
| Hub sub-project 3: folding, stored actions, server-run tools | consumer milestone | Not started | agento |
| Session management | Open Question 9 | Open | `docs/superpowers/specs/2026-10-02-private-llm-hub-design.md` |
| Chain/pipeline abstraction | Open Question 1 | Superseded by the orchestration frame | `docs/superpowers/specs/2026-05-19-native-function-calling.md` |
| Cross-runtime messaging (NATS) | Open Question 9 | Open | `docs/superpowers/specs/2026-10-02-anemos-events-design.md` |
| Retrieval | Open Question 9 | Open | `docs/superpowers/specs/2026-10-02-private-llm-hub-design.md` |
| DSL macros | none | Deferred | `docs/superpowers/specs/2026-05-19-native-function-calling.md` |

## Sources

The Vocabulary definitions are this document's own, approved by Ian on
2026-11-26 in
`docs/superpowers/specs/2026-11-26-retroactive-mrd-prd-design.md`. The
dialogue rule from `arch/mrd.md` applies: in the two `arch/` transcripts,
Ian's turns are the source and the model's elaborations are cited as
elaboration, never as Ian's words. Full quotations are in
`docs/superpowers/plans/2026-11-26-mrd-prd-source-extract.md`.

| Claim | Source | Date | Speaker |
| --- | --- | --- | --- |
| Orchestration is scheduling tasks to performers | `arch/2026-05-19-orchestration-and-the-role-of-llms.md` | 2026-05-19 | ian |
| LLMs are the help, not the stars | `arch/2026-05-19-orchestration-and-the-role-of-llms.md` | 2026-05-19 | ian |
| The stack: job, orchestrator, plan, scheduler, task, performer | `arch/2026-05-19-orchestration-and-the-role-of-llms.md` | 2026-05-19 | model |
| Agents perform jobs under policy, within context | `arch/jobs are to tasks as policy is to rules.md` | 2026-03-21 | ian |
| Feature inventory | `arch/Remaining gaps, roughly ordered by impact.md` | 2026-04 | ian |
| Tuple space is the BEAM differentiator for coordination | `docs/superpowers/specs/2026-04-10-tuple-space-design.md` | 2026-04-10 | ian |
| Agent orchestration: composable primitives, not a monolith | `docs/superpowers/specs/2026-04-11-agent-orchestration-design.md` | 2026-04-11 | ian |
| MCP tools dispatch identically to native tools | `docs/superpowers/specs/2026-04-10-mcp-client-design.md` | 2026-04-10 | ian |
| Tool discovery is service discovery, done seriously | `docs/superpowers/specs/2026-05-03-tool-discovery-design.md` | 2026-05-03 | ian |
| LLM endpoints are discovered, not configured | `docs/superpowers/specs/2026-05-07-mdns-llm-discovery.md` | 2026-05-07 | ian |
| Native function calling was the inverted framing | `docs/superpowers/specs/2026-05-19-native-function-calling.md` | 2026-05-19 | ian |
| Discovered local commands must be invokable through a binding adapter | `docs/superpowers/specs/2026-08-05-exec-binding-adapter-design.md` | 2026-08-05 | ian |
| Policies act through substrate tools under the dispatcher | `docs/superpowers/specs/2026-10-02-anemos-verbs-design.md` | 2026-10-02 | ian |
| Every emit is a message; every when is a subscription | `docs/superpowers/specs/2026-10-02-anemos-events-design.md` | 2026-10-02 | ian |
| The hub: one always-on service, every turn under a Policy | `docs/superpowers/specs/2026-10-02-private-llm-hub-design.md` | 2026-10-02 | ian |
| Known drift already recorded | `ISSUES.md` | 2026-08-04 | ian |
| Skeleton and tone | `~/github/comn/arch/prd.md` | 2026 | ian |
