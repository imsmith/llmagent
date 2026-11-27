Feature: Events
  Every call, mutation and request leaves an Event on the bus; the durable
  log keeps them; subscribers and rules runtimes hear them; a rule may emit
  without echoing to itself or running away. PRD subsystem EVENT,
  FR-EVENT-1 through FR-EVENT-6.

  @trace(dispatch-under-policy:invoke-and-emit)
  Scenario: FR-EVENT-1: a completed call puts an Event on the bus
    Given any call dispatched under an allowing Policy
    When the call completes
    Then an Event with topic, type, source, id, and data is on the bus

  @trace(event-log-and-bus:append-log, event-log-and-bus:query-log)
  Scenario: FR-EVENT-2: Events survive a restart in the durable log
    Given Events emitted for the Agent alpha before a restart
    When the durable log is queried after the restart
    Then those Events are returned by agent
    And those Events are returned by time

  @trace(event-log-and-bus:deliver-to-subscriber)
  Scenario: FR-EVENT-3: a subscriber on every topic hears every Event
    Given a subscriber on the topic pattern *
    When any Event is emitted
    Then the subscriber receives it

  @trace(event-log-and-bus:fire-rule-on-topic)
  Scenario: FR-EVENT-4: an Event fires a rule with its topic as context path
    Given a rule in context tool.inotify waiting on TOOL_INOTIFY_EVENT
    When inotify emits an Event
    Then the rule fires
    And the rule's context path is the Event's topic

  @trace(event-log-and-bus:emit-from-rule)
  Scenario: FR-EVENT-5: a rule's Event names the rule and does not echo
    Given a rule that emits on system.config.network
    When the rule fires
    Then the Event's source names the rule
    And the same runtime does not fire on that Event

  @trace(event-log-and-bus:relay-under-limit, event-log-and-bus:stop-at-hop-limit)
  Scenario: FR-EVENT-6: a chain between runtimes stops at the hop limit
    Given two runtimes whose rules emit to each other
    When one rule fires
    Then the chain stops at the hop limit
    And the log says so exactly once
