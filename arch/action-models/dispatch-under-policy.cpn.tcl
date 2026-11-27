# arch/action-models/dispatch-under-policy.cpn.tcl
#
# PRD flow "dispatch-under-policy" (arch/prd.md, Action Models), lifted verbatim with
# place types resolved to arch/data-models.
# Spec: 2026-05-03-tool-discovery-design.md §4.3. FR-SUB-8, FR-SUB-9, FR-SUB-10.

cpn-spec 1.0

yang import llmagent-call llmagent-event

place call-requested      -type llmagent-call:call
place ad-resolved         -type llmagent-call:call
place policy-passed       -type llmagent-call:call
place kind-checked        -type llmagent-call:call
place adapter-found       -type llmagent-call:call
place call-refused        -type llmagent-call:call
place call-done           -type llmagent-call:call
place telemetry-emitted   -type llmagent-event:event

transition resolve {
  in    {call-requested req}
  out   {ad-resolved $req}
  label "Coordinate becomes the best Ad under the caller's fidelity floor"
}

transition refuse-no-policy {
  in    {call-requested req}
  out   {call-refused $req}
  label "No Policy on the call: refuse everything"
}

transition trust-check {
  in    {ad-resolved req}
  out   {policy-passed $req}
  label "No deny matches and an allow matches; fidelity and provenance hold"
}

transition refuse-by-policy {
  in    {ad-resolved req}
  out   {call-refused $req} {telemetry-emitted {}}
  label "Explicit deny, not allowed, fidelity too low, or provenance; recorded"
}

transition kind-check {
  in    {policy-passed req}
  out   {kind-checked $req}
  label "Requested Kind is in the Ad's kinds"
}

transition adapter-lookup {
  in    {kind-checked req}
  out   {adapter-found $req}
  label "Binding kind resolves to an adapter"
}

transition invoke-and-emit {
  in    {adapter-found req}
  out   {call-done $req} {telemetry-emitted {}}
  label "Adapter callback runs; telemetry Event carries provenance and fidelity"
}
