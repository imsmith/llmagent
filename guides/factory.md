# The factory floor

LLMAgent is the runtime half of a personal software factory. This guide walks
the floor once, from a job arriving to the Events it leaves behind, naming
each part in the vocabulary of `arch/prd.md` and the requirement it answers.
Read it after the README and before the code.

## The principle

A job is a thing to be done. An orchestrator decomposes it into a plan, a
graph of tasks, and a scheduler routes each task to a performer. A performer
is anything that can do a task: a function, an external service, a
sub-orchestrator, a human, or an LLM.

That last word is the whole point. In most agent frameworks the LLM is the
star and everything else is scaffolding around it. Here the LLM is one
performer among many. It is discovered, described, dispatched under a
Policy, observed, and replaced by a daemon wherever the task is
deterministic. The runtime's organizing discipline is orchestration, and
knowing when not to use an LLM is part of it.

Everything below follows from treating the LLM that way.

## 1. A tool describes itself

Nothing is wired in. A tool joins the system by publishing an Ad, an
`LLMAgent.ToolAd`, that says what it is and how it is reached:

- a coordinate, such as `function.crypto` or `compute.llm.chat`, which is
  its name in the namespace every query and every Policy rule speaks;
- one or more Kinds, from the seven that ship: query, action, stream,
  compute, coordinate, spawn, generate;
- a Binding: module, openai_chat or exec today, with process, remote, HTTP
  and MCP named in the design;
- an operational layer (actions, inputs, outputs), a constraint layer
  (per-action idempotency and blast radius) and an affordance layer
  (declared and learned suitability);
- a fidelity: authoritative when the author wrote it, trained when derived
  from observation, speculative when inferred, as the `~/bin` watcher's Ads
  are.

FR-SUB-1 is that list. FR-SUB-12 adds that an Ad arriving over a wire keeps
every field it carried, honesty signals included: a shim that could not
fully read a command says so, and that admission travels with the Ad.

## 2. Discovery holds what is on offer

`LLMAgent.Tools.Discovery` is the registry. Native tools register directly
at boot through `LLMAgent.Tools.Builtins`. Everything else arrives through a
shim, an external program that watches a source and writes EDN register and
expire lines on stdout. `LLMAgent.Discovery.PortAdapter` reads the lines
with `LLMAgent.Discovery.Wire` and drives the registry. Two shims ship:
`avahi-llama.tcl` watches mDNS for `_llama._tcp` and advertises every
server as a `compute.llm.chat` performer; `bin-watch.tcl` watches `~/bin`.
An MCP connection does the same for the tools behind a server.

A query is an `LLMAgent.ToolQuery`: a coordinate pattern, exact or
prefix-glob, with optional Kind and fidelity filters. The answer is ranked
candidates, by fidelity then confidence then recency, and several Ads for
one coordinate are normal (FR-SUB-2, FR-SUB-3). The registry never picks
silently and never merges. A caller can subscribe by pattern and be told
when a matching Ad comes, changes or goes (FR-SUB-5).

Shims run outside the runtime and are supervised; one that dies is
restarted and takes nothing else down (FR-OPS-2, FR-OPS-5). FR-OPS-3 asks
that performers be found by name, never by a pinned port or hard-coded URL;
the hub path does that, and the agent loop does not yet (section 6).

## 3. Every call passes the Dispatcher under a Policy

`LLMAgent.Tool.Dispatcher` is the single choke point. No tool is invoked
except through it (FR-SUB-8). A call names a coordinate or an Ad, an action,
arguments, and a Policy. The Dispatcher resolves the Ad, consults the
Policy, checks that the Ad declares the Kind, finds the Binding adapter,
invokes, and records the call.

`LLMAgent.Tool.Policy` is explicit, inspectable data: allow rules and deny
rules over coordinate patterns, a fidelity floor and a provenance filter.
Deny rules win. A call that matches no allow rule is refused. A call with
no Policy is refused (FR-SUB-9, FR-SUB-10). Policies intersect, and the
result is never looser than either input.

Blast radius is advisory. It lets a Policy rank and lets a Binding adapter
refuse on a tool's own declared signals, as `LLMAgent.Tool.Adapter.Exec`
does for a local command whose reach is system-wide. It never stands in for
a Policy (FR-SUB-11). The MRD's authority requirement is behind this: the
floor and ceiling of what a performer may do are set before its role or
mission, and a static classifier of commands is not an authorization gate.

## 4. The LLM is a performer

An LLM endpoint is a performer of the generate Kind, discovered on the
local network and never pinned in configuration (FR-PERF-5). It is reached
through the `LLMAgent.LLMClient` behaviour, with the OpenAI-compatible
client as the shipped default (FR-PERF-6).

What goes to it is a Turn, `LLMAgent.Turn`: the canonical shape of one
exchange, with system blocks, messages of typed content blocks, tool
definitions, tool choice, sampling parameters, a stream flag, the requested
model verbatim, and an `extra` map at every level for what the canonical
model has no word for (FR-TURN-1, FR-TURN-7). Vendor wire formats are
confined to Codecs at the edges. `LLMAgent.Codec.Anthropic` decodes what a
Messages client sends and encodes the reply it expects;
`LLMAgent.Codec.OpenAI` encodes what a Chat Completions performer expects
and decodes what it sends back (FR-TURN-3). Within one protocol, `extra` is
re-emitted so prompt caching and reasoning signatures survive; across
protocols it is dropped, and that is the only silent loss (FR-TURN-4).

A streaming generate yields canonical events, which `LLMAgent.Turn.Fold`
reduces to the final message, so a streamed reply and its folded form
cannot disagree (FR-TURN-5). And every generate, streaming or not, passes
the Dispatcher under a Policy (FR-TURN-6). The LLM gets no private door.

The Hub is the first consumer of all this: one always-on local service that
coding clients point at instead of a vendor. Its HTTP front is in agento;
the Turn, the Codecs and the dispatch are here, and `scripts/hub_probe.exs`
runs them end to end.

## 5. Performers coordinate through a Tuple space

`LLMAgent.TupleSpace` offers Linda semantics: write, blocking destructive
take, blocking non-destructive read, and the non-blocking variants
(FR-COORD-1). Patterns are tuples with wildcards; a waiting take is served
before a waiting read (FR-COORD-2). Spaces are named, created and destroyed
at runtime, each a supervised process (FR-COORD-3). Mutations are Events,
reads are not (FR-COORD-4).

The space is also how Ads are announced by anything that is not a trusted
direct caller (FR-SUB-4), and how an asynchronous child agent hands its
result back (FR-AGENT-3). It is the coordination medium, not a message
queue with another name.

## 6. An Agent is a loop, not a synonym for LLM

`LLMAgent` is an Agent: a supervised process holding a Policy, a Loadout
and a history, dispatching every tool call through the Dispatcher under
that Policy (FR-AGENT-1). A root Agent spawns, kills, lists and checks child
Agents through a tool, and a child cannot spawn further children
(FR-AGENT-2). FR-AGENT-4 requires a child's Loadout to be a subset of its
parent's, never widened by spawning; today spawn sets the child's tools
from the spawn arguments, which ISSUES.md records. History is restored from the durable Event log on restart
(FR-AGENT-5). Many Agents run at once, each with any performer and any role
prompt (FR-AGENT-6).

A daemon is an Agent with the LLM removed: a program that works without
human supervision and does not use an LLM. The difference is one performer.

Today's agent still pins its performer by `:api_host` and `:model`,
carries a tool whitelist rather than a Policy, and does not narrow a
child's Loadout. All three are recorded in ISSUES.md as drift from
FR-AGENT-1 and FR-AGENT-4; the loop is the same.

## 7. Rules can hear everything and act through the same door

`LLMAgent.Anemos` attaches an Anemos rules runtime. Every Ad in Discovery
becomes a module named from its coordinate, its actions become verbs, and
its arguments are key-value pairs (FR-INTRO-1). A rule's call goes through
the Dispatcher under the Policy the attachment was started with, choosing
the side-effect-free Kind first (FR-INTRO-2), in a process of its own
under a deadline, so a failing tool returns an error to the rule and harms
nothing else (FR-INTRO-3).

Any name can be asked what it is. The answer is a look (declared intent), a
recon (Kinds and constraints) and choices (verbs and argument form)
(FR-INTRO-4). A name nothing advertises under gets that said plainly;
FR-INTRO-5 asks for the same answer when Discovery itself is down, and
today the describe call reads the registry's table and would raise instead
(ISSUES.md). The attachment also lists every verb a rule could
call, with coordinate, Kinds, idempotency and blast radius, for a viewer to
show beside the rule (FR-INTRO-6).

`LLMAgent.Anemos.Events` feeds the substrate's Events into the runtime as
events named after their topic, and tool arrivals and departures as events
of their own (FR-EVENT-4). A rule emits on any topic with its own name as
source, and a runtime's own emits are not fed back into it (FR-EVENT-5).

## 8. Everything is an Event

Every agent step emits an Event with a topic, a type, a source, an id and
data, through `LLMAgent.Events` onto `LLMAgent.EventBus`, into
`LLMAgent.EventLog` and into `LLMAgent.DurableLog`, which survives restart
and answers queries by agent, topic and time (FR-EVENT-1 to FR-EVENT-3).
Every Event carries a correlation id inherited by whatever it causes; a
causal chain longer than the hop limit is cut and logged once, which is how
a rule that calls a tool that emits an event the rule hears is kept from
running forever (FR-EVENT-6).

One gap is open: a call made directly through the Dispatcher is recorded as
telemetry, not as a bus Event, so the durable log is complete for agents
and not yet for the hub path or for rules. ISSUES.md has it.

## Reading on

- `arch/mrd.md`: why this exists and for whom.
- `arch/prd.md`: the vocabulary, every FR cited above, the open questions
  and the release plan.
- `arch/data-models/`, `arch/action-models/`, `arch/features/`,
  `arch/diagrams/`: the YANG, cpn-spec, Gherkin and LikeC4 behind the PRD,
  checked by `make spec`.
- `docs/TRYIT.md`: the floor, walked in iex.
- `ISSUES.md`: where the code and the PRD still disagree.
