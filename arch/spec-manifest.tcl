spec-manifest 1.0

yang {
  llmagent-types        arch/data-models/llmagent-types.yang
  llmagent-ad           arch/data-models/llmagent-ad.yang
  llmagent-policy       arch/data-models/llmagent-policy.yang
  llmagent-call         arch/data-models/llmagent-call.yang
  llmagent-turn         arch/data-models/llmagent-turn.yang
  llmagent-stream-event arch/data-models/llmagent-stream-event.yang
  llmagent-tool-call    arch/data-models/llmagent-tool-call.yang
  llmagent-event        arch/data-models/llmagent-event.yang
  llmagent-tuple        arch/data-models/llmagent-tuple.yang
  llmagent-pattern      arch/data-models/llmagent-pattern.yang
  llmagent-agent-state  arch/data-models/llmagent-agent-state.yang
}

cpn {
  dispatch-under-policy           arch/action-models/dispatch-under-policy.cpn.tcl
  hub-generate-turn               arch/action-models/hub-generate-turn.cpn.tcl
  tool-discovery-and-registration arch/action-models/tool-discovery-and-registration.cpn.tcl
  agent-orchestration-loop        arch/action-models/agent-orchestration-loop.cpn.tcl
  tuple-space-handoff             arch/action-models/tuple-space-handoff.cpn.tcl
  introspection                   arch/action-models/introspection.cpn.tcl
  event-log-and-bus               arch/action-models/event-log-and-bus.cpn.tcl
  supervision-and-ops             arch/action-models/supervision-and-ops.cpn.tcl
}

likec4 {
  component-turn-codecs-as-built    arch/diagrams/component-turn-codecs-as-built.c4
  component-anemos-as-built         arch/diagrams/component-anemos-as-built.c4
  context-llmagent-as-built         arch/diagrams/context-llmagent-as-built.c4
  container-llmagent-as-built       arch/diagrams/container-llmagent-as-built.c4
  component-agent-runtime-as-built  arch/diagrams/component-agent-runtime-as-built.c4
  component-tool-substrate-as-built arch/diagrams/component-tool-substrate-as-built.c4
  component-native-tools-as-built   arch/diagrams/component-native-tools-as-built.c4
  component-tuple-space-as-built    arch/diagrams/component-tuple-space-as-built.c4
  component-mcp-client-as-built     arch/diagrams/component-mcp-client-as-built.c4
  deployment-llmagent-as-built      arch/diagrams/deployment-llmagent-as-built.c4
  llmagent-as-specified             arch/diagrams/llmagent-as-specified.c4
}

gherkin {
  tool-substrate arch/features/tool-substrate.feature
  performers     arch/features/performers.feature
  introspection  arch/features/introspection.feature
  turns          arch/features/turns.feature
  coordination   arch/features/coordination.feature
  agents         arch/features/agents.feature
  events         arch/features/events.feature
  operations     arch/features/operations.feature
}

# llmagent binds no implementation files; the parser requires the section.
implementation {}
