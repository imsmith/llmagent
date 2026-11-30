# Docs refresh design

Project 4 of the docs refresh program, the last. Projects 1 (MRD/PRD), 2
(spec stack) and 3 (diagrams) are merged. This project is the part a reader
sees.

## Intent

Bring README, TRYIT, moduledocs, doctests and ex_doc in line with the PRD and
the code, and keep them there mechanically.

## Rulings

Ian, 2026-11-30: the README leads with the substrate, in the factory
paradigm. The hub is the first consumer and comes next; the agent loop is a
second consumer and comes later. Moduledocs and ex_doc groups follow the same
order. Build approach: hand-written prose with mechanical guards (approved
as "write the docs").

## Findings that shape the design

- No ex_doc: `mix.exs` has no `docs:` key and no ex_doc dependency. Comn and
  anemos carry both; `main: "readme"` with extras and `groups_for_modules`
  is the house pattern. ex_doc 0.40.5 is in the local Hex cache.
- Every module has a moduledoc. Three are stale: `LLMAgent` (three lines,
  describes itself as the product), `LLMAgent.Tool.Bindings` (says only
  `:module` is seeded; `:openai_chat` and `:exec` are too), `LLMAgent.Tool`
  (says tools are migrating to `ad/0`; all twelve have).
- Five modules carry `iex>` examples that no test runs: `DurableLog`, `MCP`,
  `MCP.Connection`, `MCP.ToolProxy`, `TupleSpace.Pattern`.
- The hub modules (`Turn`, both codecs), `Tool.Adapter.Exec`,
  `Discovery.Wire` and the two Anemos attachments have no doctests. Each has
  pure functions a doctest can pin: `Codec.Anthropic.decode_request/1` and
  `encode_error/2`, `Codec.OpenAI.encode_request/2`, `Wire.decode/1` and
  `encode_register/1`, `Anemos.module_name/1`, `Anemos.Events.event_name/1`,
  `Exec.act/5` on an unknown action.
- README opens as "a GenServer-based AI agent framework built for Linux
  sysadmin"; the PRD says the product is a substrate and the first consumer
  is the Hub. Its configuration table says `gpt-4` on port 4000; the code
  defaults to `localhost:11434/v1`. Its deps block, Elixir version and test
  counts are stale. Its diagrams use box-drawing characters the house lint
  forbids.
- TRYIT walks the agent loop first and tells the reader to stop the default
  agent because it points at port 4000, which is no longer true.
- `arch/Remaining gaps…` has four rows ISSUES.md calls stale; the PRD release
  plan carries re-verified status for every row.
- The hub's HTTP server lives in agento, not here. llmagent provides the
  Turn, the codecs and the dispatcher's generate path; `scripts/hub_probe.exs`
  drives that path end to end from a captured Claude Code request.

## Goals

- README in the PRD vocabulary, substrate first, then the hub path, then the
  agent loop, tools, coordination, events. ASCII only.
- TRYIT in the same order: discover and dispatch under policy, run the hub
  probe, then the agent loop, mDNS, orchestration.
- One guide, `guides/factory.md`: the factory floor walk-through from job to
  event, each part named with its FR ids, the way comn's `guides/design.md`
  explains comn.
- ex_doc with `main: "readme"`, extras (README, TRYIT, the guide, MRD, PRD,
  ISSUES), `groups_for_modules` in PRD order, and a `make docs` target that
  fails on warnings.
- The three stale moduledocs rewritten; doctests added for the hub, Exec,
  Wire and Anemos modules; the five orphan doctests registered.
- Gaps note rewritten from the PRD release plan; the name stays.
- Guards in the Tcl harness: every public module is in the README module
  table and in an ex_doc group; every module with `iex>` is registered in
  the doctest suite; `lint-md` covers README, TRYIT and the guide.

## Non-goals

- No change to code behaviour. Doctests pin what functions do today.
- No per-module doctests where the function needs live process state;
  those modules keep their "no doctests, see the test file" note.
- `arch/analysis-design-vs-implementation-vs-openclaw.md` stays as a dated
  record (ISSUES.md ruling).
- No hub server in this repo; the TRYIT hub chapter runs the probe.
- No CHANGELOG. None exists and nothing asked for one.

## Approaches

1. Hand-written refresh, no guards. Cheapest; the drift that caused this
   project returns.
2. Generated from `arch/spec-manifest.tcl` and the PRD. Current by
   construction; a README generated from a manifest reads like one.
3. Hand-written prose, mechanical guards in the existing Tcl harness.
   Chosen. Prose by hand in the PRD vocabulary; the guards fail `make test`
   when a module goes undocumented or an example goes unrun.

## Design

### Files

| File | Change |
| --- | --- |
| `mix.exs` | `ex_doc` dev dep; `name`, `source_url`, `docs:` with extras and groups |
| `Makefile` | `docs` target (`mix docs --warnings-as-errors`); `lint-md` adds README, TRYIT, guide, design doc, plan |
| `README.md` | rewritten, substrate first |
| `docs/TRYIT.md` | rewritten, same order |
| `guides/factory.md` | new |
| `lib/LLMAgent.ex`, `lib/llmagent/tool/bindings.ex`, `lib/tool.ex` | moduledocs |
| `lib/llmagent/codec/{anthropic,openai}.ex`, `lib/llmagent/discovery/wire.ex`, `lib/llmagent/anemos.ex`, `lib/llmagent/anemos/events.ex`, `lib/llmagent/tool/adapter/exec.ex`, `lib/llmagent/turn.ex` | doctests or struct example |
| `test/doctest_test.exs` | register orphans and new modules |
| `test/tcl/docs_test.tcl` | the three guards; added to `test-tcl` |
| `arch/Remaining gaps, roughly ordered by impact.md` | status column from the PRD release plan |
| `arch/prd.md` | release row "Docs" |

### ex_doc groups

Substrate (ToolAd, ToolQuery, Tools.Discovery, Tool, Tool.Kinds and the seven
kind behaviours, Tool.Bindings, Tool.Adapter and the three adapters,
Tool.Policy, Tool.Dispatcher); Hub (Turn, Turn.Fold, Codec.Anthropic,
Codec.OpenAI, Codec.SSE, LLMClient, LLMClient.OpenAI); Introspection (Anemos,
Anemos.Tools, Anemos.Events, Anemos.Channel, Anemos.Event); Coordination
(TupleSpace, TupleSpace.Space, TupleSpace.Pattern); Agents (LLMAgent,
AgentSupervisor, Memory, Memory.ETS, RolePrompt, Prompts.*); Events (Events,
EventBus, EventLog, DurableLog); Discovery shims (Discovery.AdapterSupervisor,
Discovery.PortAdapter, Discovery.Wire, OSProcess); MCP (MCP, MCP.Connection,
MCP.ToolProxy, MCP.Transport, MCP.Transport.HTTP); Native tools (Tools,
Tools.Builtins, Tools.*); Utilities (Util, Utils, Utils.*).

### Guards

`test/tcl/docs_test.tcl`, tcltest, same shape as the diagram guard:

- `readme-names-every-public-module`: every `defmodule` under `lib/` whose
  file does not say `@moduledoc false` appears in `README.md`.
- `exdoc-groups-every-public-module`: the same set appears in the `docs:`
  block of `mix.exs`. Author's call: the block is read as text and matched
  by substring; a module listed in prose elsewhere in `mix.exs` would pass,
  and nothing else in `mix.exs` names modules.
- `doctests-registered`: every `lib/` file containing `iex>` has a
  `doctest <Module>` line in `test/doctest_test.exs`.

### Verification

`make test` (ExUnit with the nine known anemos failures, Tcl, spec), `make
lint-md`, `make docs` warning-free, and `mix test test/doctest_test.exs`
green.
