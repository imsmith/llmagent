# Spec stack: data models, action models, acceptance scenarios

Project 2 of 4 in the documentation refresh. Follows the retroactive MRD/PRD
(`2026-11-26-retroactive-mrd-prd-design.md`). Precedes the as-built diagram
refresh (Project 3) and the docs refresh (Project 4).

## Intent

llmagent skipped the front of the house pipeline. Project 1 wrote the MRD
and PRD after the fact. The PRD carries ten data-model sketches in
pseudo-YANG and five action models in `cpn-spec 1.0`, all inline, none
machine-checked against each other, and no acceptance scenarios beyond
Given/when/then bullets. Ian: "I try to pull the data model and action
model from the mrd/prd... and we probably skipped that."

This project pulls those sketches out into the same artifact set comn,
cliff and avx-ms-sentinel use, and makes the set check itself:

- `arch/data-models/*.yang` own the shape of each aggregate.
- `arch/action-models/*.cpn.tcl` own the behaviour, with every place
  typed against a real YANG node.
- `arch/features/*.feature` own the acceptance scenarios, with every
  scenario traced to a real transition.
- A manifest and a validator make those three claims mechanical.

The PRD remains the owner of intent. After this project it points at the
files for shape instead of carrying copies.

## Goals

1. One YANG module per PRD aggregate (Ad, Policy, Turn, Event, Tuple,
   Pattern, AgentState, Call, ToolCall, StreamEvent) plus one shared
   types module. Each module cites its owning FR and its design spec.
2. The five PRD nets as `.cpn.tcl` files, places retyped to real
   `module:node` references, otherwise unchanged in structure. Plus three
   new nets written from the PRD prose so every subsystem has an action
   model: `introspection` (FR-INTRO-1..6), `event-log-and-bus`
   (FR-EVENT-2..6), `supervision-and-ops` (FR-OPS-1,2,4,5, FR-COORD-3,
   FR-AGENT-5). Ian chose this over leaving those criteria untraced.
3. One `.feature` file per PRD subsystem (SUB, PERF, INTRO, TURN, COORD,
   AGENT, EVENT, OPS). Every PRD acceptance criterion becomes a scenario
   that names its FR and traces to at least one transition.
4. `arch/spec-manifest.tcl` listing every file above, in the
   `spec-manifest 1.0` form avx-ms-sentinel uses.
5. avx-ms-sentinel's `spec-validator/` copied into llmagent and wired
   to `make`: its own tests run under `test-tcl`, and a `spec` target
   runs the validator over the manifest. Both green on the result.
6. The PRD's Data Models and Action Models sections become indexes: one
   line per aggregate or net, with the Owner line and a link to the file.
   The structural checks that today read sketches out of the PRD read
   the files instead.

## Non-goals

- No change under `lib/`, `test/llmagent/`, `priv/`, `bin/`. This project
  writes specification, not code. Drift between spec and code is recorded
  in the YANG `description` and ISSUES.md, as Project 1 did, not fixed.
- No diagrams. Project 3 refreshes `arch/diagrams/*.c4`; the manifest's
  `likec4 {}` section stays empty until then.
- No moduledocs, README, TRYIT or guides. Project 4.
- No `implementation {}` bindings in the manifest. The validator's
  conformance pass checks JSON documents against YANG; llmagent has no
  JSON artifacts to bind. The section is present and empty, because the
  manifest parser requires it.
- No new aggregates. If a net needs a place type that no PRD aggregate
  covers, the net gets a grouping inside an existing module and the PRD
  gets a drift comment, not a new module. The three new nets will need
  groupings for at least an introspection statement, a log entry, a
  subscription, a space, and a supervised child; those live in the
  module whose FR owns them (event, tuple, agent-state), never in a new
  module.
- No executable step definitions. The features are specification; wiring
  them to ExUnit is a later decision.

## Anti-goals

These would make the result a failure even if every check passed:

- YANG that transcribes Elixir structs field by field. The modules model
  the domain the PRD describes. Where code and PRD disagree, the module
  follows the PRD and the description names the drift.
- Scenarios that restate the FR sentence with "Given the system" and no
  real When. Each scenario must have an actor or trigger, an action, and
  an observable outcome that could fail.
- Transitions invented to give a scenario something to trace to, or
  scenarios invented to cover a transition. Coverage gaps are reported,
  not papered over.
- Features written as user stories ("As a… I want…"). llmagent's
  features describe system behaviour under policy, as the PRD criteria
  already do.
- Place types bent to whatever the YANG happens to contain. If a net
  needs a node the model lacks, the model grows a grouping.

## Constraints

- The validator's YANG parser is the house one in Tcl, not pyang (not
  installed, not wanted). It resolves `module:node` against top-level
  `container` and `grouping` statements only. Every place type must name
  one of those two. It parses `typedef`, `grouping`, `container`, `leaf`,
  `leaf-list`, `list`, `uses`. Modules stay within that subset:
  no `choice`, `augment`, `identity`, `deviation`, `rpc`, `notification`.
- Syntactic YANG validity beyond that is checked once, by hand, with
  `ExYang.parse/1` from the sibling `ex_cpn`-style checkout at
  `~/github/ex_yang`. It is not added as a dependency.
- Nets must parse under both the copied validator and `ExCpn.parse_file/1`
  plus `ExCpn.validate/1`, as the PRD nets already do.
- Gherkin trace tags take the validator's form on the line above the
  scenario: `@trace(net:transition, net:transition)`.
- Vocabulary is the PRD's. Forbidden words from the PRD (assistant,
  copilot, prompt engineering, agentic) do not appear outside wire enums.
- Markdown stays lint-clean under `scripts/mdlint.tcl`. No YAML, no JSON.
- `mix test` is redirected to a file, never piped. It is not expected to
  change: the nine anemos failures filed in ISSUES.md remain.
- Nothing is deleted without asking. The PRD sketches are replaced by
  indexes as a stated goal of this document; nothing else goes.

## Approaches

Three ways to make the spec stack check itself were considered.

1. **Copy avx-ms-sentinel's `spec-validator/` into llmagent.** Pure Tcl,
   zero new dependencies, already does manifest, YANG, CPN, Gherkin and
   two-way traceability, with its own tcltest suite. Cost: a second copy
   that can drift from avx's. Chosen.
2. **Extract the validator to its own repository** and consume it from
   both. The right long-term shape, but a third project in the middle of
   this one, and it would need a release and pin story before llmagent
   could use it.
3. **A Mix task over ex_cpn and ex_yang.** Real YANG parsing, but no
   traceability or Gherkin support exists; it would all be new Elixir
   for a check that Tcl already performs.

Ian chose 1.

## Decisions

### Layout

```text
arch/
  spec-manifest.tcl
  data-models/
    llmagent-types.yang
    llmagent-ad.yang
    llmagent-policy.yang
    llmagent-turn.yang
    llmagent-event.yang
    llmagent-tuple.yang
    llmagent-pattern.yang
    llmagent-agent-state.yang
    llmagent-call.yang
    llmagent-tool-call.yang
    llmagent-stream-event.yang
  action-models/
    dispatch-under-policy.cpn.tcl
    hub-generate-turn.cpn.tcl
    tool-discovery-and-registration.cpn.tcl
    agent-orchestration-loop.cpn.tcl
    tuple-space-handoff.cpn.tcl
    introspection.cpn.tcl
    event-log-and-bus.cpn.tcl
    supervision-and-ops.cpn.tcl
  features/
    tool-substrate.feature
    performers.feature
    introspection.feature
    turns.feature
    coordination.feature
    agents.feature
    events.feature
    operations.feature
spec-validator/
  bin/sv
  lib/*.tcl
  tests/*.tcl
```

Hyphenated directory names match `arch/diagrams` and cliff. The
validator is copied verbatim at avx-ms-sentinel's current commit; the
copy's README records that commit so drift can be measured.

### YANG conventions

- Module name equals file stem. Namespace `urn:llmagent:<aggregate>`.
  Prefix is a short lower-case token recorded in the module.
- `yang-version 1.1`. One `revision 2026-11-26` with a description that
  cites the PRD section and the owning FR.
- Each module `import`s `llmagent-types` for shared typedefs: Kind,
  blast-radius scope, binding kind, event-type pattern, identifiers,
  timestamps. Nothing else is imported; no IETF modules, since the
  validator does not resolve them.
- The aggregate is a top-level `container` named for the aggregate in
  lower-case hyphenated form (`ad`, `policy`, `agent-state`). Shared
  shapes that nets type against but that are not aggregates are
  `grouping`s in the module that owns them. The PRD Owner line becomes
  the module's `reference`.
- Where the PRD carries a `<!-- drift: -->` comment, the module's
  `description` carries the same text, and the module models the PRD
  shape, not the code's.

### Action model conventions

- The five PRD nets move verbatim except for place types. `llmagent:Call`
  becomes `llmagent-call:call`, and so on. Where a PRD net typed a place
  with an aggregate that was a stand-in (`shim-line` as Ad, `ad-announced`
  as Ad), the ruling from Project 1 stands and the type stays.
- Each file opens with a comment naming the PRD flow, the owning FRs, and
  the design spec, in the form avx-ms-sentinel uses.
- Transition names are stable identifiers: features trace to them, so a
  rename is a breaking change to both files.
- The three new nets are built the way the PRD nets were in Project 1:
  each transition's label quotes or paraphrases the PRD sentence it
  realises, and the file header lists the FRs it covers. A transition
  with no PRD sentence behind it does not exist. The PRD Action Models
  index gains a bullet per new net, and the five-flow sentence in the
  PRD becomes eight.

### Feature conventions

- One file per PRD subsystem, `Feature:` line naming the subsystem as
  the PRD does, a one-paragraph description, no `As a` story.
- A `Background:` only where every scenario in the file shares a
  precondition (a Policy in force, a Hub listening). Otherwise none.
- One scenario per PRD acceptance criterion, titled `FR-X-n: <outcome>`.
  Given/When/Then from the criterion, expanded to concrete values where
  the PRD was abstract. Extra scenarios only where a transition has no
  criterion covering it and the PRD text supports the behaviour.
- Every scenario carries `@trace(...)` naming the transitions it
  exercises. A scenario that describes a refusal traces to the refusing
  transition.

### Manifest and make

- `arch/spec-manifest.tcl` has `yang`, `cpn`, `gherkin` sections and an
  empty `likec4 {}` with a comment pointing at Project 3.
- `make spec` runs
  `tclsh spec-validator/bin/sv validate --manifest arch/spec-manifest.tcl --basedir . --pass manifest --pass parse --pass consistency --pass coverage`.
  The `conformance` and `orphans` passes are not run: both exist to bind
  implementation files to specs, llmagent binds none, and `orphans`
  would flag `mix.exs` as an unbound implementation file. Naming the
  passes keeps the copy verbatim. (Builder check; my call.)
- Coverage is a hard failure in the validator: every transition in every
  net must be traced by at least one scenario, or `make spec` is red.
  That rule stands. Transitions no PRD criterion names today
  (`renew`, `continue`, `finish`) get scenarios written from the PRD
  prose that already describes them. No transition is removed to make
  coverage pass. (Builder check; my call.)
- `make test-tcl` gains `tclsh spec-validator/tests/run_all.tcl`.
- `make test` already depends on `test-tcl`; `spec` is added to it.
- The pre-commit hook is not installed. It is left in the copy for
  anyone who wants it.

### PRD edits

- Data Models section: the heading, one sentence pointing at
  `arch/data-models/`, then one bullet per aggregate: name, Owner line,
  file link. Sketches and drift comments go; the drift text lives in the
  YANG descriptions.
- Action Models section: same shape, one bullet per net with its label
  and file link. Fenced nets go.
- `test/tcl/mdlint_test.tcl`'s `prd-models` case changes from parsing
  fenced sketches to asserting the index shape and that each linked file
  exists. The YANG and net checks move to the validator.
- Three Release Plan rows are added: "Data models", "Action models",
  "Acceptance scenarios". Source cites this design document, not an FR,
  so the open-drift rule on Done rows does not apply. "Verified against"
  names `arch/spec-manifest.tcl`. The `prd-acceptance` check widens its
  accepted path prefixes from `lib/` and `docs/superpowers/specs/` to
  include `arch/`; this is the one Project 1 guard this project loosens,
  and it loosens it only to a path that must exist. (Builder check; my
  call.)

### Branch

Work continues on `t3/e8e432b8` in the current worktree, which main
already contains. It merges to main the same way Project 1 did.

## Left to the builder

- Leaf types, enumerations and `mandatory` flags inside each module,
  from the PRD sketches and the cited design specs.
- Which groupings the nets need beyond the ten aggregates.
- Which transitions each scenario traces to.
- Concrete values in scenario steps.
- Order of modules in the manifest and of scenarios in a feature.
- The validator copy's README wording.

## Verification

- `make spec` exits 0 with no errors; its coverage report lists any
  untraced transitions and unreferenced YANG nodes, and the plan's final
  task decides each one (add a scenario, or record why not).
- `make test-tcl` green including the validator's own suite and the
  updated `mdlint_test.tcl`.
- `make lint-md` clean.
- Every `.cpn.tcl` parses and validates with ex_cpn.
- Every `.yang` parses with ex_yang (hand check, recorded in the plan).
- `mix test > _build/mix-test.log 2>&1` shows 699/708 with the nine
  anemos failures only.
