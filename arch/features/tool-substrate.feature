Feature: Tool substrate
  Tools describe themselves with an Ad. Discovery holds the Ads and ranks
  them; a Policy carried by the caller decides what may be called, deny by
  default; the Dispatcher is the one path from a call to a Performer, and
  every call leaves an Event. PRD subsystem SUB, FR-SUB-1 through FR-SUB-12.

  @trace(tool-discovery-and-registration:register-direct)
  Scenario: FR-SUB-1: a native tool's Ad carries every layer
    Given the native tool at resource.net is registered
    When its Ad is read from Discovery
    Then the Ad has coordinate resource.net
    And the Ad lists its kinds and a binding
    And the Ad has operational, constraint, and affordance layers

  @trace(dispatch-under-policy:resolve)
  Scenario: FR-SUB-2: a prefix query returns every match, ranked
    Given three Ads registered under resource.net.ping, resource.net.dns, and resource.net.route
    When the Dispatcher resolves a call to resource.net.*
    Then all three Ads are candidates, in rank order
    And none is merged with another, and the one chosen is recorded on the Call

  @trace(dispatch-under-policy:resolve)
  Scenario: FR-SUB-3: an authoritative Ad outranks a trained one
    Given an authoritative Ad and a trained Ad both at resource.net
    When the Dispatcher resolves a call to resource.net
    Then the authoritative Ad ranks first and is the one resolved

  @trace(tool-discovery-and-registration:register-direct, tool-discovery-and-registration:announce, tool-discovery-and-registration:validate-announced)
  Scenario: FR-SUB-4: direct and announced registration produce the same Ad but for lease
    Given an Ad registered directly by a trusted caller
    And the same Ad announced through the Tuple space by an untrusted party
    When both are stored in Discovery
    Then the two stored Ads differ only in their lease

  @trace(tool-discovery-and-registration:store, tool-discovery-and-registration:evict)
  Scenario: FR-SUB-5: a subscriber hears added and removed, then nothing
    Given a subscriber on resource.*
    When an Ad for resource.net is added and then removed
    Then the subscriber hears added and then removed
    And after the subscriber exits it hears nothing more

  @trace(dispatch-under-policy:kind-check)
  Scenario: FR-SUB-6: a Kind registered as data is callable without a release
    Given a new Kind named observe registered as data
    And an Ad that declares observe
    When a call of Kind observe is dispatched to that Ad
    Then the kind check passes without a runtime release

  @trace(dispatch-under-policy:adapter-lookup)
  Scenario: FR-SUB-7: a Binding adapter registered as data is reachable
    Given a new Binding adapter registered as data under the kind socket
    And an Ad whose binding kind is socket
    When a call to that Ad is dispatched
    Then the Dispatcher reaches the socket adapter

  @trace(dispatch-under-policy:resolve, dispatch-under-policy:trust-check, dispatch-under-policy:kind-check, dispatch-under-policy:adapter-lookup, dispatch-under-policy:invoke-and-emit)
  Scenario: FR-SUB-8: a permitted call runs the Dispatcher stages in order
    Given a Policy that allows resource.net
    When a query call to resource.net ping is dispatched under that Policy
    Then resolve, trust check, kind check, adapter lookup, invoke, and telemetry happen in that order
    And an Event records the call

  @trace(dispatch-under-policy:refuse-by-policy)
  Scenario: FR-SUB-9: an explicit deny beats an allow
    Given a Policy that allows resource.* and denies resource.net
    When a call to resource.net ping is dispatched under that Policy
    Then the call is refused as explicit_deny
    And no adapter is invoked

  @trace(dispatch-under-policy:refuse-no-policy)
  Scenario: FR-SUB-10: a call with no Policy is refused
    Given a call to resource.net ping with no Policy attached
    When it is dispatched
    Then the call is refused as no_policy

  @trace(dispatch-under-policy:refuse-by-policy)
  Scenario: FR-SUB-11: blast radius is reported to the Policy, not decided on
    Given an Ad whose action deploy declares an external blast radius
    And a Policy with no rule that allows that coordinate
    When a call to deploy is dispatched under that Policy
    Then the call is refused by the Policy
    And the refusal reports the external blast radius without having decided on it

  @trace(tool-discovery-and-registration:decode-wire)
  Scenario: FR-SUB-12: an incomplete extraction stays marked incomplete
    Given a shim line whose meta says extraction is incomplete
    When the port adapter decodes it into an Ad
    Then the Ad's meta still says extraction is incomplete

  @trace(tool-discovery-and-registration:renew)
  Scenario: tool-discovery-and-registration: re-assertion renews the lease and there is no heartbeat
    Given an Ad announced through the Tuple space with an expiring lease
    When the same Ad is announced again before the lease passes
    Then the stored Ad's lease is renewed
    And no separate heartbeat message was sent or expected
