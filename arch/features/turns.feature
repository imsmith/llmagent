Feature: Turns and codecs
  The Hub speaks every client's protocol and every performer's protocol
  through one canonical Turn. Codecs lose nothing they do not understand,
  refuse only what they cannot carry, and stream in the client's own wire
  form. PRD subsystem TURN, FR-TURN-1 through FR-TURN-7.

  Background:
    Given a Hub listening with a Policy that allows compute.llm.chat

  @trace(hub-generate-turn:decode)
  Scenario: FR-TURN-1: unknown top-level fields land in extra
    Given an Anthropic request carrying the unknown top-level field vendor_hint
    When the request is decoded into a Turn
    Then vendor_hint is in the Turn's extra
    And nothing else from the request is lost

  @trace(hub-generate-turn:refuse-unknown-block)
  Scenario: FR-TURN-2: an unknown content block type is refused by name
    Given a request whose user message has a content block of type hologram
    When the request is decoded
    Then the response is an error naming the block type hologram

  @trace(hub-generate-turn:dispatch-generate)
  Scenario: FR-TURN-3: a Turn round-trips through the OpenAI Chat codec
    Given a Turn with two messages, one tool, and max_tokens set
    When the performer Codec encodes it for OpenAI Chat during dispatch and the same Codec decodes it again
    Then the messages, tools, and parameters are equal to the original

  @trace(hub-generate-turn:decode, hub-generate-turn:dispatch-generate)
  Scenario: FR-TURN-4: cache control survives to a like performer and is dropped for another
    Given an Anthropic client sending a Turn with cache control
    When the Turn is sent to an Anthropic performer
    Then cache control arrives at the performer
    When the same Turn is sent to an OpenAI performer
    Then cache control is dropped

  @trace(hub-generate-turn:stream, hub-generate-turn:encode)
  Scenario: FR-TURN-5: a streaming generate reaches the client in its own wire form
    Given a streaming generate request
    When the performer sends tokens
    Then the client receives start, text deltas, block stop, and stop
    And each is in the client's own wire form

  @trace(hub-generate-turn:dispatch-generate, dispatch-under-policy:refuse-by-policy)
  Scenario: FR-TURN-6: a hub Policy that denies the generate coordinate stops the call
    Given a Hub whose Policy denies compute.llm.chat
    When a generate is requested
    Then the request is refused
    And no performer is contacted

  @trace(hub-generate-turn:decode)
  Scenario: FR-TURN-7: a field no Codec knows is not a reason to refuse
    Given a request with a field no Codec knows
    When the request is decoded
    Then it is not refused
