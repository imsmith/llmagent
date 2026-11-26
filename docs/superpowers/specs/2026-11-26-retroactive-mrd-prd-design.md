# Retroactive MRD and PRD for llmagent

**Date:** 2026-11-26 · **Status:** Approved 2026-11-26 · Project 1 of 4

## Intent

llmagent skipped the front of the house pipeline. The pipeline, as practiced
in `comn`, `cliff`, and `avx-ms-sentinel`, is:

1. `arch/mrd.md` and `arch/prd.md`
2. `arch/data-models/*.yang`, pulled from the PRD
3. `arch/action-models/*.cpn.tcl`, places typed against step 2
4. `arch/features/*.feature`, Gherkin in the PRD vocabulary
5. `arch/diagrams/*.c4`, as-built
6. Code, then docs that quote the models

llmagent has step 6 (76 modules), a stale step 5 (eight C4 files from
2026-08-05, 53 commits behind), and nothing for steps 1 through 4. This
project writes step 1. Steps 2 through 4 are project 2, step 5 is project 3,
and the documentation refresh is project 4. Each gets its own design doc.

**Why the MRD and PRD come first:** the data and action models are *pulled
from* the PRD. Without it they can only be reverse-engineered from code, which
restates the implementation and cannot catch where it drifted from intent.

**Why retroactive is still worth doing:** the intent exists and is well
recorded, just not in this repo. It lives in the vault, in ten prose design
specs, and in one brainstorming essay. The job is synthesis, not invention.

## Goals

- An MRD that states why llmagent exists, for whom, and what would make it a
  failure. Sourced from the vault, cited.
- A PRD that states what llmagent is meant to be, in the ubiquitous language,
  with the data model sketches, action model sketches, and acceptance criteria
  that project 2 will formalize.
- A single vocabulary, fixed in the PRD, that projects 2 through 4 and all
  future code use unchanged.
- Every place the as-built code disagrees with the PRD recorded in
  `ISSUES.md` as drift, in the existing ISSUES.md house format.

## Non-goals

- No YANG, no `.cpn.tcl`, no `.feature` files. Sketches only, in the PRD.
- No diagram changes.
- No code changes. No moduledoc or README edits.
- No reconciliation of drift. Record it, do not fix it.

## Anti-goals

Things that would make this a failure even if the files exist:

- **A PRD that describes the code.** If a reader could regenerate the PRD from
  `lib/`, it is the wrong document. The PRD states intent; ISSUES.md states
  the gap.
- **LLM-centric framing.** The orchestration essay of 2026-05-19 settled this:
  orchestration is the discipline, the LLM is one possible performer and one
  possible orchestrator, neither role intrinsic. A PRD organized around "the
  agent loop" has reverted.
- **Prose where a sketch belongs.** Data models, action models, and acceptance
  criteria are sketched in the forms project 2 will formalize, not described
  in paragraphs.
- **Invented history.** Every MRD claim traces to a vault note or a dated
  spec. Nothing is attributed to Ian that Ian did not write.

## Constraints

- Markdown, lint-clean per the global CLAUDE.md rules.
- No YAML or JSON anywhere, including front matter.
- File locations follow `comn`: `arch/mrd.md`, `arch/prd.md`.
- The PRD's section skeleton follows `comn/arch/prd.md` so the three Elixir
  repos read alike: Executive Summary, Product Goals, Functional Requirements,
  Non-Functional Requirements, Data Models, Action Models, Acceptance
  Criteria, Release Plan.
- The MRD's skeleton follows `comn/arch/mrd.md`: Product Concept, Market
  Problem, Target Market, Product Requirements, Differentiation, Success
  Metrics, Release Plan.
- Source citations are relative paths for repo files and vault-relative paths
  for vault notes, in a Sources section at the end of each document.

## Sources

### MRD sources, in order of weight

| Vault note | Date | Supplies |
| --- | --- | --- |
| `202 Personal Information Architecture/software factory.md` | 2026-01-02 | Product concept: a personal factory converting intent to running systems. Departments. Scale ceiling. |
| `099 Katachora/90-99/99 Conversations with LLMs/Automated Software Factory.md` | 2026-01-02 | The plan. "The leverage is upstream" of code generation. |
| `000 Zettelkasten/20260715235136 Intent-first factory design.md` | 2026-07-15 | The pipeline itself: YANG, Petri nets, Gherkin, no prose. |
| `003 Technology/.../Why open source hasn't solved agent framework problems.md` | 2026-06-29 | Market problem and differentiation. Why not an existing harness. |
| `003 Technology/.../Agentic Engineering Frustrations.md` | 2026-06-16 | Anti-goals: engineering pain relocated into markdown and brittle behavioral contracts. |
| `003 Technology/.../Agentic Dark Factory ECS.md` | 2026-06-16 | Runtime shape: stateful simulation with actors, resources, rules, replay. |
| `003 Technology/.../Daemon vs Agent.md` | 2026-01-02 | Vocabulary: what an agent is and is not. |
| `003 Technology/.../Elixir and LLMs.md` | 2026-01-12 | Why BEAM. |
| `000 Zettelkasten/20260715151803 Event-Driven Automation for Agentic Factories.md` | 2026-07-15 | Events as the factory's nervous system. |
| `000 Zettelkasten/20260715151808 Explicit Systems for Rule and Policy Execution.md` | 2026-07-15 | Policy as explicit, inspectable data. |
| `000 Zettelkasten/20260715202648 Centralized LLM Controller via Tcl Orchestration.md` | 2026-07-15 | The hub idea before the hub spec. |

The `003 Technology` path abbreviated above is
`003 Technology/90-99/99 conversations with the ghost/`.

Ghost-conversation notes are dialogues. Only the `[!QUESTION]` blocks and
Ian's own turns are Ian's position. The model's replies are context, not
source, and are not cited as Ian's requirements.

The same rule applies to the two dialogue transcripts in `arch/`: the
orchestration essay and `jobs are to tasks as policy is to rules.md`. Ian's
turns are the source. The model's elaborations of them may be quoted as
elaboration Ian did not reject, and are cited as such, never as Ian's words.
The Vocabulary section's definitions are this design doc's own, approved by
Ian on 2026-11-26, and the PRD's Sources section says so. (Builder-check
question, settled by the author.)

### PRD sources

| Repo file | Supplies |
| --- | --- |
| `arch/2026-05-19-orchestration-and-the-role-of-llms.md` | The governing frame. §4 and §7 define job, orchestrator, plan, scheduler, task, performer. |
| `arch/jobs are to tasks as policy is to rules.md` | Vocabulary pair. |
| `arch/Remaining gaps, roughly ordered by impact.md` | Feature inventory. Its status column is stale (ISSUES.md records this); the builder re-verifies each row against `lib/` and the hub design and uses the corrected status. The note itself is not edited here; project 4 owns it. (Author's call.) |
| `docs/superpowers/specs/2026-04-10-tuple-space-design.md` | Coordination. |
| `docs/superpowers/specs/2026-04-11-agent-orchestration-design.md` | Agents as performers. |
| `docs/superpowers/specs/2026-04-10-mcp-client-design.md` | External tool sources. |
| `docs/superpowers/specs/2026-05-03-tool-discovery-design.md` | Tool substrate: ads, kinds, bindings, policy, dispatcher. |
| `docs/superpowers/specs/2026-05-07-mdns-llm-discovery.md` | Discovery shims. |
| `docs/superpowers/specs/2026-05-19-native-function-calling.md` | Superseded by the essay. Cited as what was rejected and why. |
| `docs/superpowers/specs/2026-08-05-exec-binding-adapter-design.md` | Local command execution and blast radius. |
| `docs/superpowers/specs/2026-10-02-anemos-verbs-design.md` | Introspection: look, recon, choices. |
| `docs/superpowers/specs/2026-10-02-anemos-events-design.md` | Event taxonomy. |
| `docs/superpowers/specs/2026-10-02-private-llm-hub-design.md` | The daily-use target. Turn, codecs, streaming, policy on every generate. |
| `ISSUES.md` | Known drift already recorded. |
| `~/github/comn/arch/prd.md` | Skeleton and tone. |

## Approaches considered

**A. Intent-first PRD, drift to ISSUES.md.** Write the PRD from the sources
above. Afterward, walk `lib/` once and record every disagreement in ISSUES.md.
Models in project 2 follow the PRD.

**B. As-built PRD.** Document what exists. Models match code exactly.

**C. Two PRDs, one per half.** A substrate PRD and a hub PRD, mirroring the
hub design's split between `llmagent` and `agento`.

Ian picked **A** on 2026-11-26. B was rejected because its models would have
nothing to test the code against, and it fails the "describes the code"
anti-goal by construction. C was dropped because the hub is `agento`'s PRD to
write; llmagent's PRD covers the substrate the hub rides on, and names the hub
as its first consumer.

## The design

### Ubiquitous language

The PRD fixes these terms in a Vocabulary section near the top, one line
each, and uses them unchanged everywhere after. The list below is the starting
set; the PRD author extends it from the sources but does not rename.

- **Job**: a thing to be done, as handed to an orchestrator.
- **Orchestrator**: decomposes a job into a plan. May be code, an LLM, a
  hybrid, or recursive.
- **Plan**: the graph of tasks an orchestrator produces from a job. Its
  shape is a Coloured Petri Net in `cpn-spec` form: places typed by YANG,
  transitions are tasks, performers bind to transitions. A plan and an action
  model are the same kind of artifact. (Ian, 2026-11-26.)
- **Scheduler**: routes tasks to performers; owns parallelism, ordering,
  dependencies.
- **Task**: one unit a performer can do.
- **Performer**: anything that does a task: a function, an LLM, a
  sub-orchestrator, an external service, a human.
- **Tool**: a performer the substrate can discover, describe, and dispatch to.
- **Ad**: a tool's self-description: id, kind, actions, bindings, blast
  radius.
- **Kind**: one of the seven canonical tool categories: query, action,
  stream, compute, coordinate, spawn, generate. The gaps table says six; the
  code says seven; seven is right.
- **Binding**: how a tool is reached: native, MCP, exec, HTTP, and so on.
- **Policy**: the explicit, inspectable data that decides whether a caller may
  dispatch a given action. Deny by default.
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

**The orchestration frame is vocabulary, not requirements.** (Ian,
2026-11-26.) Job, orchestrator, plan, scheduler, and performer are defined
above and used throughout, but the PRD has no orchestration subsystem and no
FR requires a job object, a plan object, or a scheduler. Subsystem 6, Agents,
is written from the 2026-04-11 agent orchestration spec as designed. The
essay's critique of that design goes in the PRD's Open Questions section as
the first entry, with the essay cited, so the next PRD revision can promote
it. The drift pass therefore does not file the agent loop's shape as drift.

The PRD also carries a short "words we do not use" list: *assistant*,
*copilot*, *prompt engineering*, *agentic*. Each gets one line saying what to
say instead.

### MRD contents

Follows the `comn` skeleton. Specific to llmagent:

- **Product Concept**: the runtime half of the personal software factory. The
  factory converts intent to running systems; llmagent is the part that
  schedules and supervises the performers that do the work, LLMs among them.
- **Market Problem**: two problems from the vault. First, existing harnesses
  are Python piles optimized for monetization, installed by piping a script to
  a shell, and not inspectable. Second, "agentic engineering" has moved
  engineering into markdown and brittle behavioral contracts, losing
  whiteboards, languages, and test suites.
- **Target Market**: one person, occasionally a hundred, never more than ten
  thousand. Federate past that. Secondary: the sibling projects (`agento`,
  `anemos`, `cliff`, `comn`) that consume it.
- **Product Requirements**: the factory's needs of its runtime, stated as
  market needs not features. Inspectable. Explicit policy. Replayable.
  Local-first with private LLMs. BEAM supervision. Lagging technology where
  possible.
- **Differentiation**: orchestration is the discipline, LLM is the help.
  Deny-by-default policy as data. Discovery over configuration. Events as the
  record. What llmagent is not: a chat framework, a prompt library, a vendor
  SDK wrapper.
- **Success Metrics**: daily use of the hub by Claude Code, pi, OpenCode, and
  T3 Code with no per-session setup. Every tool call traceable through one
  dispatcher and one event log. A new tool added by writing an ad, not by
  editing the runtime.
- **Release Plan**: the three hub sub-projects named in the hub design, plus
  the open rows of the gaps table. Hub sub-project 1's substrate half (Turn,
  codecs, stream events) is llmagent's and carries FR numbers. Sub-projects 2
  and 3 are `agento`'s, consistent with dropping approach C, and appear here
  only as consumer milestones with no FR numbers. If llmagent ever grows an
  MCP server of its own, that is a new spec, not a line in this plan.
  (Author's call.)

### PRD contents

Follows the `comn` skeleton, with the Vocabulary section inserted after the
Executive Summary and an Open Questions section before the Release Plan. Functional Requirements are grouped by subsystem, one
subsystem per spec-cluster:

1. Tool substrate (ads, kinds, bindings, policy, dispatcher, discovery)
2. Performers (native tools, MCP, exec, LLM clients)
3. Introspection (anemos verbs: look, recon, choices, describe)
4. Turn and codecs (canonical turn, stream events, vendor shims)
5. Coordination (tuple space)
6. Agents (supervised orchestration loops, loadouts, history)
7. Events (bus, log, durable log, taxonomy)
8. Operational (configuration, discovery via busybody, health, release)

Each requirement is one sentence, numbered `FR-<subsystem>-<n>`, stating what
the system does, in the vocabulary. No implementation detail.

**Data Models** section: one sketch per aggregate, in the pseudo-YANG list
form `comn/arch/prd.md` uses. Candidates: Ad, Policy, Turn, Event, Tuple,
Agent state. Plan is not sketched, since the orchestration frame is
vocabulary only; its Petri net shape is recorded in the Vocabulary. Each
sketch names the aggregate, its fields with types, and which subsystem owns
it. Project 2 turns these into YANG.

**Action Models** section: one sketch per flow, as a place and transition
list in prose-free form, matching the `cpn-spec 1.0` statement vocabulary
closely enough that project 2 can write the `.cpn.tcl` from it. This departs
from `comn/arch/prd.md`, whose action sketches are arrow chains; the
`cpn-spec` form is what `ex_cpn` parses and what
`avx-ms-sentinel/arch/action-models/` uses, so it wins. (Author's call.) Candidates:
dispatch under policy, a hub generate turn, tool discovery and registration,
an agent orchestration loop, tuple space hand-off between agents. Each names
its places, its transitions, and which Data Model type each place carries.

**Acceptance Criteria** section: checkbox lists per subsystem, each line a
single Given/When/Then-able statement in the vocabulary. Project 2 turns these
into `.feature` files.

**Release Plan**: as the MRD, with the gaps table's open rows mapped to
requirement numbers.

### Drift pass

After both documents are drafted and before hand-off, one pass over `lib/`
and `test/` against the PRD. Every disagreement becomes an ISSUES.md entry in
the existing format (title, Symptom, Why it matters, What should change), with
a `**PRD:** FR-...` line naming the requirement it violates. Expected finds,
from ISSUES.md: the two `blast_radius` shapes, `Tools.Agent` advertising
actions it does not implement, and the legacy `LLMAgent.Tools` registry
still coexisting with the substrate. Issues ISSUES.md already marks fixed,
such as `Wire` dropping `:meta` (fixed 2026-08-05), are not refiled; the
builder checks the Fixed line before filing anything.

### Order of work

1. Read every source in the two tables. Extract Ian's positions from the
   ghost notes into a scratch file with citations.
2. Draft the Vocabulary. Check every term against the specs for collisions.
3. Draft the MRD.
4. Draft the PRD, Vocabulary first, then requirements, then the three sketch
   sections, then acceptance criteria.
5. Drift pass. Append to ISSUES.md.
6. Lint the markdown.
7. Commit on this branch.

## What is left to the builder

- Exact wording of requirements, within the vocabulary.
- How many data model sketches and action model sketches. Enough that
  project 2 has no aggregate or flow to invent, no more.
- Whether a subsystem in the Functional Requirements list splits or merges,
  provided the vocabulary holds.
- The order and grouping within ISSUES.md.

## Not decided here

- The YANG module naming scheme, CPN file naming, and feature directory name
  (`features/` as in `comn`, or `acceptance-tests/` as in `avx-ms-sentinel`).
  Project 2's design doc.
- Whether ex_doc is added and how the docs quote the models. Project 4.
