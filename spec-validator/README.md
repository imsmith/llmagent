# spec-validator

A copy of `spec-validator/` from `avx-ms-sentinel` at repository commit
`52f045b` (the last commit touching the directory is `8488cae`), taken
2026-11-26. It validates the spec stack under `arch/`: the manifest, YANG
data models, `cpn-spec 1.0` action models, Gherkin features, and the
traceability between them (every place type names a YANG node, every
scenario trace names a transition, every transition is traced).

The copy is unpatched. Drift from upstream is measured with
`diff -r ~/github/avx-ms-sentinel/spec-validator spec-validator`; this
README is the only file that should differ.

llmagent runs it two ways. `make spec` validates `arch/spec-manifest.tcl`
with the manifest, parse, consistency and coverage passes; the conformance
and orphans passes bind implementation files to specs, which llmagent does
not do. `make test-tcl` runs the validator's own tcltest suite through
`test/tcl/spec_validator_suite.tcl`.

## LikeC4 pass

`lib/likec4.tcl` reads both element forms (`kind name {` and
`name = kind {`), `extend` scopes, relationships with an optional `-[kind]->`
and an optional label in either quote, and views. Element kinds are
workspace-wide: every manifest-listed file's `specification {}` is scanned
first and the union is passed to each parse. The parse pass then runs these
checks, each a hard error:

- every element kind and relationship kind used is declared;
- top-level element names are unique across the workspace;
- both ends of every relationship resolve, by full name or relative to the
  enclosing scope;
- every `view ... of X` and every `include` name resolves.

A `deployment {}` block is not modelled; a deployment-only file lists with
zero elements. The official `likec4` CLI is the reference this parser must
agree with; it is read, not installed.
