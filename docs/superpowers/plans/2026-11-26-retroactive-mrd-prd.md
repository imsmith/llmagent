# Retroactive MRD and PRD Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Write `arch/mrd.md` and `arch/prd.md` for llmagent from the vault and the repo's design specs, fix the ubiquitous language, and record code-versus-PRD drift in `ISSUES.md`.

**Architecture:** Two Markdown documents following the `comn` skeletons, built in the order sources → vocabulary → MRD → PRD sections → drift pass. Every task's "test" is a mechanical check: a Tcl Markdown linter for the house rules and `grep`-level structural assertions on the documents. No code under `lib/` changes.

**Tech Stack:** Markdown, Tcl 8.6 (`tclsh`) for the checker, `make`.

**Spec:** `docs/superpowers/specs/2026-11-26-retroactive-mrd-prd-design.md`

## Global Constraints

- Markdown lint-clean: every fence has a language tag (MD040), blank line around every fence (MD031) and every list (MD032), no duplicate headings in one file (MD024). No unicode box-drawing.
- No YAML or JSON anywhere, including front matter. Documents start with `# Title`.
- Files: `arch/mrd.md`, `arch/prd.md`. No other new files under `arch/`.
- MRD skeleton, in order: Product Concept, Market Problem, Target Market, Product Requirements, Differentiation, Success Metrics, Release Plan, Sources.
- PRD skeleton, in order: Executive Summary, Vocabulary, Product Goals, Functional Requirements, Non-Functional Requirements, Data Models, Action Models, Acceptance Criteria, Open Questions, Release Plan, Sources.
- Requirement ids are `FR-<subsystem>-<n>`, subsystem codes fixed in Task 4.
- Dialogue rule: in ghost notes and the two `arch/` transcripts, only Ian's turns are source. Model replies are cited as "elaboration, not rejected" and never attributed to Ian.
- Vault root for citations: `~/Documents/remote.vault.001/src/`. Cite vault-relative paths.
- Words not used in either document except in the "words we do not use" list: *assistant*, *copilot*, *prompt engineering*, *agentic*.
- No edits to `lib/`, `test/`, `README.md`, `docs/TRYIT.md`, or `arch/Remaining gaps, roughly ordered by impact.md`.
- Commit after every task on the current branch. No history rewriting.

## Review Focus

Failure modes the spec implies but no single document check would catch, most likely first. Each has its pinning check in the named task.

1. A model reply in a ghost note is quoted as Ian's requirement. Task 1 requires each extract line to carry a `speaker:` field, and Task 3 forbids `speaker: model` lines in the MRD's Requirements section.
2. An action model sketch types a place against an aggregate the Data Models section never defines. Task 5's check cross-references every `-type` against the Data Models headings.
3. An acceptance criterion exists for no requirement, or a requirement has no criterion. Task 6's check requires every `FR-` id to appear in the Acceptance Criteria section and every id cited there to exist.
4. A drift entry names an `FR-` id that does not exist, or refiles an issue already marked Fixed. Task 7's check verifies ids against `arch/prd.md` and compares titles against existing `**Fixed:**` entries.
5. A release plan row repeats the gaps table's stale status. Task 6 requires a `Verified against:` column naming a file under `lib/` or a spec for every row.

---

### Task 0: Markdown checker

**Files:**

- Create: `scripts/mdlint.tcl`
- Create: `test/tcl/mdlint_test.tcl`
- Modify: `Makefile` (add `lint-md` target; add it to `test-tcl`)

**Interfaces:**

- Produces: `tclsh scripts/mdlint.tcl <file>...` exits 0 when clean, 1 otherwise, printing `<file>:<line>: <RULE> <message>` per violation. Rules: MD040, MD031, MD032, MD024, plus `FRONTMATTER` (file begins with `---`) and `BOXDRAW` (any character in the U+2500 to U+257F block).

- [ ] **Step 1: Write the failing test**

`test/tcl/mdlint_test.tcl`, tcltest style matching `test/tcl/bin_watch_test.tcl`. Fixtures are written to a temp dir inside the test. Six cases, one per rule, each a minimal file with exactly one violation, asserting exit code 1 and that the output contains the rule name. One clean case: a file with a titled heading, a list surrounded by blank lines, and a ` ```bash ` fence surrounded by blank lines, asserting exit 0 and empty output.

- [ ] **Step 2: Run to verify it fails**

Run: `tclsh test/tcl/mdlint_test.tcl`
Expected: all cases fail with "couldn't read file scripts/mdlint.tcl".

- [ ] **Step 3: Implement `scripts/mdlint.tcl`**

Line-oriented single pass. Track fence state on lines matching `^\s*(```|~~~)`. MD040: opening fence with nothing after the backticks. MD031: a fence line whose previous or next line is non-blank (outside-the-fence side only). MD032: a list line (`^\s*([-*+]|\d+\.)\s`) whose previous line is non-blank and not a list line, or whose next line is non-blank and not a list line or a continuation (indented by two or more spaces). MD024: identical heading text seen twice, compared after trimming. Skip MD032 and heading checks inside fences. ponytail: no nested-list awareness; upgrade if a false positive appears.

- [ ] **Step 4: Run test to verify it passes**

Run: `tclsh test/tcl/mdlint_test.tcl`
Expected: `Total 7 Passed 7`.

- [ ] **Step 5: Wire the Makefile**

Add `lint-md:` running `tclsh scripts/mdlint.tcl arch/mrd.md arch/prd.md ISSUES.md docs/superpowers/specs/2026-11-26-retroactive-mrd-prd-design.md` and append `tclsh test/tcl/mdlint_test.tcl` to `test-tcl`. Run `make test-tcl`; expected: all three Tcl suites pass. `make lint-md` fails for now because `arch/mrd.md` does not exist; that is expected and is not fixed here.

- [ ] **Step 6: Commit**

```bash
git add scripts/mdlint.tcl test/tcl/mdlint_test.tcl Makefile
git commit -m "tooling: mdlint.tcl for the four house markdown rules"
```

---

### Task 1: Source extract

**Files:**

- Create: `docs/superpowers/plans/2026-11-26-mrd-prd-source-extract.md`

**Interfaces:**

- Produces: one Markdown file of extract blocks. Each block is exactly:

```text
### <short claim in Ian's words, ≤ 12 words>

- source: <vault-relative or repo-relative path>
- date: YYYY-MM-DD
- speaker: ian | model
- supplies: mrd-concept | mrd-problem | mrd-market | mrd-requirements | mrd-differentiation | mrd-metrics | prd-vocabulary | prd-fr | prd-nfr | prd-open

> <verbatim quote, ≤ 60 words>
```

Later tasks cite by the `###` claim text.

- [ ] **Step 1: Write the check**

Append to `test/tcl/mdlint_test.tcl` a case `source-extract-shape` that reads the extract file and asserts: at least 25 blocks; every block has all four fields; every `source:` path exists on disk after expanding the vault root; every `speaker:` is `ian` or `model`; at least 15 blocks are `speaker: ian`. Skipped (not failed) if the extract file is absent, so Task 0's suite still passes on its own.

- [ ] **Step 2: Run to verify it fails**

Run: `tclsh test/tcl/mdlint_test.tcl`
Expected: `source-extract-shape` skipped. Create an empty extract file and rerun; expected: FAIL on block count.

- [ ] **Step 3: Read every source and write the extract**

Sources are the two tables in the spec's Sources section. For each ghost note, read only `[!QUESTION]` blocks and Ian's turns for `speaker: ian`; take at most two `speaker: model` blocks per note, and only where Ian's next turn accepts the point. For the orchestration essay, Ian's §4 and §7 turns are mandatory blocks. For each design spec, extract the Intent or first section as one `speaker: ian` block (specs are Ian-approved documents). Minimum coverage: at least one block per `supplies:` value.

- [ ] **Step 4: Run check and lint**

Run: `tclsh test/tcl/mdlint_test.tcl && tclsh scripts/mdlint.tcl docs/superpowers/plans/2026-11-26-mrd-prd-source-extract.md`
Expected: all pass, exit 0.

- [ ] **Step 5: Commit**

```bash
git add docs/superpowers/plans/2026-11-26-mrd-prd-source-extract.md test/tcl/mdlint_test.tcl
git commit -m "docs: source extract for the retroactive MRD and PRD"
```

---

### Task 2: PRD skeleton and Vocabulary

**Files:**

- Create: `arch/prd.md`

**Interfaces:**

- Produces: `arch/prd.md` with all eleven `##` headings in Global Constraints order, each body `_Pending._` except Vocabulary. Vocabulary is a bulleted list, one term per bullet, `**Term**: definition.`, followed by `### Words we do not use`, a four-bullet list.

- [ ] **Step 1: Write the check**

Add case `prd-skeleton` to the test suite (skipped if `arch/prd.md` absent): the eleven `##` headings appear in exactly the stated order; the Vocabulary section contains a bold term for each of the 20 terms listed in the spec's Ubiquitous language section (Job through Hub); the four forbidden words appear nowhere in the file outside the `### Words we do not use` section, case-insensitive.

- [ ] **Step 2: Run to verify it fails**

Run: `tclsh test/tcl/mdlint_test.tcl`
Expected: skipped. Create `arch/prd.md` containing only `# llmagent Product Requirements Document`; rerun; expected FAIL on headings.

- [ ] **Step 3: Write the skeleton and Vocabulary**

Copy the 20 definitions from the spec verbatim, including the Plan and Kind text as amended. Add terms the extract needs, never renaming an existing one; each addition cites its extract block claim in a trailing parenthetical. "Words we do not use": one bullet each for *assistant* (say *client* or *performer*), *copilot* (say *client*), *prompt engineering* (say *turn construction*), *agentic* (say *orchestrated*, or name the component).

- [ ] **Step 4: Collision check**

Run: `grep -rn -i -w "agent" docs/superpowers/specs/*.md | grep -i -v "LLMAgent\|Tools.Agent\|agent orchestration\|sub-agent\|subagent" | wc -l` and read the hits. Any spec usage of a Vocabulary term with a different meaning gets one line in the PRD's Open Questions section as `Term collision: <term> in <spec>`. Record the count in the commit message.

- [ ] **Step 5: Run check and lint**

Run: `tclsh test/tcl/mdlint_test.tcl && tclsh scripts/mdlint.tcl arch/prd.md`
Expected: pass, exit 0.

- [ ] **Step 6: Commit**

```bash
git add arch/prd.md test/tcl/mdlint_test.tcl
git commit -m "docs: PRD skeleton and vocabulary"
```

---

### Task 3: MRD

**Files:**

- Create: `arch/mrd.md`

**Interfaces:**

- Consumes: extract blocks (Task 1), Vocabulary (Task 2).
- Produces: `arch/mrd.md`, eight `##` sections in Global Constraints order, Sources as a table with columns Claim, Source, Date, Speaker.

- [ ] **Step 1: Write the check**

Add case `mrd-shape` (skipped if absent): eight headings in order; Sources table has at least 12 rows; every row's Source path exists; no row in the Sources table with Speaker `model` is cited from the Product Requirements section (cross-check by Claim text appearing in that section); Target Market section contains the numbers `100` and `10000` or `10,000`; Differentiation contains a `### What llmagent is not` subheading.

- [ ] **Step 2: Run to verify it fails**

Run: `tclsh test/tcl/mdlint_test.tcl`
Expected: skipped; after creating a title-only `arch/mrd.md`, FAIL on headings.

- [ ] **Step 3: Write the MRD**

Section content is fixed by the spec's "MRD contents" subsection; write each from the extract blocks whose `supplies:` matches. Each claim ends with a bracketed Claim reference `[Software factory, 2026-01-02]` that matches a Sources row. Product Requirements are market needs, one per bullet, no module names. Success Metrics are the three in the spec, measurable as written. Release Plan is three hub sub-projects plus the open gaps rows, with sub-projects 2 and 3 marked `(agento)`.

- [ ] **Step 4: Run check and lint**

Run: `tclsh test/tcl/mdlint_test.tcl && tclsh scripts/mdlint.tcl arch/mrd.md`
Expected: pass, exit 0.

- [ ] **Step 5: Commit**

```bash
git add arch/mrd.md test/tcl/mdlint_test.tcl
git commit -m "docs: market requirements document"
```

---

### Task 4: PRD Executive Summary, Goals, Functional and Non-Functional Requirements

**Files:**

- Modify: `arch/prd.md` (replace `_Pending._` in four sections)

**Interfaces:**

- Produces: subsystem codes, fixed here and used by Tasks 5 through 7:

| Code | Subsystem |
| --- | --- |
| SUB | Tool substrate |
| PERF | Performers |
| INTRO | Introspection |
| TURN | Turn and codecs |
| COORD | Coordination |
| AGENT | Agents |
| EVENT | Events |
| OPS | Operational |

Requirement ids are `FR-<CODE>-<n>`, `n` from 1 per subsystem, each on its own bullet as `- **FR-SUB-1** <one sentence>.` Non-functional requirements are `NFR-<n>` under the `comn` headings Performance, Reliability, Maintainability, Observability, Security.

- [ ] **Step 1: Write the check**

Add case `prd-requirements` (skipped while the Functional Requirements section still reads `_Pending._`): eight `### ` subheadings under Functional Requirements, one per code, in table order; every `FR-` id matches `^FR-(SUB|PERF|INTRO|TURN|COORD|AGENT|EVENT|OPS)-[0-9]+$`; ids are unique; numbering within a subsystem is contiguous from 1; at least 3 FRs per subsystem; no FR sentence contains a backtick (no module names); Non-Functional Requirements has the five subheadings and at least one `NFR-` id each.

- [ ] **Step 2: Run to verify it fails**

Run: `tclsh test/tcl/mdlint_test.tcl`
Expected: skipped. Replace the placeholder with the eight subheadings and no bullets; rerun; FAIL on the 3-per-subsystem floor.

- [ ] **Step 3: Write the four sections**

Executive Summary: three paragraphs, from `mrd-concept` blocks and the hub design Intent. Product Goals: five to eight bullets. Functional Requirements: one sentence per FR in Vocabulary terms, derived from the spec listed for that subsystem in the spec's PRD sources table; AGENT is written from the 2026-04-11 spec as designed. Non-Functional Requirements: from `prd-nfr` blocks plus the hub design's Risks section.

- [ ] **Step 4: Run check and lint**

Run: `tclsh test/tcl/mdlint_test.tcl && tclsh scripts/mdlint.tcl arch/prd.md`
Expected: pass.

- [ ] **Step 5: Commit**

```bash
git add arch/prd.md test/tcl/mdlint_test.tcl
git commit -m "docs: PRD requirements"
```

---

### Task 5: PRD Data Models and Action Models

**Files:**

- Modify: `arch/prd.md` (two sections)

**Interfaces:**

- Produces: Data Models as `### <Aggregate>` subheadings, each with an `Owner: FR-<CODE>` line and one ` ```text ` fence in the `comn` pseudo-YANG list form. Aggregates: Ad, Policy, Turn, Event, Tuple, AgentState. Action Models as `### <flow>` subheadings, each with one ` ```tcl ` fence in `cpn-spec 1.0` form: `cpn-spec 1.0`, `place <name> -type llmagent:<Aggregate>`, `transition <name> { in {...} out {...} label "..." }`. Flows: dispatch-under-policy, hub-generate-turn, tool-discovery-and-registration, agent-orchestration-loop, tuple-space-handoff.

- [ ] **Step 1: Write the check**

Add case `prd-models` (skipped while either section is `_Pending._`): six Data Model subheadings exactly as named; each has an `Owner:` line whose id exists in the file; five Action Model subheadings exactly as named; every ` -type llmagent:<X>` in the Action Models section names one of the six aggregates; every fence in Action Models begins with `cpn-spec 1.0`; every transition has a `label`.

- [ ] **Step 2: Run to verify it fails**

Run: `tclsh test/tcl/mdlint_test.tcl`
Expected: skipped, then FAIL after inserting the subheadings with empty fences.

- [ ] **Step 3: Write the sketches**

Fields for each aggregate come from the owning spec, not from `lib/` struct definitions; where they differ, the spec wins and the difference is noted for Task 7 in a `<!-- drift: ... -->` HTML comment immediately under the fence. Action model places and transitions come from the spec's described flow; `in`/`out` arcs reference places only, guards omitted. ponytail: no `init` statements, no priorities; project 2 adds them.

- [ ] **Step 4: Run check and lint**

Run: `tclsh test/tcl/mdlint_test.tcl && tclsh scripts/mdlint.tcl arch/prd.md`
Expected: pass.

- [ ] **Step 5: Commit**

```bash
git add arch/prd.md test/tcl/mdlint_test.tcl
git commit -m "docs: PRD data and action model sketches"
```

---

### Task 6: PRD Acceptance Criteria, Open Questions, Release Plan, Sources

**Files:**

- Modify: `arch/prd.md` (four sections)

**Interfaces:**

- Produces: Acceptance Criteria as `### <Subsystem>` subheadings, each a checkbox list, each line `- [ ] **FR-<CODE>-<n>** Given ..., when ..., then ...`. Open Questions as a numbered list, entry 1 the orchestration essay's critique of the AGENT design. Release Plan as a table with columns Item, Source, Status, Verified against. Sources as in the MRD, plus a line stating the Vocabulary definitions are the design doc's own, approved 2026-11-26.

- [ ] **Step 1: Write the check**

Add case `prd-acceptance` (skipped while Acceptance Criteria is `_Pending._`): every `FR-` id defined in Functional Requirements appears at least once in Acceptance Criteria; every id in Acceptance Criteria is defined; every criterion line contains `Given`, `when`, and `then`; Open Questions entry 1 contains `2026-05-19`; every Release Plan row's `Verified against` cell names a path that exists under `lib/`, `docs/superpowers/specs/`, or is `agento`; the Sources section contains `approved` and `2026-11-26`.

- [ ] **Step 2: Run to verify it fails**

Run: `tclsh test/tcl/mdlint_test.tcl`
Expected: skipped, then FAIL on coverage after inserting one criterion.

- [ ] **Step 3: Write the four sections**

Acceptance criteria: at least one per FR, in Vocabulary terms. Open Questions: the essay critique first, then any `Term collision` lines from Task 2, then the hub design's Risks that remain open. Release Plan: every row of the gaps table re-verified by opening the named file; status is one of Done, Open, Partial, agento. Sources: the PRD sources table from the spec, in the MRD's four-column form.

- [ ] **Step 4: Run check and lint**

Run: `tclsh test/tcl/mdlint_test.tcl && make lint-md`
Expected: pass, exit 0.

- [ ] **Step 5: Commit**

```bash
git add arch/prd.md test/tcl/mdlint_test.tcl
git commit -m "docs: PRD acceptance criteria, open questions, release plan"
```

---

### Task 7: Drift pass

**Files:**

- Modify: `ISSUES.md` (append entries)

**Interfaces:**

- Consumes: `arch/prd.md` FR ids; the `<!-- drift: -->` comments from Task 5.
- Produces: ISSUES.md entries in the existing format, each with a `**PRD:** FR-<CODE>-<n>` line directly under `**Filed:** 2026-11-26`.

- [ ] **Step 1: Write the check**

Add case `issues-drift` (skipped if no entry contains `**PRD:**`): every `**PRD:**` id exists in `arch/prd.md`; every entry with `**PRD:**` also has `### Symptom`, `### Why it matters`, `### What should change`; no entry filed 2026-11-26 shares its `## ` title with an entry that has a `**Fixed:**` line; the AGENT subsystem's loop shape is not filed (no 2026-11-26 entry cites `FR-AGENT-` with the word `orchestrator` in its Symptom).

- [ ] **Step 2: Run to verify it fails**

Run: `tclsh test/tcl/mdlint_test.tcl`
Expected: skipped. Append one entry citing `FR-SUB-999`; rerun; FAIL on unknown id. Remove it.

- [ ] **Step 3: Walk lib and test against the PRD**

One pass, subsystem by subsystem, reading each module named in the owning spec. For each disagreement with an FR or a Data Model sketch: one entry. Expected finds per the spec: two `blast_radius` shapes (already filed; add the `**PRD:**` line to the existing entry rather than a new one), `Tools.Agent` ad/perform mismatch (same), legacy `LLMAgent.Tools` registry coexisting with the substrate (new), plus whatever the Task 5 drift comments recorded. Check every candidate title against existing `**Fixed:**` entries before writing.

- [ ] **Step 4: Run check and lint**

Run: `tclsh test/tcl/mdlint_test.tcl && make lint-md`
Expected: pass.

- [ ] **Step 5: Commit**

```bash
git add ISSUES.md test/tcl/mdlint_test.tcl
git commit -m "docs: record PRD drift in ISSUES.md"
```

---

### Task 8: Full verification

**Files:** none new.

- [ ] **Step 1: Run everything**

Run: `make test-tcl && make lint-md && mix test > _build/mix-test.log 2>&1; tail -5 _build/mix-test.log`
Expected: Tcl suites pass, lint exits 0, `mix test` reports the same failures as before this branch (the three known flaky tests at most) and no new ones, since `lib/` is untouched.

- [ ] **Step 2: Confirm scope**

Run: `git diff --stat main...HEAD -- lib test/*.exs README.md docs/TRYIT.md "arch/Remaining gaps, roughly ordered by impact.md"`
Expected: empty output.

- [ ] **Step 3: Final commit if anything is uncommitted**

Run: `git status --short`
Expected: empty.
