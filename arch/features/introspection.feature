Feature: Introspection
  A rules runtime calls tools as verbs and asks the substrate to describe
  what is advertising. The answers are statements a person or a rule can
  act on, and a slow or missing tool is an error, never a hang. PRD
  subsystem INTRO, FR-INTRO-1 through FR-INTRO-6.

  @trace(introspection:bind-verb)
  Scenario: FR-INTRO-1: a rule's verb binds to an Ad's action with its argument
    Given an Ad at resource.net with the action ping
    When a rule names RESOURCE_NET ping with the host 10.0.0.1
    Then the ping action is dispatched with host 10.0.0.1

  @trace(introspection:try-query, introspection:fall-to-action)
  Scenario: FR-INTRO-2: query is tried before action
    Given a tool declaring both the query and action Kinds
    When a rule calls that tool
    Then the query Kind is tried first
    And the action Kind is tried only if query yields

  @trace(introspection:cut-off-at-deadline)
  Scenario: FR-INTRO-3: a tool past its deadline is an error, and the dispatcher lives
    Given a tool that sleeps past the deadline
    When a rule calls that tool
    Then the rule receives an error
    And the dispatcher is still running

  @trace(introspection:describe)
  Scenario: FR-INTRO-4: describe answers with a look, a recon, and choices
    Given a tool named resource.net is advertising
    When describe is called with resource.net
    Then the statement has a look
    And the statement has a recon
    And the statement has choices

  @trace(introspection:describe-absent)
  Scenario: FR-INTRO-5: describe with Discovery stopped says so
    Given Discovery is stopped
    When describe is called with resource.net
    Then the look says no tool is advertising under that name

  @trace(introspection:list-verbs)
  Scenario: FR-INTRO-6: listing verbs shows what each one costs
    Given an attachment holding two Ads
    When its verbs are listed
    Then each verb shows its coordinate and kinds
    And each verb shows its idempotency and blast radius
