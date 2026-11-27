Feature: Agents
  An Agent is a supervised loop around a generate performer: it builds
  Turns from its history, dispatches the tool calls the performer asks for
  under its own Policy, spawns children with narrower Loadouts, and
  survives a restart with its history. PRD subsystem AGENT, FR-AGENT-1
  through FR-AGENT-6.

  @trace(agent-orchestration-loop:want-tool, agent-orchestration-loop:dispatch-tool, dispatch-under-policy:refuse-by-policy, agent-orchestration-loop:append-history)
  Scenario: FR-AGENT-1: a refused tool call is still a result in the history
    Given an Agent whose Policy denies resource.proc
    When its performer requests a resource.proc call
    Then the Dispatcher refuses the call
    And the refusal is appended to the Agent's history

  @trace(agent-orchestration-loop:spawn-child)
  Scenario: FR-AGENT-2: a child may not spawn
    Given a child Agent spawned by a root Agent
    When the child tries to spawn
    Then it is refused because it is a child

  @trace(agent-orchestration-loop:child-finishes)
  Scenario: FR-AGENT-3: an asynchronous child leaves its result as a tuple and goes
    Given a root Agent that spawns a child asynchronously
    When the child finishes
    Then its result is a tuple in the default space
    And the child process is gone

  @trace(agent-orchestration-loop:spawn-child)
  Scenario: FR-AGENT-4: a child's Loadout is never wider than its parent's
    Given a parent Agent whose Loadout lacks resource.net
    When it spawns a child asking for resource.net
    Then the child's Loadout still lacks resource.net

  @trace(supervision-and-ops:restore-history)
  Scenario: FR-AGENT-5: a restarted Agent keeps its history
    Given an Agent with three messages of history
    When it is killed and restarted under the same name
    Then its history has three messages

  @trace(agent-orchestration-loop:build-turn, agent-orchestration-loop:generate)
  Scenario: FR-AGENT-6: Agents keep their own performer and history
    Given two Agents started with different generate performers
    When each is prompted
    Then each generate goes to that Agent's own performer
    And neither Agent's Turn contains the other's history

  @trace(agent-orchestration-loop:continue)
  Scenario: agent-orchestration-loop: a tool result leads to another generate
    Given an Agent whose performer requested a tool call that was dispatched
    When the result is appended to the history
    Then the Agent generates again with the result in its history

  @trace(agent-orchestration-loop:finish)
  Scenario: agent-orchestration-loop: a reply with no tool call ends the conversation
    Given an Agent mid-conversation
    When the performer's reply contains no tool call
    Then the reply is returned as the final message
    And the loop stops
