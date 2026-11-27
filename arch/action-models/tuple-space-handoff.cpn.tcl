# arch/action-models/tuple-space-handoff.cpn.tcl
#
# PRD flow "tuple-space-handoff" (arch/prd.md, Action Models), lifted verbatim with
# place types resolved to arch/data-models.
# Spec: 2026-04-10-tuple-space-design.md; 2026-04-11-agent-orchestration-design.md, "Communication Patterns". FR-COORD-1, FR-COORD-2, FR-COORD-4.

cpn-spec 1.0

yang import llmagent-tuple llmagent-pattern llmagent-event

place producer-ready      -type llmagent-tuple:tuple
place tuple-written       -type llmagent-tuple:tuple
place take-waiting        -type llmagent-pattern:pattern
place read-waiting        -type llmagent-pattern:pattern
place taken               -type llmagent-tuple:tuple
place read                -type llmagent-tuple:tuple
place mutation-event      -type llmagent-event:event

transition write {
  in    {producer-ready t}
  out   {tuple-written $t} {mutation-event {}}
  label "out: tuple stored; mutation emits an Event"
}

transition satisfy-take {
  in    {tuple-written t} {take-waiting p}
  out   {taken $t} {mutation-event {}}
  label "A waiting take wins over a waiting read; tuple removed"
}

transition satisfy-read {
  in    {tuple-written t} {read-waiting p}
  out   {read $t} {tuple-written $t}
  label "Non-destructive read; tuple stays; no Event"
}
