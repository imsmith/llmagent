# Spec Stack Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Pull the PRD's data-model and action-model sketches into checked YANG, `.cpn.tcl` and `.feature` files under `arch/`, validated by a copy of avx-ms-sentinel's Tcl spec validator.

**Architecture:** Eleven YANG modules own shape, eight nets own behaviour with every place typed `module:node`, eight feature files own acceptance with every scenario `@trace`d to a transition. `arch/spec-manifest.tcl` lists them; `make spec` runs the validator's manifest, parse, consistency and coverage passes. The PRD keeps intent and points at the files.

**Tech Stack:** Tcl 8.6 (validator, tcltest), YANG 1.1 (subset the validator parses), cpn-spec 1.0 (ex_cpn and the validator), Gherkin. No new Elixir dependencies.

**Spec:** `docs/superpowers/specs/2026-11-26-spec-stack-design.md`

## Global Constraints

- No change under `lib/`, `test/llmagent/`, `priv/`, `bin/`.
- Validator copied verbatim from `~/github/avx-ms-sentinel/spec-validator` at repo commit `52f045b` (last commit touching it: `8488cae`). No patches to `spec-validator/`.
- YANG subset: `module`, `yang-version 1.1`, `namespace`, `prefix`, `import`, `organization`, `contact`, `description`, `reference`, `revision`, `typedef`, `grouping`, `container`, `list`, `leaf`, `leaf-list`, `uses`, `type`, `enum`, `pattern`, `default`, `mandatory`. Nothing else.
- Place types name a top-level `container` or `grouping` of the named module. Groupings are used only within their own module.
- Module name equals file stem; namespace `urn:llmagent:<aggregate>`; one `revision 2026-11-26`; `reference` carries the Owner FR and spec path from the PRD.
- Manifest keys equal file stems. Gherkin `@trace(<manifest-key>:<transition>)`.
- PRD vocabulary; forbidden words (assistant, copilot, prompt engineering, agentic) appear only inside the Turn role enum.
- `make spec` = `tclsh spec-validator/bin/sv validate --manifest arch/spec-manifest.tcl --basedir . --pass manifest --pass parse --pass consistency --pass coverage`.
- Markdown lint-clean under `scripts/mdlint.tcl`. No YAML, no JSON.
- `mix test` only as `mix test > _build/mix-test.log 2>&1`; expected 699/708, nine anemos failures.
- Nothing deleted without asking, except the PRD sketches the design replaces with indexes.

## Review Focus

1. A YANG `pattern` or `description` containing `{`, `}`, `;` or `"` inside a quoted string. The validator's tokenizer must not split it. Pinned in Task 3 by `llmagent-types` carrying a pattern with braces and the parse check listing its typedefs.
2. A `uses` of a grouping from another module. The validator resolves only local groupings, so coverage would misreport. Pinned by the Global Constraint and the Task 3 node listing per module.
3. A `@trace` tag with two or more references separated by `, `. Pinned in Task 8 by at least one such scenario and `make spec` consistency passing.
4. `Scenario Outline` with `Examples`. The validator parses it but the trace tag placement differs; the features use plain `Scenario` only. Pinned by the Task 8 grep for `Outline` returning nothing.
5. A transition renamed in a net after features exist. `make spec` consistency fails naming the feature and scenario. Pinned in Task 9 by deliberately breaking one trace and watching the failure before restoring.

---

### Task 1: Copy the validator and run its suite under make

**Files:**

- Create: `spec-validator/` (copy of upstream, verbatim)
- Create: `spec-validator/README.md`
- Create: `test/tcl/spec_validator_suite.tcl`
- Modify: `Makefile` (`test-tcl`)

**Interfaces:**

- Produces: `spec-validator/bin/sv` runnable as `tclsh spec-validator/bin/sv validate ...`; `::sv::yang::parse path`, `::sv::cpn::parse path`, `::sv::gherkin::parse path` sourceable from `spec-validator/lib/*.tcl` for per-file checks in later tasks.

- [ ] **Step 1: Copy upstream**

```bash
cp -r ~/github/avx-ms-sentinel/spec-validator spec-validator
git -C ~/github/avx-ms-sentinel rev-parse HEAD
```

Expected: directory with `bin/sv`, `hooks/pre-commit`, `lib/` (8 files), `tests/` (9 files plus `fixtures/`).

- [ ] **Step 2: Write `spec-validator/README.md`**

Three paragraphs: origin (path and commit `52f045b` of avx-ms-sentinel, 2026-11-26), that it is unpatched and drift is measured with `diff -r`, and how llmagent runs it (`make spec`, `make test-tcl`). Lint-clean.

- [ ] **Step 3: Write the suite runner `test/tcl/spec_validator_suite.tcl`**

Runs every `spec-validator/tests/*_test.tcl` through tcltest's `runAllTests` with `-testdir` pointing at `spec-validator/tests`, and installs the same `::tcltest::cleanupTestsHook` that `test/tcl/mdlint_test.tcl` uses so a failing file exits 1. Paths resolved from `[info script]`, not cwd.

- [ ] **Step 4: Run it**

Run: `tclsh test/tcl/spec_validator_suite.tcl; echo exit=$?`
Expected: `Total 79 Passed 79 ... Failed 0` and `exit=0`.

- [ ] **Step 5: Prove the hook fires**

Temporarily append `test fail-me {} -body {expr 1} -result 2` to `spec-validator/tests/report_test.tcl`, rerun, expect `exit=1`, then restore that one file by copying it from upstream again.

- [ ] **Step 6: Wire `make test-tcl`**

Append `tclsh test/tcl/spec_validator_suite.tcl` to the `test-tcl` recipe.

Run: `make test-tcl; echo exit=$?`
Expected: four suites, `exit=0`.

- [ ] **Step 7: Commit**

```bash
git add spec-validator test/tcl/spec_validator_suite.tcl Makefile
git commit -m "build: copy avx-ms-sentinel spec-validator (52f045b) and run its suite"
```

### Task 2: Manifest and `make spec`, red

**Files:**

- Create: `arch/spec-manifest.tcl`
- Modify: `Makefile` (`spec` target, `test` dependency, `.PHONY`, `lint-md` gains the design doc)

**Interfaces:**

- Produces: the manifest key set every later task must satisfy. Keys and paths:

```tcl
spec-manifest 1.0

yang {
  llmagent-types        arch/data-models/llmagent-types.yang
  llmagent-ad           arch/data-models/llmagent-ad.yang
  llmagent-policy       arch/data-models/llmagent-policy.yang
  llmagent-call         arch/data-models/llmagent-call.yang
  llmagent-turn         arch/data-models/llmagent-turn.yang
  llmagent-stream-event arch/data-models/llmagent-stream-event.yang
  llmagent-tool-call    arch/data-models/llmagent-tool-call.yang
  llmagent-event        arch/data-models/llmagent-event.yang
  llmagent-tuple        arch/data-models/llmagent-tuple.yang
  llmagent-pattern      arch/data-models/llmagent-pattern.yang
  llmagent-agent-state  arch/data-models/llmagent-agent-state.yang
}

cpn {
  dispatch-under-policy           arch/action-models/dispatch-under-policy.cpn.tcl
  hub-generate-turn               arch/action-models/hub-generate-turn.cpn.tcl
  tool-discovery-and-registration arch/action-models/tool-discovery-and-registration.cpn.tcl
  agent-orchestration-loop        arch/action-models/agent-orchestration-loop.cpn.tcl
  tuple-space-handoff             arch/action-models/tuple-space-handoff.cpn.tcl
  introspection                   arch/action-models/introspection.cpn.tcl
  event-log-and-bus               arch/action-models/event-log-and-bus.cpn.tcl
  supervision-and-ops             arch/action-models/supervision-and-ops.cpn.tcl
}

# Project 3 refreshes arch/diagrams/*.c4 and lists them here.
likec4 {}

gherkin {
  tool-substrate arch/features/tool-substrate.feature
  performers     arch/features/performers.feature
  introspection  arch/features/introspection.feature
  turns          arch/features/turns.feature
  coordination   arch/features/coordination.feature
  agents         arch/features/agents.feature
  events         arch/features/events.feature
  operations     arch/features/operations.feature
}

# llmagent binds no implementation files; the parser requires the section.
implementation {}
```

- [ ] **Step 1: Write the manifest exactly as above**

- [ ] **Step 2: Add the make target**

`spec:` recipe is the Global Constraints command. Add `spec` to `.PHONY` and to `test: test-ex test-tcl spec`. Add `docs/superpowers/specs/2026-11-26-spec-stack-design.md` to `lint-md`.

- [ ] **Step 3: Run it red**

Run: `make spec; echo exit=$?`
Expected: manifest pass fails listing 27 missing spec files, `exit=1`.

- [ ] **Step 4: Commit**

```bash
git add arch/spec-manifest.tcl Makefile
git commit -m "build: spec manifest and make spec (red until the files exist)"
```

### Task 3: YANG types, Ad, Policy, Call

**Files:**

- Create: `arch/data-models/llmagent-types.yang`, `llmagent-ad.yang`, `llmagent-policy.yang`, `llmagent-call.yang`

**Interfaces:**

- Produces nodes later tasks type against: `llmagent-ad:ad`, `llmagent-ad:statement` (grouping: look, recon, choices; FR-INTRO-4), `llmagent-policy:policy`, `llmagent-policy:rule` (grouping), `llmagent-call:call`.
- Typedefs in `llmagent-types` (prefix `lt`): `coordinate` (pattern `[a-z][a-z0-9_]*(\.[a-z0-9_*]+)*`), `kind` (enum query action stream compute coordinate spawn generate), `binding-kind` (enum module process remote http mcp exec), `blast-radius` (enum pure local system external unknown), `idempotency` (enum idempotent non_idempotent unknown), `fidelity` (enum authoritative trained speculative), `refusal` (enum explicit_deny not_allowed fidelity_too_low provenance no_policy), `outcome` (enum ok refused failed), `identifier` (string, length 1..255), `timestamp` (RFC 3339 pattern with braces, as comn-types), `event-type` (pattern `[a-z][a-z0-9_]*\.[a-z][a-z0-9_]*`), `schema` (string; JSON Schema document carried opaque).

Per-file check used in Tasks 3 to 5 (`YF` is the file):

```bash
tclsh <<'T'
source spec-validator/lib/yang.tcl
set y [::sv::yang::parse $env(YF)]
puts "containers: [dict keys [dict get $y containers]]"
puts "groupings:  [dict keys [dict get $y groupings]]"
puts "typedefs:   [dict keys [dict get $y typedefs]]"
T
```

And the ex_yang hand check: `cd ~/github/ex_yang && mix run -e 'ExYang.parse!(File.read!(System.get_env("YF"))); IO.puts :ok'`.

- [ ] **Step 1: Write `llmagent-types.yang`** with the typedefs above. Header: organization "llmagent", contact the repo URL, description citing PRD Vocabulary, revision citing `arch/prd.md` and the design doc.

- [ ] **Step 2: Check it**

Run both checks with `YF=arch/data-models/llmagent-types.yang`.
Expected: twelve typedefs listed in the Tcl output (Review Focus 1: the `timestamp` pattern's braces survive), `:ok` from ex_yang.

- [ ] **Step 3: Write `llmagent-ad.yang`** from the PRD Ad sketch. Container `ad` with leaves id, coordinate, fidelity, confidence, meta (as a list of key/value), leaf-list kinds, `uses` of groupings `binding`, `operational` (list `action` keyed by name with inputs, outputs, pre, post), `constraint` (idempotency and blast-radius as lists keyed by action; the per-action shape, per the PRD drift comment), `affordance`, `provenance`, `lease`. Grouping `statement` with leaves look, recon and leaf-list choices. Description carries the blast_radius drift text verbatim. `reference "FR-SUB-1; docs/superpowers/specs/2026-05-03-tool-discovery-design.md section 1"`.

- [ ] **Step 4: Write `llmagent-policy.yang`** (container `policy`: lists allow, deny, require_approval each `uses rule`; leaf fidelity_min default trained; container provenance) and `llmagent-call.yang` (container `call`: coordinate, action, kind, args list, caller, ad-id, outcome, refusal, and the Policy as leaf `policy-ref` of type identifier plus boolean `has-policy`, because cross-module `uses` is forbidden). Record the ref-not-embed choice in the description.

- [ ] **Step 5: Check all four**

Expected node lists: `ad` + `statement`; `policy` + `rule`; `call`; types has no containers.

- [ ] **Step 6: Commit**

```bash
git add arch/data-models
git commit -m "arch: YANG data models for types, Ad, Policy, Call"
```

### Task 4: YANG Turn, StreamEvent, ToolCall

**Files:**

- Create: `arch/data-models/llmagent-turn.yang`, `llmagent-stream-event.yang`, `llmagent-tool-call.yang`

**Interfaces:**

- Produces: `llmagent-turn:turn`, groupings `message`, `block`, `tool-def`; `llmagent-stream-event:stream-event`; `llmagent-tool-call:tool-call`.

- [ ] **Step 1: Write the three modules** from the PRD sketches. `block` is a grouping with leaf `type` (enum text image tool_call tool_result reasoning) and the union of the variant fields as optional leaves, since the subset has no `choice`; say so in the description. `message` role enum is `user assistant system` and is the one place the word assistant appears. `stream-event` likewise: leaf `type` (enum start block_start text_delta reasoning_delta tool_args_delta block_stop stop error) plus optional leaves. `extra` fields are lists of key/value.

- [ ] **Step 2: Check all three** with both checks. Expected: `turn` + `message block tool-def`; `stream-event`; `tool-call`.

- [ ] **Step 3: Commit** `arch: YANG data models for Turn, StreamEvent, ToolCall`.

### Task 5: YANG Event, Tuple, Pattern, AgentState

**Files:**

- Create: `arch/data-models/llmagent-event.yang`, `llmagent-tuple.yang`, `llmagent-pattern.yang`, `llmagent-agent-state.yang`

**Interfaces:**

- Produces: `llmagent-event:event`, groupings `log-entry` (event id, agent, timestamp, offset; FR-EVENT-2) and `subscription` (topic pattern, subscriber; FR-EVENT-3); `llmagent-tuple:tuple`, grouping `space` (name, created; FR-COORD-3); `llmagent-pattern:pattern`; `llmagent-agent-state:agent-state`, grouping `supervised-child` (name, kind enum shim mcp agent space, restarts, last-exit; FR-OPS-2, FR-OPS-5).

- [ ] **Step 1: Write the four modules.** `agent-state` carries the PRD drift text (allowed_tools and pinned api_host) in its description; `policy` and `performer` are references by identifier and coordinate.

- [ ] **Step 2: Check all four.** Expected: `event` + `log-entry subscription`; `tuple` + `space`; `pattern`; `agent-state` + `supervised-child`.

- [ ] **Step 3: Run the parse pass over the manifest**

Run: `tclsh spec-validator/bin/sv validate --manifest arch/spec-manifest.tcl --basedir . --pass manifest --pass parse; echo exit=$?`
Expected: manifest pass still fails (nets and features missing); no YANG parse errors appear when run with only the eleven yang entries, which is confirmed by temporarily commenting the `cpn` and `gherkin` bodies and restoring them before commit.

- [ ] **Step 4: Commit** `arch: YANG data models for Event, Tuple, Pattern, AgentState`.

### Task 6: The five PRD nets as files

**Files:**

- Create: `arch/action-models/dispatch-under-policy.cpn.tcl`, `hub-generate-turn.cpn.tcl`, `tool-discovery-and-registration.cpn.tcl`, `agent-orchestration-loop.cpn.tcl`, `tuple-space-handoff.cpn.tcl`

**Interfaces:**

- Consumes: node names from Tasks 3 to 5.
- Produces: transition names exactly as in the PRD (features trace to them).

Type mapping, applied mechanically:

| PRD | File |
| --- | --- |
| `llmagent:Call` | `llmagent-call:call` |
| `llmagent:Event` | `llmagent-event:event` |
| `llmagent:Turn` | `llmagent-turn:turn` |
| `llmagent:Ad` | `llmagent-ad:ad` |
| `llmagent:StreamEvent` | `llmagent-stream-event:stream-event` |
| `llmagent:AgentState` | `llmagent-agent-state:agent-state` |
| `llmagent:ToolCall` | `llmagent-tool-call:tool-call` |
| `llmagent:Tuple` | `llmagent-tuple:tuple` |
| `llmagent:Pattern` | `llmagent-pattern:pattern` |

Per-net check:

```bash
cd ~/github/ex_cpn && mix run -e '{:ok, n} = ExCpn.parse_file(System.get_env("CF")); {:ok, _} = ExCpn.validate(n); IO.puts "ok #{length(n.places)} places #{length(n.transitions)} transitions"'
```

- [ ] **Step 1: Extract each fenced net from `arch/prd.md` into its file**, replace the `yang import llmagent` line with imports of exactly the modules the file's places use, apply the mapping, and add the header comment (PRD flow name, FRs, spec path) in the avx form.

- [ ] **Step 2: Check each with ex_cpn** (`CF=` each path). Expected `ok` and the PRD's place and transition counts: 8/7, 8/6, 7/7, 10/9, 7/3.

- [ ] **Step 3: Check with the validator parser**

```bash
for f in arch/action-models/*.cpn.tcl; do tclsh <<T
source spec-validator/lib/cpn.tcl
puts "$f [dict size [dict get [::sv::cpn::parse $f] transitions]]"
T
done
```

Expected: five lines with the counts above.

- [ ] **Step 4: Commit** `arch: the five PRD action models as cpn-spec files`.

### Task 7: Three new nets from PRD prose

**Files:**

- Create: `arch/action-models/introspection.cpn.tcl`, `event-log-and-bus.cpn.tcl`, `supervision-and-ops.cpn.tcl`

**Interfaces:**

- Produces these transitions (features in Task 8 trace to them; labels quote the PRD criterion):

`introspection` (FR-INTRO-1..6; places typed `llmagent-call:call` and `llmagent-ad:statement`): `bind-verb` (INTRO-1), `try-query` (INTRO-2), `fall-to-action` (INTRO-2), `cut-off-at-deadline` (INTRO-3), `describe` (INTRO-4), `describe-absent` (INTRO-5), `list-verbs` (INTRO-6).

`event-log-and-bus` (FR-EVENT-2..6; places typed `llmagent-event:event`, `llmagent-event:log-entry`, `llmagent-event:subscription`): `append-log` (EVENT-2), `query-log` (EVENT-2), `deliver-to-subscriber` (EVENT-3), `fire-rule-on-topic` (EVENT-4), `emit-from-rule` (EVENT-5), `stop-at-hop-limit` (EVENT-6).

`supervision-and-ops` (FR-OPS-1,2,4,5, FR-COORD-3, FR-AGENT-5; places typed `llmagent-agent-state:supervised-child`, `llmagent-ad:ad`, `llmagent-tuple:space`, `llmagent-agent-state:agent-state`): `start-with-defaults` (OPS-1), `start-in-container` (OPS-4), `restart-shim` (OPS-2), `restart-mcp-alone` (OPS-5), `create-space` (COORD-3), `destroy-space` (COORD-3), `restore-history` (AGENT-5).

- [ ] **Step 1: Write the three nets.** Places are the builder's; every transition above exists with the stated label source; no others.

- [ ] **Step 2: Check with ex_cpn and the validator parser** as in Task 6. Expected: 7, 6, 7 transitions.

- [ ] **Step 3: Run manifest+parse+consistency**

Run: `tclsh spec-validator/bin/sv validate --manifest arch/spec-manifest.tcl --basedir . --pass manifest --pass parse --pass consistency; echo exit=$?`
Expected: fails only at manifest (features missing). Temporarily empty the `gherkin {}` body to confirm `consistency ok` (every place type resolves), then restore.

- [ ] **Step 4: Commit** `arch: introspection, event-log-and-bus, supervision-and-ops action models`.

### Task 8: Feature files

**Files:**

- Create: `arch/features/tool-substrate.feature`, `performers.feature`, `introspection.feature`, `turns.feature`, `coordination.feature`, `agents.feature`, `events.feature`, `operations.feature`

**Interfaces:**

- Consumes: transition names from Tasks 6 and 7.

Trace table (the builder may add a second reference, never replace):

| FR | trace |
| --- | --- |
| SUB-1 | tool-discovery-and-registration:register-direct |
| SUB-2, SUB-3 | dispatch-under-policy:resolve |
| SUB-4 | tool-discovery-and-registration:validate-announced, register-direct |
| SUB-5 | tool-discovery-and-registration:store, evict |
| SUB-6 | dispatch-under-policy:kind-check |
| SUB-7 | dispatch-under-policy:adapter-lookup |
| SUB-8 | dispatch-under-policy:resolve, trust-check, kind-check, adapter-lookup, invoke-and-emit |
| SUB-9, SUB-11 | dispatch-under-policy:refuse-by-policy |
| SUB-10 | dispatch-under-policy:refuse-no-policy |
| SUB-12 | tool-discovery-and-registration:decode-wire |
| PERF-1, PERF-4 | dispatch-under-policy:adapter-lookup |
| PERF-2 | dispatch-under-policy:invoke-and-emit |
| PERF-3 | tool-discovery-and-registration:evict |
| PERF-5 | tool-discovery-and-registration:decode-wire, store |
| PERF-6 | agent-orchestration-loop:generate |
| INTRO-n | introspection as listed in Task 7 |
| TURN-1, TURN-7 | hub-generate-turn:decode |
| TURN-2 | hub-generate-turn:refuse-unknown-block |
| TURN-3, TURN-4 | hub-generate-turn:encode |
| TURN-5 | hub-generate-turn:stream, encode |
| TURN-6 | hub-generate-turn:dispatch-generate |
| COORD-1 | tuple-space-handoff:write, satisfy-take |
| COORD-2 | tuple-space-handoff:satisfy-take, satisfy-read |
| COORD-3 | supervision-and-ops:create-space, destroy-space |
| COORD-4 | tuple-space-handoff:write, satisfy-read |
| COORD-5 | tuple-space-handoff:write, satisfy-take |
| AGENT-1 | agent-orchestration-loop:dispatch-tool, append-history |
| AGENT-2, AGENT-4 | agent-orchestration-loop:spawn-child |
| AGENT-3 | agent-orchestration-loop:child-finishes |
| AGENT-5 | supervision-and-ops:restore-history |
| AGENT-6 | agent-orchestration-loop:build-turn, generate |
| EVENT-1 | dispatch-under-policy:invoke-and-emit |
| EVENT-n (2..6) | event-log-and-bus as listed in Task 7 |
| OPS-1 | supervision-and-ops:start-with-defaults |
| OPS-2 | supervision-and-ops:restart-shim |
| OPS-3 | hub-generate-turn:route |
| OPS-4 | supervision-and-ops:start-in-container |
| OPS-5 | supervision-and-ops:restart-mcp-alone |

Scenario shape:

```gherkin
  @trace(dispatch-under-policy:refuse-by-policy)
  Scenario: FR-SUB-9: an explicit deny beats an allow
    Given a Policy that allows resource.* and denies resource.net
    When a call to resource.net ping is dispatched under that Policy
    Then the call is refused as explicit_deny
    And no adapter is invoked
```

- [ ] **Step 1: Write the four substrate-side files** (tool-substrate 12, performers 6, introspection 6, turns 7 scenarios). Feature line names the PRD subsystem; one-paragraph description; `Background:` only where every scenario shares it.

- [ ] **Step 2: Parse check**

```bash
for f in arch/features/*.feature; do tclsh <<T
source spec-validator/lib/gherkin.tcl
set g [::sv::gherkin::parse $f]
puts "$f [llength [dict get $g scenarios]] scenarios [llength [::sv::gherkin::all_traces $g]] traces"
T
done; grep -l "Outline" arch/features/*.feature
```

Expected: counts as above, every scenario traced, `grep` prints nothing.

- [ ] **Step 3: Commit** `arch: acceptance scenarios for tool substrate, performers, introspection, turns`.

- [ ] **Step 4: Write the other four** (coordination 5, agents 6, events 6, operations 5). At least one scenario carries a two-reference `@trace` (Review Focus 3).

- [ ] **Step 5: Parse check again**, then commit `arch: acceptance scenarios for coordination, agents, events, operations`.

### Task 9: `make spec` green

**Files:**

- Modify: `arch/features/*.feature` (extra scenarios), possibly `arch/action-models/*.cpn.tcl` (no renames)

- [ ] **Step 1: Run it**

Run: `make spec; echo exit=$?`
Expected: manifest, parse, consistency ok; coverage fails naming `tool-discovery-and-registration:renew`, `agent-orchestration-loop:continue`, `agent-orchestration-loop:finish`, and any other transition the trace table missed.

- [ ] **Step 2: Add one scenario per uncovered transition**, written from the PRD sentence the transition's label quotes (renew: FR-SUB-4 lease and "no separate heartbeat"; continue and finish: FR-AGENT-1 loop text). Title them `<net>: <outcome>` since no FR number applies.

- [ ] **Step 3: Break one trace on purpose** (edit a `@trace` to a misspelled transition), run `make spec`, expect consistency failure naming the feature, scenario and transition (Review Focus 5). Restore it.

- [ ] **Step 4: Run green**

Run: `make spec; echo exit=$?`
Expected: four passes ok, `exit=0`. Record the informational list of YANG nodes no place references in the ledger; `types` typedefs and the `statement`/`space` groupings are expected there only if a net does not use them, which Task 7 makes unlikely.

- [ ] **Step 5: Commit** `arch: full transition coverage; make spec green`.

### Task 10: PRD indexes, release rows, checks

**Files:**

- Modify: `arch/prd.md` (Data Models, Action Models, Release Plan)
- Modify: `test/tcl/mdlint_test.tcl` (`prd-models`, `prd-acceptance`)

- [ ] **Step 1: Rewrite `prd-models` test first (red).** New assertions: Data Models section has exactly eleven bullets `- **<Aggregate>** Owner: FR-X-n. File: \`arch/data-models/<file>.yang\`` for the ten aggregates plus Types (Owner line "PRD Vocabulary"), each file exists; Action Models section has exactly eight bullets `- **<net>** <label sentence> File: \`arch/action-models/<net>.cpn.tcl\``, each file exists and is a manifest `cpn` key; no fenced block remains in either section. Keep the `$::dm_aggregates` and `$::am_flows` lists, extended to eleven and eight.

- [ ] **Step 2: Widen `prd-acceptance`** at the path-prefix line to accept `arch/*` too. Add: three rows named `Data models`, `Action models`, `Acceptance scenarios` exist with status `Done` and Verified against `arch/spec-manifest.tcl`.

- [ ] **Step 3: Run red**

Run: `tclsh test/tcl/mdlint_test.tcl 2>&1 | grep -E "prd-models|prd-acceptance|Failed"`
Expected: both fail.

- [ ] **Step 4: Edit the PRD.** Replace the Data Models intro sentence and sketches with the index; replace the Action Models intro ("Guards, initial markings, and priorities are omitted; project 2 adds them") and fences with the index, intro saying eight flows live under `arch/action-models/` and are checked by `make spec`. Add the three Release Plan rows with Source `docs/superpowers/specs/2026-11-26-spec-stack-design.md`. The drift HTML comments go; their text now lives in the YANG descriptions (confirm with `grep -c "Two blast_radius" arch/data-models/llmagent-ad.yang`).

- [ ] **Step 5: Run green**

Run: `make test-tcl && make lint-md; echo exit=$?`
Expected: all suites pass, lint clean, `exit=0`.

- [ ] **Step 6: Commit** `docs: PRD model sections index the arch files; release rows for the spec stack`.

### Task 11: Verification

- [ ] **Step 1:** `make spec && make test-tcl && make lint-md; echo exit=$?` → `exit=0`.
- [ ] **Step 2:** every net through ex_cpn (Task 6 loop) → eight `ok` lines.
- [ ] **Step 3:** every module through ex_yang (Task 3 hand check) → eleven `:ok`.
- [ ] **Step 4:** `mix test > _build/mix-test.log 2>&1; grep -a "Result:" _build/mix-test.log` → `699/708`, and `grep -a -oE "test/llmagent/[a-z_/]+\.exs" _build/mix-test.log | sort -u` lists only the two anemos files.
- [ ] **Step 5:** `git status --short` empty; `git log --oneline main..HEAD` shows the task commits.
