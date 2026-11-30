# Diagram Refresh Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Refresh the eight as-built LikeC4 diagrams to the current code, add one as-specified diagram in PRD vocabulary, and make the Tcl spec-validator parse and semantically check both.

**Architecture:** `spec-validator/lib/likec4.tcl` learns the assignment dialect, `extend` scopes, views, and workspace-wide kinds, and gains a `check` proc that `bin/sv` runs in the parse pass. The diagrams are then written against that checker, with a Tcl test that fails whenever a module under `lib/` is absent from the as-builts.

**Tech Stack:** Tcl 8.6 (tcltest), LikeC4 DSL, Markdown. No Node, no Python.

**Spec:** `docs/superpowers/specs/2026-11-26-diagram-refresh-design.md`

## Global Constraints

- No Node or Python toolchain anywhere, host or distrobox. The Tcl validator is the LikeC4 checker.
- As-built files keep the `name = kind {` form, single quotes, `-[kind]->` relations, code names, and every module written as its full name (`LLMAgent.Turn.Fold`).
- The as-specified file uses the kind-first form, PRD vocabulary, `_spec` suffix on every top-level name, and every relationship label ends with `(FR-...)`.
- No view uses bare `include *`; every view lists its elements.
- Only `context-llmagent-as-built.c4` has a `specification {}` block.
- Manifest keys are file stems.
- `mix test` is never run here; `make test-tcl`, `make spec`, `make lint-md` are the checks.
- Markdown lint-clean (MD040, MD031, MD032, MD024).
- Never delete an existing diagram element without recording why in the ledger `.superpowers/sdd/2026-11-29-diagram-refresh/progress.md`.

## Review Focus

1. A relationship written inside `extend llmagent.tuple_space { a -> b }` must resolve `a` relative to that scope, not as a top-level name. Test in Task 2 (`check-resolves-scoped-ends`).
2. A description containing the word `model` or a `{` must not be mistaken for the model block or an element. Test in Task 1 (`parse-ignores-model-in-prose`).
3. A relationship with no label (`a -> b`) must parse, not be dropped. Test in Task 1 (`parse-unlabelled-relationship`).
4. The deployment file has no `model {}`; `check` must not report its zero elements or its `instanceOf` lines as errors. Test in Task 2 (`check-skips-deployment-file`).
5. A module renamed in code but still named in a diagram passes the guard silently; the guard catches absence only. Noted in the PRD Diagrams section, not tested.

---

### Task 1: Parser accepts both dialects, scopes, views, workspace kinds

**Files:**

- Modify: `spec-validator/lib/likec4.tcl`
- Modify: `spec-validator/bin/sv:78-83` (`load_specs`)
- Create: `spec-validator/tests/fixtures/assignment.likec4`
- Modify: `spec-validator/tests/likec4_test.tcl`

**Interfaces:**

- Produces: `::sv::likec4::kinds_in filepath` → dict `{element {..} relationship {..} deploymentNode {..}}` found line by line, no brace matching.
- Produces: `::sv::likec4::parse filepath {kinds {}}` → dict with `elements` (list of dicts `kind name fqn title parent file`), `elements_by_name` (keyed by fqn), `relationships` (dicts `source target label kind scope file`), `views` (dicts `name of includes file`), `kinds_used` (dict `element {..} relationship {..}`). `kinds` is the `element` list from the union of `kinds_in` over the workspace; it is unioned with the file's own.
- Produces: an `extend X {` line enters scope `X` without declaring an element.

- [ ] **Step 1: Write the assignment fixture**

`spec-validator/tests/fixtures/assignment.likec4`: the same elements and relationship as `valid.likec4` in the other dialect, plus the cases the as-builts use. Exact content:

```text
// spec-validator/tests/fixtures/assignment.likec4
specification {
  element system {
    style {
      shape rectangle
    }
  }
  element container
  element component
  relationship ipc
}

model {
  sentinel_integration = system {
    title 'Sentinel Integration'
    description 'A model of the model.'

    auth_shim = container {
      title 'Auth Shim'

      proxy = component {
        title 'Function App Proxy'
      }
    }

    ccf = container {
      title 'CCF Connector'

      poller = component {
        title 'RestApiPoller'
      }
      dcr = component {
        title 'Data Collection Rule'
      }
    }

    auth_shim -[ipc]-> ccf 'sends data'
  }

  sentinel_integration.ccf -> sentinel_integration.auth_shim
}

views {
  view ctx {
    include sentinel_integration, sentinel_integration.auth_shim
  }
  view shim of sentinel_integration.auth_shim {
    include *
  }
}
```

- [ ] **Step 2: Write the failing tests**

Append to `spec-validator/tests/likec4_test.tcl` before `cleanupTests`:

```tcl
set fx [file join [file dirname [info script]] fixtures]

test likec4-kinds-in "kinds found despite nested style braces" -body {
    set k [::sv::likec4::kinds_in [file join $fx assignment.likec4]]
    list [lsort [dict get $k element]] [dict get $k relationship]
} -result {{component container system} ipc}

test likec4-assignment-elements "assignment dialect yields the same six elements" -body {
    llength [dict get [::sv::likec4::parse [file join $fx assignment.likec4]] elements]
} -result 6

test likec4-assignment-fqn "elements are keyed by fqn" -body {
    set e [dict get [::sv::likec4::parse [file join $fx assignment.likec4]] elements_by_name]
    list [dict exists $e sentinel_integration.auth_shim.proxy] [dict get [dict get $e sentinel_integration.auth_shim] parent]
} -result {1 sentinel_integration}

test likec4-assignment-title "single-quoted titles" -body {
    dict get [dict get [dict get [::sv::likec4::parse [file join $fx assignment.likec4]] elements_by_name] sentinel_integration] title
} -result "Sentinel Integration"

test likec4-parse-ignores-model-in-prose "description containing 'model' does not open a model block" -body {
    llength [dict get [::sv::likec4::parse [file join $fx assignment.likec4]] elements]
} -result 6

test likec4-parse-unlabelled-relationship "two relationships, one kinded and scoped, one bare" -body {
    set rels [dict get [::sv::likec4::parse [file join $fx assignment.likec4]] relationships]
    set r0 [lindex $rels 0]; set r1 [lindex $rels 1]
    list [llength $rels] [dict get $r0 kind] [dict get $r0 scope] [dict get $r0 label] [dict get $r1 kind] [dict get $r1 label]
} -result {2 ipc sentinel_integration {sends data} {} {}}

test likec4-parse-views "views with of and include lists" -body {
    set v [dict get [::sv::likec4::parse [file join $fx assignment.likec4]] views]
    list [llength $v] [dict get [lindex $v 0] includes] [dict get [lindex $v 1] of] [dict get [lindex $v 1] includes]
} -result {2 {sentinel_integration sentinel_integration.auth_shim} sentinel_integration.auth_shim *}

test likec4-parse-with-passed-kinds "a file without specification parses when kinds are passed" -body {
    set tmp [file join [::tcltest::temporaryDirectory] nospec.likec4]
    set fd [open $tmp w]
    puts $fd "model {\n  extend sentinel_integration {\n    extra = container {\n      title 'Extra'\n    }\n  }\n}"
    close $fd
    set p [::sv::likec4::parse $tmp {system container component}]
    list [llength [dict get $p elements]] [dict get [lindex [dict get $p elements] 0] fqn]
} -result {1 sentinel_integration.extra}
```

- [ ] **Step 3: Run the tests to verify they fail**

Run: `tclsh spec-validator/tests/likec4_test.tcl`
Expected: the seven existing tests pass; the eight new ones fail (`invalid command name "::sv::likec4::kinds_in"`, counts of 0, missing keys).

- [ ] **Step 4: Implement `kinds_in` and the new `parse` in `spec-validator/lib/likec4.tcl`**

`kinds_in`: for each line, `regexp {^\s*(element|relationship|deploymentNode)\s+(\w+)}`.

`parse filepath {kinds {}}`: known element kinds = `kinds` ∪ the file's `kinds_in` elements. Locate blocks by line: a line matching `^\s*model\s*\{` opens the model block, `^\s*views\s*\{` the views block; brace-match from there. In `parse_elements`, per trimmed line, in this order:

1. `^extend\s+(\S+)\s*\{` → brace-match the body, recurse with parent = that name.
2. `^(\S+)\s+-(?:\[(\w+)\])?->\s+(\S+)(?:\s+(["'])(.*?)\4)?\s*$` → relationship; `kind` is the bracket word or `""`; `scope` is the current parent.
3. `^(\w+)\s*=\s*(\w+)\s*\{` with the second word a known kind, or `^(\w+)\s+(\w+)\s*\{` with the first word a known kind → element; `fqn` is `parent.name` or `name` at top level; title from `^title\s+(["'])(.*?)\1`.

Views block: `^(?:deployment\s+)?view\s+(\w+)(?:\s+of\s+(\S+))?\s*\{` opens a view; inside it `^include\s+(.*)$` splits on commas and trims into `includes`.

`kinds_used`: element kinds and non-empty relationship kinds seen.

- [ ] **Step 5: Pass workspace kinds from `bin/sv`**

In `load_specs`, before the likec4 loop: union `[dict get [::sv::likec4::kinds_in $fullpath] element]` over every existing manifest likec4 file into `likec4_kinds`; then call `::sv::likec4::parse $fullpath $likec4_kinds`.

- [ ] **Step 6: Run the tests to verify they pass**

Run: `tclsh spec-validator/tests/likec4_test.tcl` and `tclsh test/tcl/spec_validator_suite.tcl`
Expected: all pass; suite prints no failures and exits 0.

- [ ] **Step 7: Commit**

```bash
git add spec-validator/lib/likec4.tcl spec-validator/bin/sv spec-validator/tests/fixtures/assignment.likec4 spec-validator/tests/likec4_test.tcl
git commit -m "spec-validator: LikeC4 parser reads both element forms, extend scopes, views and workspace kinds"
```

---

### Task 2: Semantic checks

**Files:**

- Modify: `spec-validator/lib/likec4.tcl`
- Modify: `spec-validator/bin/sv:153-168` (parse pass)
- Create: `spec-validator/tests/fixtures/broken-kind.likec4`, `broken-dup.likec4`, `broken-rel.likec4`, `broken-view.likec4`, `scoped.likec4`, `deploy.likec4`
- Modify: `spec-validator/tests/likec4_test.tcl`

**Interfaces:**

- Consumes: `parse` and `kinds_in` from Task 1.
- Produces: `::sv::likec4::check diags declared` → list of error strings, empty when clean. `diags` is the `likec4_diags` dict from `load_specs` (manifest key → parse result); `declared` is the union `kinds_in` dict over the workspace.

Error strings, exactly:

- `undeclared element kind 'K' at FQN (FILE)`
- `undeclared relationship kind 'K' (FILE)`
- `duplicate top-level element 'NAME' (FILE1, FILE2)`
- `relationship end 'X' does not resolve (FILE)`
- `view V: 'X' does not resolve (FILE)`

Resolution of a name `X` in scope `S`: `X` is an fqn in the workspace, or `S.X` is, or the same with `S` shortened one segment at a time, or `X` is `*`.

- [ ] **Step 1: Write the fixtures**

Each broken fixture is `assignment.likec4` minus its `specification {}` with exactly one fault. `broken-kind.likec4`: `ccf = silo {`. `broken-dup.likec4`: a second top-level `sentinel_integration = system { }`. `broken-rel.likec4`: `auth_shim -[ipc]-> nowhere 'x'`. `broken-view.likec4`: `include sentinel_integration.ghost`. `scoped.likec4`: `model { extend sentinel_integration.ccf { poller -> dcr } }`. `deploy.likec4`: a `deployment { h = host 'H' { instanceOf sentinel_integration } }` block and a `views { deployment view d { include * } }` block, no model.

- [ ] **Step 2: Write the failing tests**

```tcl
proc load_ws {args} {
    set diags [dict create]; set decl [dict create element {} relationship {} deploymentNode {}]
    foreach f [list assignment.likec4 {*}$args] {
        set p [file join $::fx $f]
        dict for {k v} [::sv::likec4::kinds_in $p] { dict set decl $k [lsort -unique [concat [dict get $decl $k] $v]] }
    }
    foreach f [list assignment.likec4 {*}$args] {
        dict set diags [file rootname $f] [::sv::likec4::parse [file join $::fx $f] [dict get $decl element]]
    }
    return [list $diags $decl]
}

test check-clean "assignment fixture passes every check" -body {
    ::sv::likec4::check {*}[load_ws]
} -result {}

test check-undeclared-kind "undeclared element kind" -body {
    ::sv::likec4::check {*}[load_ws broken-kind.likec4]
} -match glob -result {*undeclared element kind 'silo'*}

test check-duplicate-top-level "duplicate top-level element" -body {
    ::sv::likec4::check {*}[load_ws broken-dup.likec4]
} -match glob -result {*duplicate top-level element 'sentinel_integration'*}

test check-dangling-relationship "dangling relationship end" -body {
    ::sv::likec4::check {*}[load_ws broken-rel.likec4]
} -match glob -result {*relationship end 'nowhere' does not resolve*}

test check-dangling-view "view include does not resolve" -body {
    ::sv::likec4::check {*}[load_ws broken-view.likec4]
} -match glob -result {*view ctx: 'sentinel_integration.ghost' does not resolve*}

test check-resolves-scoped-ends "ends inside extend resolve against the scope" -body {
    ::sv::likec4::check {*}[load_ws scoped.likec4]
} -result {}

test check-skips-deployment-file "deployment-only file is not an error" -body {
    ::sv::likec4::check {*}[load_ws deploy.likec4]
} -result {}
```

Note `broken-kind.likec4` declares no kinds, so `silo` is undeclared because only `assignment.likec4` declares kinds; that is the workspace rule under test.

- [ ] **Step 3: Run the tests to verify they fail**

Run: `tclsh spec-validator/tests/likec4_test.tcl`
Expected: the seven `check-*` tests fail with `invalid command name "::sv::likec4::check"`.

- [ ] **Step 4: Implement `check` in `likec4.tcl`**

Build the set of all fqns from every diag. Then walk elements (kind declared, top-level duplicates by fqn with no dot), relationships (kind declared when non-empty, both ends resolve in `scope`), views (`of` and each include resolve in scope `""`).

- [ ] **Step 5: Wire into the parse pass in `bin/sv`**

After `load_specs` succeeds inside the `try`, compute `declared` as in `load_specs` (factor a `likec4_declared manifest basedir` proc used by both) and `lappend parse_errors {*}[::sv::likec4::check $likec4_diags $declared]`. The existing failure path then prints them and exits 1. `pass_result` prints its list only on failure, so on success `bin/sv` itself `puts` one line per diagram after the `[PASS] parse` line, indented like the error lines and formatted `likec4 NAME: E elements, R relationships`, so `make spec` shows the counts the design calls for.

- [ ] **Step 6: Run the tests to verify they pass**

Run: `tclsh test/tcl/spec_validator_suite.tcl` and `make spec`
Expected: suite passes; `make spec` still green (manifest `likec4 {}` is empty).

- [ ] **Step 7: Commit**

```bash
git add spec-validator
git commit -m "spec-validator: LikeC4 semantic checks (kinds, unique names, resolving ends and views)"
```

---

### Task 3: List the existing diagrams and see what breaks

**Files:**

- Modify: `arch/spec-manifest.tcl:28` (`likec4 {}`)

- [ ] **Step 1: Fill the manifest**

```tcl
likec4 {
  context-llmagent-as-built        arch/diagrams/context-llmagent-as-built.c4
  container-llmagent-as-built      arch/diagrams/container-llmagent-as-built.c4
  component-agent-runtime-as-built arch/diagrams/component-agent-runtime-as-built.c4
  component-tool-substrate-as-built arch/diagrams/component-tool-substrate-as-built.c4
  component-native-tools-as-built  arch/diagrams/component-native-tools-as-built.c4
  component-tuple-space-as-built   arch/diagrams/component-tuple-space-as-built.c4
  component-mcp-client-as-built    arch/diagrams/component-mcp-client-as-built.c4
  deployment-llmagent-as-built     arch/diagrams/deployment-llmagent-as-built.c4
}
```

Drop the "Project 3 refreshes" comment.

- [ ] **Step 2: Run `make spec`**

Expected: parse pass either passes or lists specific semantic errors in the 2026-08-05 files. Record each error in the ledger; fix genuine drift in the file it names (Task 6 covers the full re-read), and if an error is a parser gap, fix the parser with a test in `likec4_test.tcl` first.

- [ ] **Step 3: Confirm counts**

Run: `make spec`
Expected: eight `likec4 NAME: ...` lines under the parse pass; seven with non-zero element counts; the deployment file zero.

- [ ] **Step 4: Commit**

```bash
git add arch/spec-manifest.tcl arch/diagrams spec-validator
git commit -m "arch: manifest lists the eight as-built diagrams; make spec parses and checks them"
```

---

### Task 4: Guard, context and container refresh

**Files:**

- Modify: `test/tcl/spec_stack_test.tcl` (new test before the cleanup hook)
- Modify: `arch/diagrams/context-llmagent-as-built.c4`
- Modify: `arch/diagrams/container-llmagent-as-built.c4`

**Interfaces:**

- Produces: container names `turn_codecs` and `anemos_attachment` under `llmagent`, used by Task 5's component files and the deployment `instanceOf` list in Task 6.
- Produces: context externals `anemos_runtime` and `bin_watch_shim`.

- [ ] **Step 1: Write the failing guard**

```tcl
test diagrams-name-every-module {every column-0 defmodule under lib/ is named in an as-built diagram} -body {
    set text ""
    foreach f [glob [file join $root arch diagrams *-as-built.c4]] { append text [slurp $f] }
    set missing {}
    foreach f [split [exec find [file join $root lib] -name *.ex] "\n"] {
        foreach line [split [slurp $f] "\n"] {
            if {[regexp {^defmodule ([A-Za-z0-9_.]+)} $line -> m] && [string first $m $text] < 0} { lappend missing $m }
        }
    }
    lsort $missing
} -result {}
```

- [ ] **Step 2: Run it to verify it fails**

Run: `tclsh test/tcl/spec_stack_test.tcl`
Expected: FAIL listing exactly these 21: `LLMAgent.Anemos LLMAgent.Anemos.Channel LLMAgent.Anemos.Event LLMAgent.Anemos.Events LLMAgent.Anemos.Tools LLMAgent.Codec.Anthropic LLMAgent.Codec.OpenAI LLMAgent.Codec.SSE LLMAgent.Discovery.AdapterSupervisor LLMAgent.Discovery.PortAdapter LLMAgent.Discovery.Wire LLMAgent.DurableLog LLMAgent.EventLog LLMAgent.OSProcess LLMAgent.Tool.Adapter.Exec LLMAgent.Turn LLMAgent.Turn.Fold LLMAgent.Utils.Decoder LLMAgent.Utils.Encoder LLMAgent.Utils.RequireBinary LLMAgent.Utils.Time`.

- [ ] **Step 3: Refresh the context file**

Read `lib/llmagent/anemos.ex`, `lib/llmagent/codec/anthropic.ex`, `priv/discovery/bin-watch.tcl`, `config/runtime.exs`, `mix.exs` (version, deps). Then:

- Add `anemos_runtime = system` (title `'Anemos'`; description names the dependency and that `LLMAgent.Anemos` attaches every discovered tool as an Anemos module; technology `'Elixir library'`).
- Add `bin_watch_shim = system` (title `'bin-watch shim'`; description: `tclsh priv/discovery/bin-watch.tcl`, emits one EDN map per executable; technology as `discovery_shim`).
- `llm_endpoint` description adds that `LLMAgent.Codec.Anthropic` also speaks the Anthropic Messages wire.
- `llmagent` description adds the canonical Turn, codecs, and the anemos attachment; technology carries the current `mix.exs` version.
- Relationships: `llmagent -[ipc]-> anemos_runtime`, `llmagent -[message]-> bin_watch_shim`, labels from the code.
- `view context_llmagent` replaces `include *` with an explicit list of every top-level element in this file.

- [ ] **Step 4: Refresh the container file**

Read `lib/llmagent/turn.ex`, `turn/fold.ex`, `codec/*.ex`, `anemos/*.ex`, `event_log.ex`, `durable_log.ex`, `discovery/*.ex`, `os_process.ex`, `utils/*.ex`. Then:

- Add `turn_codecs = container` (title `'Turn and Codecs'`; description names `LLMAgent.Turn`, `LLMAgent.Turn.Fold`, `LLMAgent.Codec.Anthropic`, `LLMAgent.Codec.OpenAI`, `LLMAgent.Codec.SSE`).
- Add `anemos_attachment = container` (title `'Anemos Attachment'`; names `LLMAgent.Anemos`, `LLMAgent.Anemos.Tools`, `LLMAgent.Anemos.Events`, `LLMAgent.Anemos.Event`, `LLMAgent.Anemos.Channel`).
- `events` description names `LLMAgent.EventLog` and `LLMAgent.DurableLog`; `discovery_adapters` names `LLMAgent.Discovery.AdapterSupervisor`, `LLMAgent.Discovery.PortAdapter`, `LLMAgent.Discovery.Wire`; `utils` names `LLMAgent.OSProcess`, `LLMAgent.Utils.Decoder`, `LLMAgent.Utils.Encoder`, `LLMAgent.Utils.RequireBinary`, `LLMAgent.Utils.Time`.
- Relationships from the code, one per real call path, e.g. `turn_codecs -[ipc]-> llm_client`, `agent_runtime -[ipc]-> turn_codecs`, `anemos_attachment -[ipc]-> tool_substrate`, `anemos_attachment -[message]-> events`, `tool_substrate -[ipc]-> utils` (Exec uses OSProcess), `discovery_adapters -[ipc]-> utils`.
- View description: `'The eleven module groupings that make up the OTP application. Nine match children started in LLMAgent.Application.start/2; Turn and Codecs and the Anemos Attachment are libraries with no supervised child.'`; `include *` becomes the explicit list of the eleven containers.

- [ ] **Step 5: Run the checks**

Run: `make spec` and `tclsh test/tcl/spec_stack_test.tcl`
Expected: `make spec` green. The guard still fails, now listing only modules that belong in component files Task 5 writes (`LLMAgent.Tool.Adapter.Exec` if not yet named) or none.

- [ ] **Step 6: Commit (diagrams only; the guard commits in Task 6 when green)**

```bash
git add arch/diagrams/context-llmagent-as-built.c4 arch/diagrams/container-llmagent-as-built.c4
git commit -m "arch: context and container diagrams show turn/codecs, anemos, event logs, discovery adapters, utils"
```

---

### Task 5: Component diagrams for the new containers; Exec in the substrate

**Files:**

- Create: `arch/diagrams/component-turn-codecs-as-built.c4`
- Create: `arch/diagrams/component-anemos-as-built.c4`
- Modify: `arch/diagrams/component-tool-substrate-as-built.c4`
- Modify: `arch/spec-manifest.tcl` (two new entries, stems as keys)

**Interfaces:**

- Consumes: `llmagent.turn_codecs`, `llmagent.anemos_attachment` from Task 4.

- [ ] **Step 1: Write `component-turn-codecs-as-built.c4`**

Shape of `component-tuple-space-as-built.c4`: `model { extend llmagent.turn_codecs { ... } ... }` then `views { view component_turn_codecs of llmagent.turn_codecs { ... include <explicit list> } }`. One component per module, title is the full module name, description from its moduledoc and public functions, technology `'Elixir Module'`. Relationships from the code (e.g. `codec_openai -[ipc]-> turn`, `codec_sse` used by streaming decode, `fold` consuming stream events). Cross-container relationships use fqns at model root.

- [ ] **Step 2: Write `component-anemos-as-built.c4`**

Same shape for `LLMAgent.Anemos`, `.Tools`, `.Events`, `.Event`, `.Channel`. Relationships include `llmagent.anemos_attachment.<tools> -[ipc]-> llmagent.tool_substrate` (Dispatcher under the attachment's Policy) and `llmagent.events -[message]-> llmagent.anemos_attachment.<events>`.

- [ ] **Step 3: Add Exec and OSProcess to the substrate diagram**

In `component-tool-substrate-as-built.c4`: a component for `LLMAgent.Tool.Adapter.Exec` beside the existing adapter components, with a relationship to the bindings/dispatcher component that selects it and a model-root relationship `llmagent.tool_substrate.<exec> -[ipc]-> llmagent.utils 'LLMAgent.OSProcess signals the spawned port'`. Add both new files to the view include lists; add the two manifest entries.

- [ ] **Step 4: Run the checks**

Run: `make spec` and `tclsh test/tcl/spec_stack_test.tcl`
Expected: `make spec` green with ten diagrams; the guard passes (`-result {}`).

- [ ] **Step 5: Commit**

```bash
git add arch/diagrams arch/spec-manifest.tcl
git commit -m "arch: component diagrams for turn/codecs and the anemos attachment; Exec adapter in the substrate"
```

---

### Task 6: Drift pass over the remaining as-builts; guard lands

**Files:**

- Modify: `arch/diagrams/component-agent-runtime-as-built.c4`, `component-native-tools-as-built.c4`, `component-mcp-client-as-built.c4`, `component-tuple-space-as-built.c4`, `deployment-llmagent-as-built.c4`
- Modify: `test/tcl/spec_stack_test.tcl` (commit the guard from Task 4)

- [ ] **Step 1: Re-read each file against the code it names**

For each component named, open the module and confirm: it exists, the public functions the description names exist, the technology is right. For the deployment file confirm `Dockerfile` stages and versions, `mix.exs` release block, and the env vars `config/runtime.exs` reads; add `instanceOf llmagent.turn_codecs` and `instanceOf llmagent.anemos_attachment`. Fix every mismatch in place. Every view's `include *` becomes an explicit list. Log each change as one line in the ledger.

- [ ] **Step 2: Run the checks**

Run: `make spec`, `tclsh test/tcl/spec_stack_test.tcl`, `tclsh test/tcl/spec_validator_suite.tcl`
Expected: all green.

- [ ] **Step 3: Commit**

```bash
git add arch/diagrams test/tcl/spec_stack_test.tcl
git commit -m "arch: as-built diagrams re-read against the code; guard requires every module be drawn"
```

---

### Task 7: As-specified diagram

**Files:**

- Create: `arch/diagrams/llmagent-as-specified.c4`
- Modify: `arch/spec-manifest.tcl` (entry `llmagent-as-specified`)

**Interfaces:**

- Consumes: kinds from the context file's `specification {}` (actor, system, container; ipc, message, rpc, http).

- [ ] **Step 1: Write the file**

Kind-first form, no specification block. Model:

```text
model {
  actor operator_spec { title 'Operator' description '...' }
  system hub_client_spec { title 'Hub client' ... }
  system performer_spec { title 'Generate performer' ... }
  system mcp_server_spec { title 'MCP server' ... }
  system daemon_spec { title 'Discovery daemon' ... }

  system llmagent_spec {
    title 'LLMAgent as specified'
    container tool_substrate { ... }
    container performers { ... }
    container introspection { ... }
    container turn_and_codecs { ... }
    container coordination { ... }
    container agents { ... }
    container events { ... }
    container operational { ... }
    <internal relationships>
  }
  <external relationships>
}
```

Descriptions are one or two sentences of PRD vocabulary citing the FR group (e.g. `'Ads, Discovery, Kinds, Bindings, the Dispatcher and Policy. FR-SUB-1 through FR-SUB-12.'`). Relationships, exactly these labels:

Internal (inside `llmagent_spec`):

- `agents -[ipc]-> tool_substrate 'dispatches every tool call through the Dispatcher under its Policy (FR-AGENT-1, FR-SUB-8)'`
- `agents -[ipc]-> turn_and_codecs 'builds a Turn for every generate (FR-TURN-1)'`
- `turn_and_codecs -[ipc]-> tool_substrate 'every generate passes the Dispatcher under a Policy (FR-TURN-6)'`
- `tool_substrate -[ipc]-> performers 'invokes a Performer through its Binding adapter (FR-SUB-7, FR-PERF-1, FR-PERF-4)'`
- `performers -[ipc]-> tool_substrate 'a native tool publishes its authoritative Ad to Discovery (FR-PERF-1, FR-SUB-4)'`
- `coordination -[message]-> tool_substrate 'an announced Ad enters Discovery with an expiring lease (FR-SUB-4)'`
- `introspection -[ipc]-> tool_substrate 'rules-runtime calls go through the Dispatcher; describe and verb listing read Discovery (FR-INTRO-2, FR-INTRO-4, FR-INTRO-6)'`
- `events -[message]-> introspection 'a rules runtime hears every Event by topic (FR-EVENT-4)'`
- `introspection -[message]-> events 'a rule emits an Event on any topic (FR-EVENT-5)'`
- `tool_substrate -[message]-> events 'every dispatched call is recorded as an Event (FR-SUB-8, FR-EVENT-1)'`
- `coordination -[message]-> events 'mutations emit Events; reads do not (FR-COORD-4)'`
- `agents -[message]-> events 'agent actions emit Events; history restored from the durable log (FR-EVENT-1, FR-AGENT-5)'`
- `agents -[ipc]-> coordination 'an asynchronous child writes its result to the default Tuple space (FR-AGENT-3, FR-COORD-5)'`
- `operational -[ipc]-> agents 'supervised children restart independently (FR-OPS-5)'`
- `operational -[ipc]-> coordination 'Tuple spaces are created and destroyed at runtime, each supervised (FR-COORD-3, FR-OPS-5)'`
- `operational -[ipc]-> performers 'MCP connections and shims restart independently (FR-OPS-2, FR-OPS-5)'`

External (at model root):

- `operator_spec -[ipc]-> llmagent_spec.agents 'drives a Job through a root Agent (FR-AGENT-2, FR-AGENT-6)'`
- `hub_client_spec -[http]-> llmagent_spec.turn_and_codecs 'a vendor request decoded by a Codec into a Turn (FR-TURN-3)'`
- `llmagent_spec.performers -[http]-> performer_spec 'generate through the pluggable client, found by discovery (FR-PERF-5, FR-PERF-6, FR-OPS-3)'`
- `llmagent_spec.performers -[rpc]-> mcp_server_spec 'supervised MCP connection; tools registered on connect (FR-PERF-2, FR-PERF-3)'`
- `daemon_spec -[message]-> llmagent_spec.tool_substrate 'a shim delivers Ads over the wire with their honesty signals (FR-SUB-12, FR-OPS-2)'`
- `llmagent_spec.operational -[ipc]-> daemon_spec 'restarts a lost shim; configurable defaults (FR-OPS-1, FR-OPS-2)'`

Views: `context_llmagent_as_specified` includes `llmagent_spec` and the five externals; `container_llmagent_as_specified of llmagent_spec` includes the eight containers and the five externals.

Design doc listed a "Tuple space peers" external; the PRD has no such actor (announcement comes from performers), so it is omitted. Record in the ledger as a ruling.

- [ ] **Step 2: Add the manifest entry and run the checks**

Run: `make spec`
Expected: eleven diagrams; the as-specified file parses with 14 elements and 22 relationships; no check errors.

- [ ] **Step 3: Confirm every FR id appears**

Run: `for id in $(grep -oE 'FR-[A-Z]+-[0-9]+' arch/prd.md | sort -u); do grep -q "$id" arch/diagrams/llmagent-as-specified.c4 || echo "absent $id"; done`
Expected: FR ids not cited by any label are listed; add each to the description of its container so every FR id appears in the file.

- [ ] **Step 4: Commit**

```bash
git add arch/diagrams/llmagent-as-specified.c4 arch/spec-manifest.tcl
git commit -m "arch: as-specified LikeC4 diagram in PRD vocabulary, every relationship traced to FR ids"
```

---

### Task 8: PRD, README, Makefile, mdlint test

**Files:**

- Modify: `arch/prd.md` (new `## Diagrams` after Action Models; release row)
- Modify: `test/tcl/mdlint_test.tcl:400-406`
- Modify: `spec-validator/README.md`
- Modify: `Makefile:25`

- [ ] **Step 1: Extend the mdlint test and see it fail**

In `prd-acceptance`, both literal lists `{"Data models" "Action models" "Acceptance scenarios"}` gain `"Diagrams"`.

Run: `tclsh test/tcl/mdlint_test.tcl`
Expected: `prd-acceptance` fails with `release row 'Diagrams' missing`.

- [ ] **Step 2: Edit the PRD**

After the Action Models bullets, before `## Acceptance Criteria`:

```markdown
## Diagrams

LikeC4 under `arch/diagrams/`, listed in `arch/spec-manifest.tcl`. `make spec`
parses every file and checks that kinds are declared, top-level names are
unique, and every relationship end and view reference resolves. The Tcl
validator is the checker; no upstream renderer is installed.

- **As specified** This document drawn: one container per requirement group, every relationship labelled with the FR ids it realises. File: `arch/diagrams/llmagent-as-specified.c4`
- **As built** The code drawn in its own names. `test/tcl/spec_stack_test.tcl` fails when a module under `lib/` is named in no as-built diagram; it does not catch a module renamed in code but still named in a diagram. Files: `arch/diagrams/*-as-built.c4`
```

Release Plan, after the Acceptance scenarios row:

```markdown
| Diagrams | `docs/superpowers/specs/2026-11-26-diagram-refresh-design.md` | Done | `arch/spec-manifest.tcl` |
```

- [ ] **Step 3: README and Makefile**

`spec-validator/README.md`: a paragraph "LikeC4 pass" stating both element forms are read, kinds are workspace-wide, and the five checks. `Makefile` line 25 appends ` docs/superpowers/specs/2026-11-26-diagram-refresh-design.md docs/superpowers/plans/2026-11-29-diagram-refresh.md`.

- [ ] **Step 4: Run the checks**

Run: `tclsh test/tcl/mdlint_test.tcl` and `make lint-md`
Expected: all pass; lint exit 0.

- [ ] **Step 5: Commit**

```bash
git add arch/prd.md test/tcl/mdlint_test.tcl spec-validator/README.md Makefile
git commit -m "docs: PRD indexes the diagrams; release row; README and lint wiring"
```

---

### Task 9: Whole-branch verification

- [ ] **Step 1: Run everything**

Run: `make test-tcl > /tmp/claude-1000/-home-imsmith-config-t3-worktrees-llmagent-t3-e8e432b8-60ee07c29d94a0d2/151e5d50-21fc-4700-8d68-b1657a58d2f0/scratchpad/test-tcl.log 2>&1; echo $?`, then `make spec`, `make lint-md`
Expected: exit 0 each; `make spec` lists eleven diagrams, ten with non-zero element counts.

- [ ] **Step 2: Ledger**

`.superpowers/sdd/2026-11-29-diagram-refresh/progress.md`: one line per task, every ruling (dropped external, any element removed and why, any parser gap found in Task 3), and the final counts.

- [ ] **Step 3: Fresh Opus whole-branch review, then finishing menu**

Per the program's standing process.
