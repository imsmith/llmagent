# llmagent Market Requirements Document

**Date:** 2026-11-26 · **Status:** Retroactive. Written from Ian's recorded
positions in the vault and the repo's design record; see Sources.
Companion: `arch/prd.md`.

Claims end with a bracketed reference `[Claim, date]` that matches a row in
Sources. Rows marked `ian` are Ian's words. Rows marked `model` are a model's
elaboration that Ian did not reject, and are never cited as requirements.

## Product Concept

llmagent is the runtime half of a personal software factory. The factory
converts intent into running systems: a design studio captures intent and gives it structure, a simulation lab proves it,
an immutable intermediate representation freezes it, and generators emit
code, configuration, schema, and documentation from that representation
[Departments: design studio, simulation lab, IR, generation, packaging,
  2026-01-02]. llmagent is the part that schedules and supervises the
performers that do the factory's work. LLMs are among those performers. They
are not the factory, and they are not in charge of it.

The factory's raw material is intent in machine-readable forms: YANG for data
models, coloured Petri nets for action models, Gherkin for acceptance tests,
edn where others use JSON [Formats: edn, YANG, coloured Petri nets,
  2026-06-29]. Specifications are produced first, code is generated to them,
and tools are materialized into the framework from them [The pipeline:
specify, generate, materialize into the framework, 2026-06-29]. The
specifications are themselves factory artifacts, produced independently of
the framework rather than as a stage inside it [Specs are factory artifacts,
independent of the agent framework, 2026-06-29]. Those artifacts serve two
roles at once: the blueprints for the build, and the governance and
instructions for the critic that judges the build [Design artifacts are the
blueprints and the critic's instructions, 2026-06-16].

The factory is time-efficient first and dollar-efficient second, by using
lagging technology wherever it serves [Time-efficient first, dollar-efficient
via lagging technology, 2026-01-02].

## Market Problem

Two problems, both of the industry's own making.

**The harnesses are not inspectable.** The agent frameworks on offer are a
mass of Python thrown at the wall, now being monetized [Existing harnesses
are a mass of Python being monetized, 2026-06-29]. Their ease of use is a
shell script piped from the network. Their tool-calling protocols are remote
method invocation dressed up not to look like it, and there is no reason to
be beholden to them when a better way exists [Vendor tool-calling APIs are
RMI in disguise, 2026-05-19]. The underlying problem is not hard: it is a
loop with things that listen to it and write to it, which this field has
built for decades [It is just a loop with listeners; we have done this for
decades, 2026-06-29]. Even the authority problem, who may do what on whose
behalf, has centuries of worked doctrine behind it that the vendors are
re-inventing under shareholder constraints [Vendors chose bad software; the
authority problem was already solved, 2026-01-02].

**Engineering has moved into markdown.** Prompt, context, harness, and agent
engineering have replaced whiteboards, programming languages, and test
suites with hand-written instructions and brittle behavioral contracts
[Engineering has moved into markdown and lost its good parts, 2026-06-16].
No tool treats data models, action models, diagrams as code, and acceptance
tests as the artifacts of design and the inputs to the build, so every
release forces a re-calibration [Every tool release forces a re-calibration,
  2026-06-16]. Hosted frameworks do not follow a specification as well, or as
intuitively, as the work requires [Hosted frameworks do not follow
specifications, 2026-06-29]. After two years of working every piece of this
problem in conversation, no tool exists to build it without first building a
factory from scratch [No tools exist to build this without a factory from
scratch, 2026-01-02].

llmagent is that factory's runtime, built because nothing else would be.

## Target Market

One person. Occasionally 100 people. Rarely 10000 people. Never more. Past
that, distribute and federate, because interoperability is infrastructural
[A personal factory that converts ideas to reality, 2026-01-02]. Scale is an
anti-pattern; self-similarity is the only way to grow, and it costs control
at a rate inverse to growth [Scale is an anti-pattern; self-similarity is
how you grow, 2026-01-02].

The primary user wants an e-butler: an hour of conversation, then dispatch
the factory to build the idea as personal, production software safe enough to
live on the internet [The want: an e-butler that dispatches the factory,
  2026-01-02]. The archetype is the Victorian gentleman who sends his man
around to settle the accounts [Archetype: send my man around to settle the
accounts, 2026-01-02]. The near motive is independence: foundations for
local LLMs that keep working when the vendors turn on their customers
[Foundations for local LLMs before the vendors enshittify, 2026-06-29].

Secondary consumers are the sibling projects that ride on llmagent: `agento`
(the hub and its user interface), `anemos` (rules and policy), `cliff`, and
`comn` (the infrastructure substrate beneath all of them).

## Product Requirements

Market needs of the factory's runtime, stated as needs, not features. The
PRD turns each into numbered requirements.

- **Tools describe themselves.** A tool registers what it is and what it can
  do: a data model for the former, an action model for the latter, the way
  MCP servers already advertise [Tools register their abilities: a data model
  and an action model, 2026-06-29]. The runtime takes an advertisement at
  face value: liberal in what it accepts, conservative in what it sends
  [Take advertisements at face value; Postel at the edge, 2026-05-19].
- **Authority is explicit and bounded.** Before role or mission, something
  sets the floor and ceiling of what an actor may do at all [Authority has a
  floor and a ceiling before rank or role, 2026-01-02]. That is a policy,
  enforced by the runtime, not a prompt [Guardrails, not prompts,
  2026-01-02]. Agents perform jobs constrained by policy within context, so
  they must be able to perform tasks, follow rules, and use affordances
  [Agents perform jobs under policy, within context, 2026-03-21].
- **Everything is a procedure.** Doctrine is the baseline that makes
  improvisation possible, not a ceiling on it [Doctrine as the baseline, not
  the ceiling, 2026-01-02]. Reliable systems are how humans become reliable,
  not the reverse [Reliable systems make better humans, not the reverse,
  2026-01-02].
- **Known patterns, not novelty.** The pieces are a capability kernel, let
  it crash, authority bound to identity and time, supervisor and actor,
  legible boring failures, and tests over principles. None of it is new
  [Known patterns: capability kernel, let it crash, zero trust, BDD,
  2026-01-02].
- **Inspectable.** Failures are legible and boring, which is observable
  systems 101 [Legible, boring failures are observable systems 101,
  2026-01-02]; every action is a recorded fact an auditor can read back
  [Known patterns: capability kernel, let it crash, zero trust, BDD,
  2026-01-02].
- **Supervised.** Failure is isolated and restarted, not reasoned about: let
  it crash, supervisor and actor [Known patterns: capability kernel, let it
  crash, zero trust, BDD, 2026-01-02].
- **Local and private.** The runtime calls local, private, paid-for model
  servers, and work is prompted with tests so that it runs until the tests
  pass [Local, private, paid-for model servers; prompted with tests,
  2026-01-12].
- **The runtime bootstraps itself.** Once functional, the framework chews on
  problems without its author as the bottleneck [The bootstrap: let the
  framework chew on problems without me, 2026-06-29].

## Differentiation

### What makes llmagent different

**Orchestration is the discipline.** Orchestration is scheduling tasks to
task performers: disaggregating flows into task-sized things and
distributing them for scheduling. An LLM can be the orchestrator but need
not be, and the orchestrator orchestrates LLMs like any other tool or
resource [Orchestration is scheduling tasks to performers, 2026-05-19].

**LLMs are the help.** The orchestration framework already does the
load-bearing work. The job is to make it suitable for LLMs to ride along with
the tools it orchestrates, and to stop making them the stars of the show
[LLMs are the help, not the stars, 2026-05-19]. A tool is a definite actor
with determinate results, better than the LLM at what it does; the LLM rides
along and gets value from it [A tool is a definite actor; the LLM rides
along, 2026-05-19]. Because LLMs are non-deterministic by construction, the
runtime must know when not to use one [Know when not to use the LLM,
  2026-05-19].

**Swarms, not super-agents.** An agent supervises sub-agents and holds one
tool at a time [Swarms of one-tool agents, not super-agents, 2026-05-19].

**A stateful simulation, not a chat loop.** A dark factory is more like a
game than not: actors, resources, rules, loops, schedulers, telemetry,
replay [A dark factory is a stateful simulation, ECS-shaped, 2026-06-16].

**Deny by default, as data.** Authority is a Policy the runtime enforces
before any call: deny rules win, nothing unlisted is allowed, and the Policy
is inspectable data rather than prose in a prompt [Guardrails, not prompts,
2026-01-02].

**Discovery over configuration.** Tools and model endpoints announce
themselves and are found; nothing is pinned by hand [Tools register their
abilities: a data model and an action model, 2026-06-29].

**Events as the record.** Every action is an Event on a bus and in a durable
log; the log, not a transcript, is what happened, and a rule can react to any
of it or replay it [Every action is both a trigger and a target, 2026-07-15]
[Rule and policy execution must be observable and replayable, 2026-07-15].
Both are the model's elaboration of the dark-factory frame [A dark factory is
a stateful simulation, ECS-shaped, 2026-06-16].

**BEAM.** The languages that permanently solve problems are LISP, C, Erlang
and Elixir, and Tcl [Why BEAM: the languages that permanently solve problems,
  2026-01-12]. Supervision, let-it-crash, and message passing are the runtime
model, not a library bolted onto one.

### What llmagent is not

- Not a chat framework. The conversation is a client's concern.
- Not a prompt library. Turn construction is a performer's input, not the
  product.
- Not a vendor SDK wrapper. Vendor wire formats are codecs at the edge.
- Not an LLM-with-tools. The LLM is one performer among many, and the only
  thing that separates an agent from a daemon [Agent versus daemon: the LLM
  is the only difference, 2026-01-02].

## Success Metrics

- **Daily use.** Claude Code, pi, OpenCode, and T3 Code work against the hub
  with no per-session setup, every working day.
- **One choke point.** Every tool call and every generate is traceable
  through one dispatcher and one event log, under a named policy.
- **Ads, not edits.** A new tool is added by publishing an advertisement,
  never by editing the runtime.
- **Boring.** The runtime draws no attention to itself [Success is boring,
  2026-01-12]. The tedium is out of the foreground [Take the tedium out of
  the foreground, 2026-06-16].
- **Nothing un-modeled.** Over time, nothing asked of the factory lacks a
  data model and an action model [Nothing asked for should be un-modeled,
  2026-06-16].

## Release Plan

In order. Status as of 2026-11-26, re-verified against the tree, not
copied from `arch/Remaining gaps, roughly ordered by impact.md`.

| Item | Owner | Status |
| --- | --- | --- |
| Tool substrate: ads, kinds, bindings, policy, dispatcher, discovery | llmagent | Done, drift open (ISSUES.md) |
| Coordination: tuple space | llmagent | Done |
| Agents: supervised loops, loadouts, history | llmagent | Done, drift open (ISSUES.md) |
| External performers: MCP client, exec binding adapter | llmagent | Done, drift open (ISSUES.md) |
| Discovery shims: mDNS LLM endpoints, local commands | llmagent | Done, drift open (ISSUES.md) |
| Introspection verbs: look, recon, choices, describe | llmagent | Done |
| Hub sub-project 1, substrate half: turn, codecs, streaming generate | llmagent | Done |
| Hub sub-project 1, hub half: routes, router, turn log, service | agento | Code merged; service not installed |
| Hub sub-project 2: substrate tools exposed to clients as MCP | agento | Not started |
| Hub sub-project 3: server-side folding, stored actions, server-run tools | agento | Not started |
| Legacy tool registry retired in favour of the substrate | llmagent | Open |
| Session management: named sessions beyond history | llmagent | Open |
| Cross-runtime messaging (NATS via Comn.Events) | llmagent | Open |
| Retrieval | llmagent | Open |

## Sources

Vault paths are relative to `~/Documents/remote.vault.001/src/`. `GHOST/`
abbreviates `003 Technology/90-99/99 conversations with the ghost/`. Full
quotations are in
`docs/superpowers/plans/2026-11-26-mrd-prd-source-extract.md`.

| Claim | Source | Date | Speaker |
| --- | --- | --- | --- |
| A personal factory that converts ideas to reality | `202 Personal Information Architecture/software factory.md` | 2026-01-02 | ian |
| Departments: design studio, simulation lab, IR, generation, packaging | `202 Personal Information Architecture/software factory.md` | 2026-01-02 | ian |
| Time-efficient first, dollar-efficient via lagging technology | `099 Katachora/90-99/99 Conversations with LLMs/Automated Software Factory.md` | 2026-01-02 | ian |
| Intent is the raw material, in machine-readable forms | `000 Zettelkasten/20260715235136 Intent-first factory design.md` | 2026-07-15 | model |
| The pipeline: specify, generate, materialize into the framework | `GHOST/Why open source hasn't solved agent framework problems.md` | 2026-06-29 | ian |
| Specs are factory artifacts, independent of the agent framework | `GHOST/Why open source hasn't solved agent framework problems.md` | 2026-06-29 | ian |
| Design artifacts are the blueprints and the critic's instructions | `GHOST/Agentic Engineering Frustrations.md` | 2026-06-16 | ian |
| Existing harnesses are a mass of Python being monetized | `GHOST/Why open source hasn't solved agent framework problems.md` | 2026-06-29 | ian |
| It is just a loop with listeners; we have done this for decades | `GHOST/Why open source hasn't solved agent framework problems.md` | 2026-06-29 | ian |
| Engineering has moved into markdown and lost its good parts | `GHOST/Agentic Engineering Frustrations.md` | 2026-06-16 | ian |
| Every tool release forces a re-calibration | `GHOST/Agentic Engineering Frustrations.md` | 2026-06-16 | ian |
| No tools exist to build this without a factory from scratch | `GHOST/Daemon vs Agent.md` | 2026-01-02 | ian |
| Vendors chose bad software; the authority problem was already solved | `GHOST/Daemon vs Agent.md` | 2026-01-02 | ian |
| Hosted frameworks do not follow specifications | `GHOST/Why open source hasn't solved agent framework problems.md` | 2026-06-29 | ian |
| Vendor tool-calling APIs are RMI in disguise | `arch/2026-05-19-orchestration-and-the-role-of-llms.md` | 2026-05-19 | ian |
| Foundations for local LLMs before the vendors enshittify | `GHOST/Why open source hasn't solved agent framework problems.md` | 2026-06-29 | ian |
| The want: an e-butler that dispatches the factory | `GHOST/Daemon vs Agent.md` | 2026-01-02 | ian |
| Archetype: send my man around to settle the accounts | `GHOST/Daemon vs Agent.md` | 2026-01-02 | ian |
| Scale is an anti-pattern; self-similarity is how you grow | `GHOST/Daemon vs Agent.md` | 2026-01-02 | ian |
| Tools register their abilities: a data model and an action model | `GHOST/Why open source hasn't solved agent framework problems.md` | 2026-06-29 | ian |
| Formats: edn, YANG, coloured Petri nets | `GHOST/Why open source hasn't solved agent framework problems.md` | 2026-06-29 | ian |
| Doctrine as the baseline, not the ceiling | `GHOST/Daemon vs Agent.md` | 2026-01-02 | ian |
| Reliable systems make better humans, not the reverse | `GHOST/Daemon vs Agent.md` | 2026-01-02 | ian |
| Authority has a floor and a ceiling before rank or role | `GHOST/Daemon vs Agent.md` | 2026-01-02 | ian |
| Guardrails, not prompts | `GHOST/Daemon vs Agent.md` | 2026-01-02 | ian |
| Known patterns: capability kernel, let it crash, zero trust, BDD | `GHOST/Daemon vs Agent.md` | 2026-01-02 | ian |
| Legible, boring failures are observable systems 101 | `GHOST/Daemon vs Agent.md` | 2026-01-02 | ian |
| Agents perform jobs under policy, within context | `arch/jobs are to tasks as policy is to rules.md` | 2026-03-21 | ian |
| Local, private, paid-for model servers; prompted with tests | `GHOST/Elixir and LLMs.md` | 2026-01-12 | ian |
| The bootstrap: let the framework chew on problems without me | `GHOST/Why open source hasn't solved agent framework problems.md` | 2026-06-29 | ian |
| Orchestration is scheduling tasks to performers | `arch/2026-05-19-orchestration-and-the-role-of-llms.md` | 2026-05-19 | ian |
| LLMs are the help, not the stars | `arch/2026-05-19-orchestration-and-the-role-of-llms.md` | 2026-05-19 | ian |
| Know when not to use the LLM | `arch/2026-05-19-orchestration-and-the-role-of-llms.md` | 2026-05-19 | ian |
| A tool is a definite actor; the LLM rides along | `arch/2026-05-19-orchestration-and-the-role-of-llms.md` | 2026-05-19 | ian |
| Swarms of one-tool agents, not super-agents | `arch/2026-05-19-orchestration-and-the-role-of-llms.md` | 2026-05-19 | ian |
| Take advertisements at face value; Postel at the edge | `arch/2026-05-19-orchestration-and-the-role-of-llms.md` | 2026-05-19 | ian |
| Agent versus daemon: the LLM is the only difference | `GHOST/Daemon vs Agent.md` | 2026-01-02 | ian |
| Why BEAM: the languages that permanently solve problems | `GHOST/Elixir and LLMs.md` | 2026-01-12 | ian |
| A dark factory is a stateful simulation, ECS-shaped | `GHOST/Agentic Dark Factory ECS.md` | 2026-06-16 | ian |
| Every action is both a trigger and a target | `000 Zettelkasten/20260715151803 Event-Driven Automation for Agentic Factories.md` | 2026-07-15 | model |
| Rule and policy execution must be observable and replayable | `000 Zettelkasten/20260715151808 Explicit Systems for Rule and Policy Execution.md` | 2026-07-15 | model |
| Success is boring | `GHOST/Elixir and LLMs.md` | 2026-01-12 | ian |
| Take the tedium out of the foreground | `GHOST/Agentic Engineering Frustrations.md` | 2026-06-16 | ian |
| Nothing asked for should be un-modeled | `GHOST/Agentic Engineering Frustrations.md` | 2026-06-16 | ian |
