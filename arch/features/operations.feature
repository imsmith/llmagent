Feature: Operations
  The runtime starts with no configuration, finds its performers by
  Discovery, runs in its container, and restarts what dies without taking
  anything else down. PRD subsystem OPS, FR-OPS-1 through FR-OPS-5.

  @trace(supervision-and-ops:start-with-defaults)
  Scenario: FR-OPS-1: with no configuration the default performer is local and private
    Given no configuration file and no environment overrides
    When the application starts
    Then the default generate performer is a local private model server

  @trace(supervision-and-ops:restart-shim)
  Scenario: FR-OPS-2: a killed shim comes back and the runtime stays up
    Given a running discovery shim
    When the shim's process is killed
    Then the runtime stays up
    And the shim is restarted

  @trace(hub-generate-turn:route, agent-orchestration-loop:generate)
  Scenario: FR-OPS-3: a performer is found by Discovery, not by address
    Given a generate performer advertising on the network
    When an Agent, or the Hub routing a request, needs a generate performer
    Then it is found through Discovery
    And no fixed address is consulted

  @trace(supervision-and-ops:start-in-container)
  Scenario: FR-OPS-4: the release starts in its container image
    Given the release build
    When it runs in its container image
    Then the application starts

  @trace(supervision-and-ops:restart-mcp-alone)
  Scenario: FR-OPS-5: a crashed MCP connection restarts alone
    Given a crashed MCP connection
    When it restarts
    Then no Agent restarted with it
    And no Tuple space or shim restarted with it
