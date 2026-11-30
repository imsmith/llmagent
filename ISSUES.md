# Issues

Tracked here until they migrate to a real issue tracker. Newest first.

## mDNS-discovered endpoints vanish 60 seconds after start

**Filed:** 2026-10-02
**Fixed:** 2026-10-02
**Reported from:** running a long-lived gateway against a real Claude Code client

### Symptom

`priv/discovery/avahi-llama.tcl` registered each resolved host once, with a
60-second lease, and never again. `LLMAgent.Tools.Discovery` sweeps expired
leases every 30 seconds. Anything running longer than a minute therefore had
no `compute.llm.chat` ads at all: a gateway that served its first request
crashed on its second with an empty candidate list, and agento's endpoint
dropdown emptied itself the same way.

### Why it went unnoticed

Every earlier consumer was short-lived — a test, a script, a page loaded
just after boot. The shim also had no tests: it could not be sourced without
spawning `avahi-browse`.

### Resolution — 2026-10-02

The shim remembers each resolved host and re-registers all of them on a
timer (20 seconds; `AVAHI_LLAMA_RENEW_MS`) with a fresh lease. The port
adapter already turns a register for a known id into an update. A goodbye
line, or a later resolved line saying the host is not ready, withdraws the
host; a later resolved line with a different model replaces what is
remembered.

The driver moved behind an `argv0` guard and the browse command became
overridable (`AVAHI_LLAMA_BROWSE_CMD`), so the shim is now tested both ways:
`test/tcl/avahi_llama_test.tcl` against recorded `avahi-browse` output, and
`test/llmagent/discovery/avahi_llama_shim_test.exs` through `PortAdapter`
with a fake source. The second fails against the old shim.

**Not verified:** whether `avahi-browse` emits a fresh resolved line when a
running host's TXT record changes (a model swap without the advertiser
restarting). The shim does the right thing if it does.

---

## `OSProcess.alive?/1` misreads a process whose name contains `") "`

**Filed:** 2026-08-05
**Reported from:** whole-branch review of the `:exec` binding adapter

### Symptom

`LLMAgent.OSProcess.alive?/1` reads `/proc/<pid>/stat` and extracts the state
field with:

```elixir
state = stat |> String.split(") ") |> List.last() |> String.first()
```

For a process whose `comm` field contains the two-character sequence `") "` —
`comm` is attacker-controlled for any process that can `exec` or `prctl` its own
name — the split produces more pieces than expected and `List.last/1` returns a
later field of the stat line rather than the state character. `alive?/1` then
compares the wrong character against `"Z"`.

### Why it matters

`reap/2` calls `alive?/1` to decide whether to escalate from SIGTERM to SIGKILL.
A misread can go either way: a live process reported as a zombie is never
SIGKILLed and survives, holding the stdout it inherited — the exact failure
`OSProcess`'s moduledoc exists to describe.

Not currently reachable in this repo: both callers pass a pid they just spawned
themselves, from a path or shim they chose. It is a latent defect in a module
whose whole purpose is being the trustworthy last resort.

### What should change

Split on the *last* `)` rather than on the first occurrence of `") "`. The
`comm` field is the only one that can contain a `)`, and the kernel guarantees
it is parenthesised, so the last `)` in the line always terminates it —
`:binary.matches(stat, ")") |> List.last()` gives the offset to slice from.
`test/llmagent/tool/adapter/exec_test.exs` and
`test/llmagent/discovery/port_adapter_test.exs` carry copies of the same parse
in their `os_alive?/1` helpers; fix all three or extract one.

---

## Two `blast_radius` shapes coexist repo-wide

**Filed:** 2026-08-05
**PRD:** FR-SUB-1
**Reported from:** whole-branch review of the `:exec` binding adapter

### Symptom

`ToolAd.constraint.blast_radius` carries two incompatible shapes depending on
who built the ad:

```elixir
# lib/tools/file.ex — a per-action map, scope as the value
%{"read" => :local, "write" => :local, "delete" => :local}

# priv/discovery/bin-watch.tcl and LLMAgent.Tool.Adapter.Exec
%{scope: :filesystem, reversible: false}
```

The vocabularies differ too: `lib/tools/*.ex` uses `:local`, `:system` and
`:external`; the shim uses `:none`, `:filesystem` and `:system`. Nothing in
`ToolAd` or `Wire` normalises between either the shapes or the vocabularies.

### Why it matters

Any consumer reading `blast_radius` has to know which producer built the ad.
Today that costs nothing: the `lib/tools/*.ex` ads are `:module` bindings and
never reach `Exec.check_blast_radius/2`, which is the only guard that reads the
field, and that guard is an allowlist — an unrecognised shape falls to its
catch-all and refuses. So the ambiguity currently fails closed.

It stops failing closed the moment a second consumer reads the field, or a
policy layer starts filtering on it. A guard that means "deny" for one producer
and "read is safe, write is not" for another is a trap with no compile-time
signal.

### What should change

Pick one shape and normalise the other into it at the edge — `Wire` for shim
ads, `ToolAd.new/1` for in-repo ones. The `%{scope: _, reversible: _}` shape is
the one with a documented vocabulary and the one the shim already emits; the
per-action map is expressible as a per-action override alongside it.

---

## `Tools.Agent`'s `ad/0` declares actions its `perform/2` does not implement

**Filed:** 2026-08-05
**PRD:** FR-PERF-1
**Reported from:** whole-branch review of the `:exec` binding adapter

### Symptom

`lib/tools/agent.ex` advertises one set of actions and implements another:

```text
ad/0        declares:  start, stop, status
perform/2   implements: spawn, kill, list, status
```

Only `status` appears in both. An agent that selects an action from the ad and
calls it gets an unknown-action error for `start` and `stop`; the three actions
that actually work — `spawn`, `kill`, `list` — are invisible to anything
reading the ad.

### Why it matters

The ad is the contract. Everything downstream of `LLMAgent.Tools.Discovery` —
policy allow rules written per action, the tool descriptions handed to a model,
any future capability check — is built from `ad/0`, not from the module's
function heads. A policy that allows `stop` grants nothing; a policy written
against the ad cannot grant `kill` at all.

The mismatch is pre-existing and unrelated to the `:exec` work; it is filed
here because a review confirmed it and it existed in no tracker.

### What should change

Reconcile the two, in whichever direction is correct for the module's intended
API, and add a test that asserts the declared action set equals the implemented
one. That assertion generalises: it is worth running across every module with
an `ad/0`, since nothing structurally prevents the same drift elsewhere.

---

## `bin-watch.tcl` blast radius launders through a wrapper script

**Filed:** 2026-08-05
**Reported from:** reviewing whether `:filesystem` belongs in the `:exec` adapter's default allowlist

### Symptom

A script whose entire body invokes another local tool is classified as harmless,
regardless of what that tool does. Four fixtures, read by the shim:

```text
,nuke       rm -rf "$1"      :requires ["rm"]  :blast_radius {:scope :filesystem …}
,privileged sudo apt update  :requires ["apt" "sudo"]  :blast_radius {:scope :system …}
,readonly   pdfinfo "$1"     :requires ["pdfinfo"]     :blast_radius {:scope :none}
,wrapper    ,nuke "$1"       :requires []              :blast_radius {:scope :none}
```

`,wrapper` deletes a caller-chosen path. It is advertised with no dependencies,
the most permissive blast radius, and `:extraction :complete` — an explicit claim
that the reading is trustworthy.

### Why it happens

Two mechanisms compound.

1. **Blast radius is computed per file, not over the call graph.** `mutates`,
   `privileged` and `destructive` are set from membership in `MUTATION_SIGNALS`,
   `PREFIX_COMMANDS` and `DESTRUCTIVE_SIGNALS` — lists of *external* command
   names. A watched tool invoking another watched tool inherits nothing from it.
2. **Comma-prefixed names are invisible as dependencies.** The plausibility test
   in `command_position_tokens` requires a candidate to match
   `^[A-Za-z0-9_][A-Za-z0-9_.-]*$`. A leading `,` fails it, so the token is never
   recorded. Every `,`-prefixed tool in `~/bin` — which is to say the entire
   population this shim's own header warns about — cannot appear in any other
   script's `:requires`.

The second is what makes the first exploitable rather than theoretical.

### Why it matters

This fails in the dangerous direction, and it fails silently. Unlike the
`strip_noise` desync filed below, there is no unusual input involved: a wrapper
script is an ordinary thing to write, and the resulting ad claims maximum
confidence. Any consumer gating on `:blast_radius` — which is what the `:exec`
adapter's guards do — is defeated by one level of indirection.

Not currently reachable: no production caller dispatches `command.local.*`, and
`Policy` denies by default. It becomes reachable the moment a host writes a
`command.local.*` allow rule.

### What should change

Three candidates, roughly in order of cost:

1. Fix the plausibility test so tool names that are not identifiers are still
   recorded as requirements. This alone turns `,wrapper` from `:none` into
   something with a visible dependency.
2. Resolve requirements against the watched set and take the maximum blast radius
   over the call graph. Closes the transitive hole for tools this shim can see.
3. Treat `:blast_radius` as advisory ranking metadata rather than an
   authorization input, and put enforcement where it can be enforced — see the
   note in the `:exec` design doc about containment versus prediction.

(1) and (2) narrow the hole. Only (3) closes the class.

---

## `strip_noise` loses sync on an unbalanced `$(` or quote

**Filed:** 2026-08-05
**Reported from:** writing regression tests for the arithmetic-stripping fix

### Symptom

A shell line containing an unbalanced command substitution or quote — the
literal `echo "$(("` will do — causes `strip_noise` to blank the remainder of
the file. Every requirement after that point disappears:

```text
#!/bin/bash
echo "$(("        <- scanner desyncs here
ffprobe -v error x
metaflac --list y  <- neither is reported
```

`:requires` comes back empty.

### Why it happens

`strip_noise` is a context stack. Inside double quotes, `$(` pushes a `normal`
context on the assumption it opens a command substitution that will close. When
it does not, the stack never unwinds, and the next `"` in the file is read as
opening a string rather than closing one. Everything to the following quote is
treated as string body and blanked.

### Why it matters

This fails in the dangerous direction. Every other known extraction error in
this shim adds a spurious requirement; this one silently removes real ones, and
the ad still claims `:extraction :complete`.

### What should change

Either bound the substitution context to the line it opened on, or detect an
unwound stack at end of input and mark the extraction `:incomplete` rather than
reporting a confident short list. The second is cheaper and honest.

Not to be confused with the arithmetic-stripping bug fixed on 2026-08-05 — that
one was in the regex pass and is covered by `arith-strip-does-not-eat-neighbours`
in `test/tcl/bin_watch_test.tcl`. This defect is in the scanner underneath it.

---

## `Tools.Web` tests depend on a live third-party service

**Filed:** 2026-08-05
**Reported from:** full-suite run while fixing the discovery defects

### Symptom

Four tests in `test/tools/web_test.exs` fail whenever `httpbin.org` is
unreachable or rate-limiting:

```text
** (MatchError) no match of right hand side value:
    {:ok, %{output: "<html>...503 Service Temporarily Unavailable...",
            metadata: %{status: 503, url: "https://httpbin.org/get"}}}
```

Observed 2026-08-05 with httpbin returning 503 for every request.

### Why it matters

The suite cannot distinguish "the HTTP tool broke" from "someone else's server
is down", and it does not pass offline. `bypass` is already a dependency and is
used elsewhere in this repo.

### What should change

Point these four at a local `bypass` endpoint, as the other HTTP-touching tests
do. Nothing about the assertions requires a real remote host.

---

## `PortAdapter` does not reap its port children on VM exit

**Filed:** 2026-08-04
**Fixed:** 2026-08-05
**Reported from:** enabling the `bin_watch` discovery adapter

### Symptom

Every `mix run` leaves one orphaned `tclsh` process per configured discovery
adapter. Observed repeatedly during a single session:

```text
$ ps -eo pid,etimes,args | grep priv/discovery
2801487  4474  /usr/bin/tclsh .../priv/discovery/avahi-llama.tcl
2835952   911  /usr/bin/tclsh .../priv/discovery/avahi-llama.tcl
2841885   320  /usr/bin/tclsh .../priv/discovery/avahi-llama.tcl
```

Those three accumulated from three separate `mix run` invocations. The BEAM
exited; the port programs did not. They keep running, keep scanning, and keep
writing to a stdout nobody reads — which is where the familiar

```text
error writing "stdout": broken pipe
    while executing "puts "{:event :register :ad $ad}""
```

noise in the console comes from. It is not a shim bug; it is a leaked child
discovering its reader is gone.

With `bin_watch` now enabled alongside `avahi_llama`, the leak rate doubled to
two processes per run.

### Why it happens

`Port.open/2` with `:spawn_executable` does not kill the external program when
the port closes unless the program itself notices EOF on stdin and exits.
`avahi-llama.tcl` blocks on `gets` from a pipe it opened itself, and
`bin-watch.tcl` loops on `after`; neither watches stdin. When the owning
process dies the port closes, but the OS process survives.

### What should change

Two halves, and both are needed:

1. **Adapter side.** `PortAdapter` should trap exits and, on terminate, send an
   explicit kill. The portable form is to spawn under a supervising wrapper, or
   to record the OS pid (`Port.info(port, :os_pid)`) and `System.cmd("kill", ...)`
   it in `terminate/2`. Relying on port closure alone is not sufficient.
2. **Shim side.** A shim should exit when stdin closes. For a Tcl shim that
   means making stdin readable and installing a handler:

   ```tcl
   fconfigure stdin -blocking 0
   fileevent stdin readable { if {[eof stdin]} exit }
   ```

   `bin-watch.tcl` cannot do this today because its main loop is a blocking
   `after`, not an event loop. It would need `vwait` with a timer instead.

### Resolution — 2026-08-05

Both halves are in, plus a third that the original writeup missed.

- **Adapter.** `PortAdapter` records `Port.info(port, :os_pid)` at open time and
  `terminate/2` signals it — SIGTERM, 200ms grace, then SIGKILL. Covered by
  `test "kills the shim's OS process when the adapter terminates"`, which uses
  `sleep` as a shim that ignores stdin.
- **Shims.** `bin-watch.tcl` moved from a blocking `after` to an `after`-driven
  timer under `vwait`, and both it and `avahi-llama.tcl` now exit on stdin EOF.
  `avahi-llama.tcl`'s read loop became a `fileevent` so one event loop can watch
  both channels.
- **Grandchildren.** `avahi-llama.tcl` opens `|stdbuf -oL avahi-browse` as a
  command pipeline, and Tcl does not signal pipeline children on exit — so every
  run left an `avahi-browse` behind even once the shim exited correctly. 25 had
  accumulated on this host. It now kills `[pid $chan]` on the way out.

The severity was understated. Because the leaked shim holds the *inherited
stdout pipe* open, nothing reading that pipe ever sees EOF: `mix test` appeared
to hang indefinitely with no output, having actually finished. That is the same
bug, not a separate one.

`terminate/2` does not run on a brutal VM halt, which is why the shim-side EOF
watch is required rather than merely tidy.

---

## `Wire` drops the `:meta` field, losing every honesty signal

**Filed:** 2026-08-04
**Fixed:** 2026-08-05
**Reported from:** `bin-watch.tcl` conformance testing

### Symptom

`bin-watch.tcl` emits ads carrying a populated `:meta` map:

```text
:meta {:extraction :incomplete :language "bash" :no_shebang true}
```

`Wire.decode/1` accepts the line, produces a valid `%LLMAgent.ToolAd{}` — and
the struct comes back with `meta: %{}`.

### Why it matters

`:meta` is where this shim puts everything it is *unsure* about:

- `:extraction :incomplete` — `eval` or `$CMD` dispatch defeated static reading,
  so the `:requires` list is known to be short
- `:extraction :unsupported` — the file is in a language with no extractor, so
  `:requires` is empty for lack of knowledge, not lack of dependencies
- `:no_shebang true` — the tool has no shebang and runs under whatever shell
  invokes it, which is a genuine portability defect

A consumer that cannot see these treats a deliberately-empty `:requires` as a
confident "this tool has no dependencies." That inverts the meaning of the
field, and it is exactly the failure mode `:fidelity` exists to prevent.

### What should change

Carry `:meta` through `Wire.decode/1` into `ToolAd.new/1`. The field already
exists on the struct with a `%{}` default, so this is a codec gap rather than a
schema change.

### Resolution — 2026-08-05

`to_ad/1` reads `:meta` with a `%{}` fallback so shims that omit it still decode,
and `ad_to_map/1` writes it so the field survives a round trip. `normalise_value/1`
gained a list clause — EDN lists decode to plain Elixir lists, whose elements
still need walking. Three tests in `wire_test.exs` cover carry-through, the
omitted-field default, and a round trip with nested collections.

Still dropped by the codec: **`:confidence`**. Same class of gap — it is on the
struct, it is meaningful for `:speculative` ads, and `Wire` neither reads nor
writes it. Not fixed here because no shim populates it yet.

---

## `bin-watch.tcl` reports arity 0 for tools that quote their positionals

**Filed:** 2026-08-04
**Fixed:** 2026-08-05
**Reported from:** self-review after the comment/string stripping fix

### Symptom

```text
,cleantags   :actions {"run" {:arity 0 :variadic false}}   # actually takes 1
,animated?   :actions {"run" {:arity 0 :variadic false}}   # actually takes 1
```

but

```text
,create-pdf-record  :arity 1   # correct
```

### Why it happens

Arity is derived from `$1`/`$2` references in the *stripped* code, and stripping
removes double-quoted string contents. `"$1"` — the correct, quoting-safe way to
reference an argument in shell — is therefore invisible. Only the unquoted `$1`
form survives, which is the form careful scripts avoid.

This is a regression introduced by the comment/string stripping fix, not an
original defect.

### What should change

Positional parameters must be read from a pass that removes **comments and
heredocs only**, keeping string contents. Requirement extraction still needs the
fully-stripped code; the two scans want different inputs. Split them.

### Resolution — 2026-08-05

`strip_noise` takes a `keep_strings` flag; `interrogate` runs it twice and reads
positionals from `argcode` while requirements still come from `code`.

One deviation from the prescription above: **single-quoted contents stay
blanked** in both passes. `'$1'` does not expand in shell, so keeping it would
invent positionals the script never receives.

The defect was wider than filed. `:variadic` is derived from the same scan, and
`"$@"` is quoted for the same reason `"$1"` is — so *all 32* ads reported
`:variadic false`. Two now correctly report true, and the arity distribution
moved from 25 zeros to 19.

---

## `bin-watch.tcl` residual token noise

**Filed:** 2026-08-04
**Fixed:** 2026-08-05
**Reported from:** live registry inspection

### Symptom

Six of 32 ads carry tokens that are not commands:

```text
,animated?                   :missing ["byte"]
,mkpl                        :missing ["OPTIND-1", "duration", "metaflac"]
getter                       :missing ["count", "counter"]
,gen_cmd_registry            :missing ["--"]
```

`metaflac` is a real missing dependency. `byte`, `count`, `counter`,
`OPTIND-1` and `--` are not.

### Why it happens

Three distinct leaks:

- `$((OPTIND-1))` — arithmetic expansion. `(` is normalised to a segment break,
  so `OPTIND-1` lands in command position.
- `exec man -w -- $cmd` — `--` is an end-of-options marker, not a command, and
  the Tcl `exec` extractor takes the first token after `exec` plus flags.
- `local byte=$(...)` and similar — an assignment split across a command
  substitution boundary leaves a bare fragment.

All are safe-direction errors: they add spurious requirements rather than hiding
real ones. A tool is reported as needing something it does not, never the
reverse.

### What should change

- Skip arithmetic expansion `$(( ... ))` entirely rather than treating `(` as a
  separator inside it.
- Filter `--` and tokens beginning with `-` from the Tcl `exec` extractor.
- Treat `NAME=` as an assignment prefix even when the value was consumed by a
  substitution split.

### Resolution — 2026-08-05

All six tokens are gone; `:missing` now carries only `yt`, `metaflac` and
`dns-sd`, which are genuinely absent from this host. Two of the three diagnoses
above were wrong, so the fixes differ from what was prescribed:

- **Arithmetic — confirmed, and the cause of four tokens, not one.** `byte`,
  `count` and `counter` were attributed to assignment-splitting; they are all
  `$(( ))` and `(( ))` operands, exactly like `OPTIND-1`. `strip_noise` now
  consumes `$(( ... ))` with paren-depth tracking, because only the scanner
  knows whether a `$((` sits inside quotes — `"$((count + 1))"` was otherwise
  left as the half-stripped fragment `(count + 1`. A line-anchored regex pass
  catches the bare `(( ))` command form.
- **`--` does not come from the `exec` extractor.** That regex cannot capture
  it — the capture class requires a leading alphanumeric. It comes from the
  explicit dependency-check scan, whose class *does* include `-`, matching
  `type -t -- "$c"` in `,gen_cmd_registry`. Tokens starting with `-` are now
  filtered there.
- **There is no assignment-splitting leak.** `duration` came from `${duration}`:
  `{` and `}` normalise to segment breaks, severing the name from its `$` and
  stranding it in command position. Brace parameter expansions are now stripped.

Both regex passes are `-line` anchored. An unanchored `.*?` reaches across
newlines, so an unpaired `$((` would delete every command up to the next `))` —
under-reporting requirements, which is the one direction this shim must not
fail in. See the separate `strip_noise` desync entry for a case that still does.

Covered by 18 tests in `test/tcl/bin_watch_test.tcl`; the shim is now sourceable
(its driver is behind an `argv0` guard) so its procs can be tested directly.

---

## mDNS-discovered endpoints are write-only when `llmagent` runs standalone

**Filed:** 2026-08-04
**Reported from:** as-built architecture review

### Symptom

The discovery path is fully wired and runs in production:
`priv/discovery/avahi-llama.tcl` → `PortAdapter` → `Wire` →
`Tools.Discovery.register/1`. Ads with coordinate `compute.llm.chat` are
registered correctly.

Nothing in `llmagent`'s own `lib/` ever consumes one.

- `LLMAgent.ex`'s dispatch helpers branch on `query`/`act`/`compute`/`spawn`.
  There is no `:generate` branch.
- The agent's LLM call uses `llm_client` with the `api_host` from its start
  opts, not `Dispatcher.generate` against a discovered ad.
- `grep compute.llm.chat` across `lib/` hits the shim and three test files.

The only production consumer is in the *other* repo:
`AgentoWeb.Discovery.Endpoints` projects the ads into agento's new-agent
dropdown.

### Consequence

Standalone `llmagent` advertises endpoints it never dials. The feature is
end-to-end functional only when agento is the host — which is also the only
place `:discovery_adapters` is configured with `Application.app_dir/2` paths
that survive being a dependency.

### What should change

Either add a `:generate` dispatch branch so standalone llmagent can use what it
discovers, or document that discovery is a service llmagent provides to hosts
rather than something it consumes.

### Partial resolution — 2026-08-05

The `:exec` binding adapter (`LLMAgent.Tool.Adapter.Exec`, registered in
`LLMAgent.Tool.Bindings`) makes discovered `command.local.*` ads from
`priv/discovery/bin-watch.tcl` consumable through
`LLMAgent.Tool.Dispatcher.act/5`. The original complaint — "advertises
endpoints it never dials" — no longer holds for that half of discovery: a
locally discovered command is now dispatchable end to end, subject to
`LLMAgent.Tool.Policy` (deny-by-default) and the adapter's own refusal guards.
(`act/5` is `act(ad_or_coord, action, args, idempotency_key, opts)` — the
options go fifth, after an explicit `nil` key.)

**Not resolved:** the mDNS `compute.llm.chat` ads are untouched. There is
still no `:generate` dispatch branch in `LLMAgent.ex`, and the agent's LLM
call still goes through `llm_client`/`api_host` rather than
`Dispatcher.generate` against a discovered ad. The original symptom and
consequence stand as written for that ad kind — this entry stays open.

### Partial resolution — 2026-10-02

A discovered `compute.llm.chat` ad is now dialable through
`LLMAgent.Tool.Dispatcher.generate/4` with a `%{turn: %LLMAgent.Turn{}}`
argument: streaming, tool calls, usage, under a `%Policy{}`.
`scripts/hub_probe.exs` does exactly this against an mDNS-discovered ad, and
`test/llmagent/tool/generate_turn_dispatch_test.exs` covers it with a fake
performer.

**Not resolved:** `LLMAgent`'s own agent loop is unchanged. It still calls
`llm_client` with the `api_host` from its start opts and never consults a
discovered ad. That part of the original symptom stands.

---

## Two of the seven canonical kinds are declared by nothing

**Filed:** 2026-08-04
**Reported from:** as-built architecture review

### Symptom

`Kinds.init_registry/0` seeds seven canonical kinds. The twelve native tools
cover five: `query`, `action`, `compute`, `stream`, `spawn`.

- **`:coordinate`** is declared by no tool at all — including
  `LLMAgent.Tools.TupleSpace`, whose own legacy coordinate is
  `function.coordination.tuplespace` and which declares `Query` + `Action`.
- **`:generate`** is declared by no native tool; it exists solely for discovered
  mDNS ads.

Separately, **`:stream` is unreachable from a prompt**. `llmagent.ex:374`
refuses it outright:

> stream tools cannot be invoked through the prompt/response loop; use
> `Dispatcher.subscribe/5` directly

`Tools.Inotify` is the only `:stream` tool, and nothing in `lib/` makes that
direct call. It is reachable only from tests.

### What should change

Decide whether these kinds are aspirational or live. If live, `TupleSpace`
should declare `:coordinate` and something in `lib/` should subscribe to a
`:stream` tool. If aspirational, say so in `Kinds`' moduledoc so the seven-kind
registry is not read as seven working kinds.

---

## Documentation drift in `README.md` and `arch/`

**Filed:** 2026-08-04
**Reported from:** as-built architecture review

### Symptom

- README's ASCII diagram says **"10 Tools"**; `Builtins.register_all/0`
  registers **12**.
- README's supervision tree omits `LLMAgent.Tools.Discovery` and
  `LLMAgent.Discovery.AdapterSupervisor`, both started by `Application.start/2`.
- `arch/analysis-design-vs-implementation-vs-openclaw.md` (dated 2026-02-15)
  lists tuple space, the `Memory` behaviour, the `LLMClient` behaviour
  abstraction, and tool access control as "not implemented". All four exist:
  `lib/llmagent/tuple_space/`, `LLMAgent.Memory` + `Memory.ETS`,
  `LLMAgent.LLMClient` + `LLMClient.OpenAI`, `LLMAgent.Tool.Policy`.
- The `arch/` "remaining gaps" note describes per-tool migration to `ad/0` as
  in progress. All 12 builtins implement `ad/0` today — `register_all/0` calls
  `mod.ad()` on every one, so a non-migrated tool would crash boot. What has
  *not* happened is retirement of the legacy path: all 12 still carry the
  deprecated `perform/2`, the legacy `LLMAgent.Tools` persistent_term registry
  is still live and is still what agento reads via `Tools.all/0`, and
  `LLMAgent.ex` still holds the `@legacy_coordinate` map.

### What should change

The dated analysis document is defensible as a historical record — it carries
its date. The README counts are not. Fix the tool count and the supervision
tree, and reword the migration note to say "registry retirement" rather than
"migrations", since `ad/0` adoption is complete.

### Partial resolution — 2026-08-05

README's diagram, tools table, supervision tree, and test-count line now say
12, and the supervision tree lists `LLMAgent.Tools.Discovery` and
`LLMAgent.Discovery.AdapterSupervisor`. Both README symptoms above are fixed.

**Not resolved:** `arch/analysis-design-vs-implementation-vs-openclaw.md` was
not touched — this task's scope was `README.md` and `ISSUES.md` only. The
stale "not implemented" claims and the "migrations in progress" wording in
that file still stand and still need the rewording described above.

---

## MCP tools register with the legacy registry, not Discovery

**Filed:** 2026-11-26
**PRD:** FR-PERF-3, FR-SUB-8
**Reported from:** PRD drift pass

### Symptom

`LLMAgent.MCP.Connection` registers each discovered MCP tool with the
pre-substrate registry:

```elixir
# lib/llmagent/mcp/connection.ex
Enum.each(entries, fn {atom, _} -> Tools.register(atom, ToolProxy) end)
```

No `%ToolAd{}` is produced and nothing reaches `LLMAgent.Tools.Discovery`.
An MCP tool is therefore invisible to a Discovery query, to a rules runtime
attached through `LLMAgent.Anemos`, and to `describe/1`. It is reachable only
through the agent loop's legacy fallback:

```elixir
# lib/LLMAgent.ex, dispatch_tool/4
{:error, %ErrorStruct{reason: "dispatch_failed"}} ->
  # Discovery returned :not_found — fall back to legacy Tools registry.
  legacy_dispatch(tool, action, args)
```

`legacy_dispatch/3` calls `tool_module.perform/2` directly. It does not pass
`LLMAgent.Tool.Dispatcher`, so no `%Policy{}` is consulted and no dispatcher
telemetry is emitted for the call.

### Why it matters

FR-PERF-3 says an MCP connection's tools are registered with Discovery on
connect and removed on disconnect. FR-SUB-8 says the Dispatcher is the single
trust and observability choke point with no bypass. The fallback is a bypass:
an MCP tool named in `allowed_tools` is called with no Policy decision and no
Event from the Dispatcher. The 2026-04-10 MCP spec predates the substrate and
chose this path deliberately; the 2026-05-03 discovery spec said the legacy
path goes when the last tool migrates. MCP is the last tool.

### What should change

`Connection` builds one `%ToolAd{}` per MCP tool (coordinate under the
server's namespace, kind `:action` at minimum, binding `{:mcp, {server_ref,
tool_name}}`, fidelity `:authoritative`, lease `:permanent`) and registers it
with `Discovery`; `disconnect/1` removes them. The `:mcp` binding adapter the
discovery spec names in §4.2 routes through `ToolProxy`. Once that lands,
`legacy_dispatch/3` and `LLMAgent.Tools` have no remaining callers and go,
closing the Open Question 8 row of the PRD's Release Plan.

---

## Agents pin a generate performer and carry a whitelist, not a Policy

**Filed:** 2026-11-26
**PRD:** FR-PERF-5, FR-AGENT-1
**Reported from:** PRD drift pass

### Symptom

Agent state in `lib/LLMAgent.ex` is:

```elixir
name:, role:, model:, api_host:, llm_client:, memory:, history:,
parent:, allowed_tools:, parent_ref:
```

Two things disagree with the PRD's `AgentState` sketch.

The generate performer is `api_host` plus `llm_client`, fixed at start from
`opts` or application config (`@default_api_host`). The agent never resolves
a `compute.llm.chat` Ad from Discovery, so the mDNS shim's work is unused by
agents. This extends the entry "mDNS-discovered endpoints are write-only when
`llmagent` runs standalone", whose partial resolution of 2026-10-02 gave the
hub `Dispatcher.generate` but left the agent loop on its pinned host.

Authority is `allowed_tools :: [atom] | :all`. On every tool call,
`dispatch_tool/4` converts it with `allowed_tools_to_policy/1` and
`Policy.from_legacy_or_struct/1` into a `%Policy{}`. The Policy is derived,
per call, from a whitelist; it is not the agent's own state, cannot carry
deny rules, a fidelity floor, or a provenance filter, and `:all` becomes
`allow: ["*"]`.

### Why it matters

FR-PERF-5 says an LLM endpoint is a generate performer discovered on the
network and never pinned in configuration. FR-AGENT-1 says an Agent holds a
Policy and dispatches under it. Because the Policy is rebuilt from a
coordinate whitelist on each call, a parent's fidelity and provenance limits
never exist to pass on, which is the authority floor the MRD requires to come
first. (Whether a child's whitelist is even narrowed is the next entry.)

### What should change

Agent state carries `policy: %Policy{}` and `performer: coordinate`. Start
options accept a `%Policy{}` directly and `allowed_tools` becomes a
deprecated convenience that builds one. The generate step resolves the
performer coordinate through `Dispatcher.generate/4` under the agent's
Policy, which is the path the hub already takes; `api_host` and `llm_client`
survive only as the default performer's binding when Discovery has no
generate Ad. Spawning intersects the child's requested Policy with the
parent's, never widening (FR-AGENT-4).

---

## Spawn gives a child exactly the tools it asks for

**Filed:** 2026-11-26
**PRD:** FR-AGENT-4
**Reported from:** PRD drift pass (whole-branch review)

### Symptom

`LLMAgent.Tools.Agent.perform("spawn", ...)` in `lib/tools/agent.ex` starts
the child with the `tools` list from the spawn arguments as its
`allowed_tools`. Nothing intersects that list with the parent's
`allowed_tools`. A root agent restricted to `[:file]` can spawn a child with
`tools: ["bash", "net"]` and the child gets both.

### Why it matters

FR-AGENT-4 says a child's Loadout is a subset of its parent's and spawning
never widens it. The 2026-04-11 agent orchestration spec enforces spawn
depth (a child cannot spawn) but says nothing about narrowing, so this is a
gap in the design that the PRD closes from the MRD's authority requirement,
not a regression. Until it is closed, the spawn tool is a privilege
escalation for any performer that can ask for it.

### What should change

`spawn` computes the child's Loadout as the intersection of the requested
tools and the parent's, and refuses the spawn, naming the excess, when the
request asks for more. When agents carry a `%Policy{}` (see "Agents pin a
generate performer and carry a whitelist, not a Policy"), the same rule
applies to the Policy: deny rules are inherited, allow rules are
intersected, and the fidelity floor and provenance filter are at least as
strict as the parent's.

---

## Nine anemos tests expect tuple errors; the locked anemos returns ErrorStruct

**Filed:** 2026-11-26
**Reported from:** full `mix test` in a fresh worktree after `mix deps.get`

### Symptom

With `deps/anemos` at the locked revision `18a2428` ("removed tag lock on
comn"), every verb failure reaches a rule as
`%Comn.Errors.ErrorStruct{code: "anemos.runtime/verb_failed", message:
"FUNCTION_TEST_DOUBLE::double failed: :unknown_tool"}`. Nine tests in
`test/llmagent/anemos_test.exs` and `test/llmagent/anemos/events_test.exs`
still match the bare tuples `{:unknown_tool, name}`, `{:tool_crashed, mod}`
and friends:

```text
Result: 699/708 passed (130/130 doctests, 569/578 tests)
Failed: 9 tests
```

The checkout in `~/github/llmagent` passes because its `deps/anemos` was
compiled before the anemos change; a fresh fetch at the same lock reproduces
the failure. `lib/` is not involved: the branch that found this changed only
documentation.

### Why it matters

The suite is red on every clean clone, which hides any new failure. The
PRD's FR-INTRO-3 says a tool failure returns to the rule as an error without
harming the dispatcher; the behaviour still holds, only its shape changed,
so this is a test-contract break, not a requirement break.

### What should change

Decide which shape is the contract. If anemos's ErrorStruct is, the nine
assertions match on `code: "anemos.runtime/verb_failed"` and the original
reason in `message`. If the tuples are, `LLMAgent.Anemos.Tools` unwraps the
struct at the attachment boundary. Either way, pin the decision in the
anemos-verbs spec's Rulings section.

---

## Dispatcher calls are telemetry, not Events

**Filed:** 2026-11-30
**Reported from:** docs refresh (Project 4)
**PRD:** FR-EVENT-1, FR-SUB-8

### Symptom

`LLMAgent.Tool.Dispatcher` records every call with `:telemetry.execute/3`
on `[:llmagent, :tool, kind]`. It emits a bus Event only for
`tool.pending_approval`. The `tool.{name}` `:invocation` Events in the README
table come from the agent loop in `lib/LLMAgent.ex`, so a tool reached
directly through the Dispatcher, from the hub path, from a rule, or from
iex, leaves nothing in `LLMAgent.EventLog` or `LLMAgent.DurableLog`.

### Why it matters

FR-EVENT-1 says every action in the substrate emits an Event onto the bus,
and FR-SUB-8 says every call is recorded. A rules runtime attached through
`LLMAgent.Anemos.Events` cannot hear a dispatch that did not come from an
agent, and the durable log is not the complete record the PRD describes.

### What should change

Emit a `tool.{coordinate}` `:invocation` Event from the Dispatcher's
telemetry point, carrying the same fields, and drop the duplicate emit from
the agent loop once the legacy registry is retired. Until then the docs say
which calls are Events and which are telemetry.

---

## `describe/1` raises when Discovery is down

**Filed:** 2026-11-30
**Reported from:** docs refresh (Project 4) review
**PRD:** FR-INTRO-5

### Symptom

`LLMAgent.Anemos.describe/1` calls `LLMAgent.Tools.Discovery.find_all/1`,
which reads the registry's named ETS table directly. When the Discovery
process is not running the table does not exist and the read raises
`ArgumentError`; the `case ... _ -> []` around the call does not catch it.

### Why it matters

FR-INTRO-5 says describe answers truthfully when Discovery is unavailable,
saying no tool is advertising under that name. The release row for
introspection said Done against this requirement.

### What should change

Rescue the missing table in `find_all/1` (or in `describe/1`) and return
the "no tool is advertising" answer.

---

## Four Bindings named in FR-SUB-7 do not ship

**Filed:** 2026-11-30
**Reported from:** docs refresh (Project 4) review
**PRD:** FR-SUB-7

### Symptom

FR-SUB-7 says module, process, remote, HTTP, MCP and exec adapters ship.
`LLMAgent.Tool.Bindings.init_registry/0` seeds `:module`, `:openai_chat`
and `:exec`. There is no process, remote, HTTP or MCP adapter; MCP tools
reach the agent through `LLMAgent.MCP.ToolProxy` and the legacy registry.

### Why it matters

A release row says the extension model is Done against a requirement that
names adapters nobody can call. A reader of the PRD expects an HTTP or MCP
Binding to exist as data and finds neither.

### What should change

Either ship the adapters or reword FR-SUB-7 to name the three that exist
and move the rest to the design. The substrate release row already says
"drift open".
