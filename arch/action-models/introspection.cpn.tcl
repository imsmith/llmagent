# arch/action-models/introspection.cpn.tcl
#
# A rules runtime (anemos) calling llmagent tools as verbs, and the
# describe and list verbs that tell a caller what is advertising. Written
# from the PRD Introspection criteria; every transition label quotes the
# criterion it realises.
# Spec: 2026-10-02-anemos-verbs-design.md; 2026-10-02-anemos-describe-design.md. FR-INTRO-1 through FR-INTRO-6.

cpn-spec 1.0

yang import llmagent-call llmagent-ad

place rule-request        -type llmagent-call:call
place verb-bound          -type llmagent-call:call
place query-tried         -type llmagent-call:call
place verb-result         -type llmagent-call:call
place verb-error          -type llmagent-call:call
place describe-asked      -type llmagent-ad:describe-request
place statement           -type llmagent-ad:statement
place verbs-listed        -type llmagent-ad:verb-listing

transition bind-verb {
  in    {rule-request req}
  out   {verb-bound $req}
  label "A rule names RESOURCE_NET ping with a host; the ping action is dispatched with that argument"
}

transition try-query {
  in    {verb-bound req}
  out   {query-tried $req}
  label "A tool declaring query and action: the query Kind is tried first"
}

transition fall-to-action {
  in    {query-tried req}
  out   {verb-result $req}
  label "Action only if query yields"
}

transition cut-off-at-deadline {
  in    {verb-bound req}
  out   {verb-error $req}
  label "A tool that sleeps past the deadline: the rule receives an error and the dispatcher keeps running"
}

transition describe {
  in    {describe-asked req}
  out   {statement {}}
  label "describe answers with a look, a recon, and choices"
}

transition describe-absent {
  in    {describe-asked req}
  out   {statement {}}
  label "Discovery stopped: the look says no tool is advertising under that name"
}

transition list-verbs {
  in    {describe-asked req}
  out   {verbs-listed {}}
  label "Each verb shows coordinate, kinds, idempotency, and blast radius"
}
