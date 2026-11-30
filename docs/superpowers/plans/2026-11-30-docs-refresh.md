# Docs refresh plan

Design: `docs/superpowers/specs/2026-11-30-docs-refresh-design.md`. Executed
natively in this session. Each task ends with the named check and a commit.

1. **ex_doc and Makefile.** Add the dep and `docs:` block to `mix.exs`;
   `make docs` target; `lint-md` list extended. Check: `make docs` runs.
2. **Doctests.** Register the five orphans; add doctests to the codecs,
   Wire, Anemos, Anemos.Events, Exec; a struct example in Turn. Check:
   `mix test test/doctest_test.exs > log`.
3. **Moduledocs.** `LLMAgent`, `Tool.Bindings`, `Tool`. Check: compiles,
   `make docs` warning-free.
4. **Guards.** `test/tcl/docs_test.tcl` with the three tests, wired into
   `test-tcl`. Written first against the current README so the next two
   tasks are driven by failures. Check: `make test-tcl`.
5. **README.** Substrate first. Check: guards pass, `make lint-md`.
6. **TRYIT and guide.** Check: `make lint-md`, `make docs`.
7. **Gaps note and PRD row.** Check: `make lint-md`, `make spec`.
8. **Whole-branch review** by a fresh Opus reviewer; fix important findings.

Review focus: every code sample in README, TRYIT and the guide must name a
function that exists with that arity; every FR id cited must exist in
`arch/prd.md`; no box-drawing characters; defaults quoted from
`config/runtime.exs`, not from memory.
