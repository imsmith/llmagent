# arch/action-models/supervision-and-ops.cpn.tcl
#
# The runtime looking after itself: starting with defaults and in its
# container, restarting a dead shim or MCP connection without taking
# anything else down, creating and destroying tuple spaces, and giving a
# restarted Agent its history back. Written from the PRD Operational,
# Coordination and Agents criteria; every transition label quotes the
# criterion it realises.
# Spec: 2026-04-10-tuple-space-design.md; 2026-04-11-agent-orchestration-design.md; 2026-05-07-mdns-llm-discovery.md. FR-OPS-1, FR-OPS-2, FR-OPS-4, FR-OPS-5, FR-COORD-3, FR-AGENT-5.

cpn-spec 1.0

yang import llmagent-agent-state llmagent-ad llmagent-tuple

place boot-requested      -type llmagent-agent-state:supervised-child
place runtime-up          -type llmagent-agent-state:supervised-child
place default-performer   -type llmagent-ad:ad
place child-dead          -type llmagent-agent-state:supervised-child
place child-restarted     -type llmagent-agent-state:supervised-child
place space-requested     -type llmagent-tuple:space
place space-live          -type llmagent-tuple:space
place space-gone          -type llmagent-tuple:space
place agent-restarting    -type llmagent-agent-state:agent-state
place agent-restored      -type llmagent-agent-state:agent-state

transition start-with-defaults {
  in    {boot-requested b}
  out   {runtime-up $b} {default-performer {}}
  label "No configuration: the application starts and the default performer is a local private model server"
}

transition start-in-container {
  in    {boot-requested b}
  out   {runtime-up $b}
  label "The release build runs in its container image and the application starts"
}

transition restart-shim {
  in    {child-dead c}
  out   {child-restarted $c}
  label "A running shim's process is killed: the runtime stays up and the shim is restarted"
}

transition restart-mcp-alone {
  in    {child-dead c}
  out   {child-restarted $c}
  label "A crashed MCP connection restarts and no Agent, Tuple space, or shim restarted with it"
}

transition create-space {
  in    {space-requested s}
  out   {space-live $s}
  label "A named space is created and appears when spaces are listed"
}

transition destroy-space {
  in    {space-live s}
  out   {space-gone $s}
  label "A named space is destroyed and no longer appears when spaces are listed"
}

transition restore-history {
  in    {agent-restarting a}
  out   {agent-restored $a}
  label "An Agent with three messages of history is killed and restarted under the same name; its history has three messages"
}
