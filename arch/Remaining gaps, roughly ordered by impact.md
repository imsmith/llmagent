Remaining gaps, roughly ordered by impact and feasibility. Status re-verified
on 2026-11-30 against the Release Plan in `arch/prd.md`, which names the
file each row was checked against; this note is the short form.

| Gap | Design Concept | Difficulty | Status | Notes |
| --- | --- | --- | --- | --- |
| Tuple space | Linda/JavaSpaces for multi-agent coordination | Hard | Done | `lib/llmagent/tuple_space/`; tool wrapper at `lib/tools/tuple_space.ex` (FR-COORD-1 to FR-COORD-5) |
| Tool access control | Policy per caller, deny by default | Medium | Done | `LLMAgent.Tool.Policy` gates every `LLMAgent.Tool.Dispatcher` call (FR-SUB-9, FR-SUB-10). Agents still carry a whitelist rather than a Policy (ISSUES.md) |
| Agent orchestration | Spawn/kill/list/status subagents | Medium | Done, drift open | `lib/tools/agent.ex` + `LLMAgent.AgentSupervisor`; children write results to the tuple space. Child Loadout widening and performer pinning are in ISSUES.md |
| Extension model: substrate | Add tools without modifying source | Medium | Done | `Tools.Discovery`, `Tool.Dispatcher`, seven Kinds, open Binding registry; all twelve builtins publish `ad/0`. Shims: mDNS (`avahi-llama.tcl`), `~/bin` (`bin-watch.tcl`), MCP connections |
| Extension model: legacy registry retired | `LLMAgent.Tools` and `perform/2` removed | Medium | Open | PRD Open Question 8. The agent loop falls back to the atom registry when Discovery has no Ad, MCP tools live only there, and `@legacy_coordinate` is still in `lib/LLMAgent.ex` |
| Streaming | Canonical Turn, codecs, stream events | Medium | Done | `LLMAgent.Turn`, `Codec.Anthropic`, `Codec.OpenAI`, `Turn.Fold` (FR-TURN-1 to FR-TURN-7) |
| Introspection | Tools as rule verbs; Events into a rules runtime | Medium | Done | `LLMAgent.Anemos`, `LLMAgent.Anemos.Events` (FR-INTRO-1 to FR-INTRO-6, FR-EVENT-4 to FR-EVENT-6) |
| Hub | Always-on local service fronting private LLMs for coding clients | Medium | Hub half merged in agento; service not installed; sub-projects 2 and 3 not started | The success condition of the PRD. Turn, codecs and dispatch are here; the HTTP front is agento's |
| Dispatcher calls as Events | Every dispatch on the bus and in the durable log | Low | Open | Direct Dispatcher calls are telemetry only (ISSUES.md, FR-EVENT-1) |
| Session management | Named conversations, resets, scoping | Medium | Open | PRD Open Question 9; builds on `LLMAgent.Memory` |
| Chain/pipeline abstraction | Composable prompt-tool-result flows | Medium | Superseded | The orchestration frame replaces it; see `docs/superpowers/specs/2026-05-19-native-function-calling.md` |
| NATS integration | Cross-runtime messaging | Medium | Open | Comn has `Comn.Events.NATS`; wire it through `LLMAgent.EventBus` |
| Retriever/RAG | Vector store retrieval | Hard | Open | Needs an external store |
| DSL macros | deftool, defchain | Low priority | Deferred | Semantics are not stable enough yet |

Of the open rows, retiring the legacy registry and emitting Dispatcher calls
as Events unblock the most: both make the Dispatcher the one path the PRD
describes. The hub's remaining sub-projects are the consumer milestone.
