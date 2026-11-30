# Diagram refresh: as-built and as-specified LikeC4

Project 3 of the docs refresh program. Projects 1 (MRD/PRD) and 2 (spec
stack) are merged. Project 4 (docs) follows.

## Goal

`arch/diagrams/` shows llmagent as it is and as the PRD specifies it, both
checked mechanically, and the manifest's empty `likec4 {}` section is filled.

## Rulings

Ian, 2026-11-26: as-specified and as-built coexist; the as-builts are kept up
to date; the house validator accepts both LikeC4 element forms.

## Findings that shape the design

- The eight as-built diagrams date from commit `e83a0df` (2026-08-05).
  Seventeen lib commits since. Of 76 column-0 modules, 21 appear in no
  diagram: the anemos attachment (5), the Turn and fold (2), three codecs,
  the Exec adapter, OSProcess, the discovery adapter trio, EventLog,
  DurableLog, and four Utils modules.
- The copied validator (`spec-validator/lib/likec4.tcl`) reads zero elements
  from every as-built file for three stacked reasons: it learns element kinds
  only from a `specification {}` block in the same file, and seven of eight
  files have none; its specification regex stops at the first `}`, which in
  the context file is the nested `style {}` closer, so even that file yields
  only `actor`; and it matches only `kind name {` with double-quoted titles
  and `a -> b "label"`, while the as-builts use `name = kind {`, single
  quotes and `a -[kind]-> b 'label'`.
- LikeC4 facts relied on: both element forms may be mixed in one workspace;
  nested names are scoped by parent (`llmagent.events` and
  `llmagent_spec.events` do not clash); top-level names must be unique
  across the workspace; relationship labels are optional.

## Design

### Files

As-built, refreshed in place, assignment form kept, names are the code's.
Every module is written as its full name (`LLMAgent.Turn.Fold`, never
`Turn.Fold`); the short forms below are prose.

- `context-llmagent-as-built.c4`: add the Anemos runtime and the second
  discovery shim (bin-watch) as externals; the Anthropic wire joins the LLM
  endpoint description. The `context_llmagent` view lists its elements
  explicitly instead of `include *`, so as-specified elements stay out.
- `container-llmagent-as-built.c4`: add containers `turn_codecs`
  (Turn, Turn.Fold, Codec.Anthropic, Codec.OpenAI, Codec.SSE) and
  `anemos_attachment` (Anemos and its four submodules); `events` gains
  EventLog and DurableLog; `discovery_adapters` names AdapterSupervisor,
  PortAdapter, Wire; `utils` names OSProcess, Decoder, Encoder,
  RequireBinary, Time. Relationships added for each new container from the
  code. The view description's "nine module groupings ... matching the
  children started in LLMAgent.Application" is reworded: eleven groupings,
  of which the two new ones are libraries with no supervised child.
- `component-tool-substrate-as-built.c4`: add Adapter.Exec and its use of
  OSProcess.
- `component-turn-codecs-as-built.c4` and `component-anemos-as-built.c4`:
  new, one per new container, same shape as the existing component files.
- Every other existing file: re-read against the code; fix drift; no
  restructuring. The deployment file has a `deployment {}` block and no
  `model {}`; it is listed in the manifest and the house parser reports it
  with zero model elements by design.

As-specified, new, kind-first form, PRD vocabulary:

- `llmagent-as-specified.c4`: one file, no `specification {}` of its own.
  `system llmagent_spec` holds eight containers named for the PRD's
  functional-requirement groups (`tool_substrate`, `performers`,
  `introspection`, `turn_and_codecs`, `coordination`, `agents`, `events`,
  `operational`). Externals are the PRD's actors, every top-level name
  suffixed `_spec` so none collides with an as-built external:
  `operator_spec`, `hub_client_spec`, `performer_spec`, `mcp_server_spec`,
  `daemon_spec`, `tuple_peer_spec`. Relationships use the declared kinds
  (`-[ipc]->`, `-[message]->`, `-[rpc]->`, `-[http]->`) and every label ends
  with the FR ids it realises, e.g. `'announces an Ad (FR-SUB-1, FR-SUB-2)'`.
  Two views, `context_llmagent_as_specified` and
  `container_llmagent_as_specified`, each with explicit `include` lists.

### Validator

`spec-validator/lib/likec4.tcl`:

- `parse` takes an optional second argument, the list of known kinds, and
  unions it with kinds found in the file.
- Kinds are found line by line (`^\s*element\s+(\w+)`,
  `^\s*deploymentNode\s+(\w+)`), with no brace matching, so nested `style`
  blocks no longer truncate the scan.
- `bin/sv` first scans every manifest-listed LikeC4 file for kinds, then
  parses each file with the union. Kinds are workspace-wide, as in LikeC4.
- element: `kind name {` and `name = kind {`
- title: `title "x"` and `title 'x'`
- relationship: `a -> b`, `a -[kind]-> b`, label optional, either quote.

Fixture `spec-validator/tests/fixtures/assignment.likec4` mirrors
`valid.likec4` in the assignment dialect with a nested `style {}` in its
specification; `likec4_test.tcl` gains tests asserting the same element and
relationship counts from both fixtures, and one test that a file without a
specification parses when kinds are passed in. No change to the cross-check.

`arch/spec-manifest.tcl` lists all eleven files, keys are file stems.

### Semantic checks

Ian, 2026-11-27: no Node or Python toolchain, in a distrobox or anywhere.
The Tcl validator is the LikeC4 checker, as ex_yang and ex_cpn are for the
other two formats. The official `likec4` CLI is the reference the parser
must agree with, consulted by reading its documentation, not installed.

`likec4.tcl` gains a `check` proc that `bin/sv` runs in the parse pass over
the union of all manifest-listed files, each failure a hard error:

- every element kind and relationship kind used is declared in some
  `specification {}`;
- top-level element names are unique across the workspace;
- both ends of every relationship resolve to a declared element, by full
  name or by a name visible in the enclosing scope;
- every `view ... of X` and every `include` name resolves to an element.

The LikeC4-to-YANG cross-check stays as copied; it auto-maps names and
cannot fail, and the design does not pretend otherwise.

Makefile: `lint-md` gains this design doc. `spec-validator/README.md` describes
the LikeC4 pass and its checks.

### Guard

`test/tcl/spec_stack_test.tcl` gains `diagrams-name-every-module`: every
column-0 `defmodule` name under `lib/` occurs as a substring of the
concatenated `arch/diagrams/*-as-built.c4` text. Indented `defmodule` lines
(moduledoc examples) are ignored. Substring, not token, so
`LLMAgent.LLMClient` is satisfied by `LLMAgent.LLMClient.OpenAI`; a
container that names the child names the parent well enough. Today this
guard fails on exactly the 21 modules above. It is what keeps the as-builts
up to date: a new module fails `make test-tcl` until a diagram names it.

### PRD

- New `## Diagrams` section after Action Models, two bullets: the
  as-specified file and the as-built directory, each with what checks it
  (`make spec`: parse, semantic checks, counts).
- Release Plan row after Acceptance scenarios, mirroring the three existing
  rows: `| Diagrams | \`docs/superpowers/specs/2026-11-26-diagram-refresh-design.md\` | Done | \`arch/spec-manifest.tcl\` |`.
- `mdlint_test.tcl` `prd-acceptance` requires the `Diagrams` row the same
  way as the three existing ones.

## Out of scope

- Image export of views: the official renderer needs a browser toolchain.
  If a picture is ever needed, the route is a Tcl or Elixir exporter to SVG
  from the parsed model, not an install.
- Re-cutting the as-builts along PRD lines. They stay in code names.

## Verification

`make spec` reports eleven diagrams, ten with non-zero element counts, and
the semantic checks pass; a deliberately broken fixture (undeclared kind,
duplicate top-level name, dangling relationship end) fails each check in
`likec4_test.tcl`; `make test-tcl` green including the new guard;
`make lint-md` clean; fresh Opus whole-branch review.
