Feature: Test feature for validation

  Background:
    Given the system is initialized

  @trace(testnet:process_event)
  Scenario: Process a normal event
    Given a valid session
    When an event arrives
    Then the event is processed

  @trace(testnet:handle_error)
  Scenario: Handle critical error
    Given an event with severity "critical"
    When the event is evaluated
    Then it is routed to error handling

  @trace(testnet:process_event, testnet:handle_error)
  Scenario Outline: Event routing by severity
    Given an event with severity "<severity>"
    When the event is evaluated
    Then it is routed to "<destination>"

    Examples:
      | severity | destination |
      | low      | processed   |
      | critical | error       |
