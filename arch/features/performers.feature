Feature: Performers
  Everything that does work is a Performer behind an Ad: native modules,
  MCP servers, discovered commands, and model servers found on the LAN.
  All of them are reached through the Dispatcher and nothing else. PRD
  subsystem PERF, FR-PERF-1 through FR-PERF-6.

  @trace(dispatch-under-policy:adapter-lookup)
  Scenario: FR-PERF-1: a module's declared query callbacks are what the Dispatcher calls
    Given a module that publishes an Ad declaring the query Kind
    When the module is registered and a query call is dispatched to it
    Then the module's query callback is what the Dispatcher invokes

  @trace(dispatch-under-policy:invoke-and-emit)
  Scenario: FR-PERF-2: MCP and native tools look the same from the Dispatcher
    Given an MCP tool and a native tool both registered
    When each is dispatched under an allowing Policy
    Then both pass through the Dispatcher
    And both return the same result shape
    And both emit the same Events

  @trace(tool-discovery-and-registration:evict)
  Scenario: FR-PERF-3: a dropped MCP connection takes its Ads with it
    Given a connected MCP server whose tools are in Discovery
    When the connection drops
    Then its Ads leave Discovery

  @trace(dispatch-under-policy:invoke-and-emit)
  Scenario: FR-PERF-4: the exec adapter refuses a wrong arity before executing
    Given a discovered command whose Ad declares arity two
    When a call with three arguments reaches the exec adapter
    Then the adapter refuses the call before executing
    And nothing is executed

  @trace(tool-discovery-and-registration:decode-wire, tool-discovery-and-registration:store)
  Scenario: FR-PERF-5: a model server on the LAN becomes a generate Ad by itself
    Given a llama.cpp server advertising on the LAN over mDNS
    When the mDNS shim sees the advertisement
    Then a generate Ad for that server appears in Discovery
    And no configuration file was edited

  @trace(agent-orchestration-loop:generate)
  Scenario: FR-PERF-6: a non-default client behaviour carries the generates
    Given a client behaviour other than the default
    When an Agent is started with that client and prompted
    Then the Agent's generates go through that client
