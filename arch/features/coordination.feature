Feature: Coordination
  Agents and tools hand work to each other through tuple spaces: write,
  take, read, with patterns and wildcards, and an Event for every
  mutation. PRD subsystem COORD, FR-COORD-1 through FR-COORD-5.

  @trace(tuple-space-handoff:write, tuple-space-handoff:satisfy-take)
  Scenario: FR-COORD-1: write then take empties the space
    Given an empty space named default
    When the tuple {task, 1} is written and then taken
    Then the take returns {task, 1}
    And the space is empty again

  @trace(tuple-space-handoff:satisfy-take, tuple-space-handoff:satisfy-read)
  Scenario: FR-COORD-2: a waiting take is satisfied before a waiting read
    Given one take and one read both waiting on the pattern {task, _}
    When the tuple {task, 2} is written
    Then the take is satisfied first

  @trace(supervision-and-ops:create-space, supervision-and-ops:destroy-space)
  Scenario: FR-COORD-3: a named space appears when created and disappears when destroyed
    Given no space named scratch
    When the space scratch is created
    Then scratch appears in the list of spaces
    When the space scratch is destroyed
    Then scratch no longer appears in the list of spaces

  @trace(tuple-space-handoff:write, tuple-space-handoff:satisfy-read)
  Scenario: FR-COORD-4: a write emits one Event and a read emits none
    Given a subscriber on tuple space Events
    When the tuple {task, 3} is written and then read
    Then one Event arrives for the write
    And no Event arrives for the read

  @trace(tuple-space-handoff:write, tuple-space-handoff:satisfy-take)
  Scenario: FR-COORD-5: Agents hand off through the tuple tool with a wildcard
    Given two Agents with the tuple tool in their Loadouts
    When the first Agent writes the tuple as the array ["result", "alpha", 42]
    Then the second Agent can take it with the pattern array ["result", "alpha", "_"]
