# arch/action-models/event-log-and-bus.cpn.tcl
#
# What happens to an Event after it is emitted: appended to the durable
# log, delivered to subscribers, handed to a rules runtime with the topic
# as context path, and emitted back by a rule without echo or runaway.
# Written from the PRD Events criteria; every transition label quotes the
# criterion it realises.
# Spec: 2026-10-02-anemos-events-design.md; arch/durablelog-plan.md. FR-EVENT-2 through FR-EVENT-6.

cpn-spec 1.0

yang import llmagent-event

place event-emitted       -type llmagent-event:event
place event-logged        -type llmagent-event:event
place log-written         -type llmagent-event:log-entry
place log-answer          -type llmagent-event:log-entry
place subscriber-held     -type llmagent-event:subscription
place event-delivered     -type llmagent-event:event
place rule-fired          -type llmagent-event:event
place rule-emitted        -type llmagent-event:event
place chain-stopped       -type llmagent-event:event

transition append-log {
  in    {event-emitted e}
  out   {log-written {}} {event-logged $e}
  label "Events emitted before a restart are in the durable log after it"
}

transition query-log {
  in    {log-written entry}
  out   {log-answer $entry} {log-written $entry}
  label "The durable log is queried; Events are returned by agent and by time"
}

transition deliver-to-subscriber {
  in    {event-logged e} {subscriber-held sub}
  out   {event-delivered $e} {event-logged $e} {subscriber-held $sub}
  label "A subscriber on every topic receives any Event emitted"
}

transition fire-rule-on-topic {
  in    {event-delivered e}
  out   {rule-fired $e}
  label "A rule in context tool.inotify waiting on TOOL_INOTIFY_EVENT fires with the topic as its context path"
}

transition emit-from-rule {
  in    {rule-fired e}
  out   {rule-emitted {}}
  label "The Event's source names the rule and the same runtime does not fire on it"
}

transition relay-under-limit {
  in    {rule-emitted e}
  out   {event-emitted $e}
  label "A rule's Event is an Event: logged and delivered like any other, and another runtime's rule may fire on it while the hop limit holds"
}

transition stop-at-hop-limit {
  in    {rule-emitted e}
  out   {chain-stopped $e}
  label "Two runtimes whose rules emit to each other: the chain stops at the hop limit and the log says so once"
}
