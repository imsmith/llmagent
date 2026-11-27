# arch/action-models/agent-orchestration-loop.cpn.tcl
#
# PRD flow "agent-orchestration-loop" (arch/prd.md, Action Models), lifted verbatim with
# place types resolved to arch/data-models.
# Spec: 2026-04-11-agent-orchestration-design.md. FR-AGENT-1 through FR-AGENT-5.

cpn-spec 1.0

yang import llmagent-agent-state llmagent-turn llmagent-tool-call llmagent-tuple

place prompt-received     -type llmagent-agent-state:agent-state
place agent-live          -type llmagent-agent-state:agent-state
place turn-built          -type llmagent-turn:turn
place reply-received      -type llmagent-turn:turn
place tool-call-wanted    -type llmagent-tool-call:tool-call
place tool-result         -type llmagent-tool-call:tool-call
place child-requested     -type llmagent-agent-state:agent-state
place child-result        -type llmagent-tuple:tuple
place history-appended    -type llmagent-agent-state:agent-state
place conversation-done   -type llmagent-agent-state:agent-state

transition build-turn {
  in    {prompt-received st}
  out   {turn-built {}} {agent-live $st}
  label "History plus prompt plus Loadout become a Turn"
}

transition generate {
  in    {turn-built turn}
  out   {reply-received $turn}
  label "Dispatcher.generate against the agent's performer under its Policy"
}

transition want-tool {
  in    {reply-received turn}
  out   {tool-call-wanted {}}
  label "Reply contains a tool call"
}

transition dispatch-tool {
  in    {tool-call-wanted call}
  out   {tool-result $call}
  label "Dispatcher under the agent's Policy; refused calls are results too"
}

transition spawn-child {
  in    {tool-call-wanted call}
  out   {child-requested {}} {tool-result $call}
  label "Root agent spawns a child with a narrower Loadout; a child may not"
}

transition child-finishes {
  in    {child-requested st}
  out   {child-result {}}
  label "Async child writes {agent_result, name, result} to the default space and stops"
}

transition append-history {
  in    {tool-result call} {agent-live st}
  out   {history-appended $st}
  label "Result and Event appended; durable log written"
}

transition continue {
  in    {history-appended st}
  out   {turn-built {}} {agent-live $st}
  label "Another generate with the result in history"
}

transition finish {
  in    {reply-received turn} {agent-live st}
  out   {conversation-done $st}
  label "Reply has no tool call; final message returned"
}
