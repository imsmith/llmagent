# llmagent Product Requirements Document

**Date:** 2026-11-26 · **Status:** Retroactive, written against the as-built
tree at `bee72b1` from the design record. Companion: `arch/mrd.md`.

## Executive Summary

_Pending._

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
- **Ad**: a tool's self-description: id, kind, actions, bindings, blast
  radius.
- **Kind**: one of the seven canonical tool categories: query, action,
  stream, compute, coordinate, spawn, generate.
- **Binding**: how a tool is reached: native, MCP, exec, HTTP, and so on.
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
- **Blast radius**: an action's declared reach if it misbehaves: none, local,
  host, network. Advisory metadata on an Ad, ranked by Policy, never an
  authorization gate by itself. (Needed by the exec binding spec; see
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

_Pending._

## Functional Requirements

_Pending._

## Non-Functional Requirements

_Pending._

## Data Models

_Pending._

## Action Models

_Pending._

## Acceptance Criteria

_Pending._

## Open Questions

- Term collision: *Policy* in `docs/superpowers/specs/2026-04-11-agent-orchestration-design.md`
  means the `allowed_tools` whitelist; `2026-05-03-tool-discovery-design.md`
  generalizes it to a structured Policy. The later meaning is this
  document's.
- Term collision: *Kind* in `docs/superpowers/specs/2026-05-07-mdns-llm-discovery.md`
  counts six canonical kinds; `generate` was added later and the code has
  seven. Seven is this document's.
- Term collision: *Agent* in `docs/superpowers/specs/2026-05-19-native-function-calling.md`
  is the LLM choosing endpoints. That spec is superseded by the essay of the
  same date; here an agent is a supervised process and the LLM is a
  performer.

## Release Plan

_Pending._

## Sources

_Pending._
