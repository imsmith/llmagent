# arch/action-models/hub-generate-turn.cpn.tcl
#
# PRD flow "hub-generate-turn" (arch/prd.md, Action Models), lifted verbatim with
# place types resolved to arch/data-models.
# Spec: 2026-10-02-private-llm-hub-design.md, "Data flow". FR-TURN-3, FR-TURN-5, FR-TURN-6.

cpn-spec 1.0

yang import llmagent-turn llmagent-ad llmagent-stream-event llmagent-event

place wire-request        -type llmagent-turn:turn
place turn-decoded        -type llmagent-turn:turn
place performer-chosen    -type llmagent-ad:ad
place turn-routed         -type llmagent-turn:turn
place turn-dispatched     -type llmagent-turn:turn
place stream-event        -type llmagent-stream-event:stream-event
place wire-response       -type llmagent-stream-event:stream-event
place request-refused     -type llmagent-event:event

transition decode {
  in    {wire-request req}
  out   {turn-decoded $req}
  label "Client Codec decodes the vendor request into a Turn; unknown fields go to extra"
}

transition refuse-unknown-block {
  in    {wire-request req}
  out   {request-refused {}}
  label "A block of unknown type or a vendor server-side tool: 400 naming it"
}

transition route {
  in    {turn-decoded turn}
  out   {performer-chosen {}} {turn-routed $turn}
  label "Hub picks a generate performer Ad for the requested model"
}

transition dispatch-generate {
  in    {performer-chosen ad} {turn-routed turn}
  out   {turn-dispatched $turn}
  label "Dispatcher.generate under the hub's Policy against the chosen Ad"
}

transition stream {
  in    {turn-dispatched turn}
  out   {stream-event {}}
  label "Performer Codec yields canonical stream events"
}

transition encode {
  in    {stream-event ev}
  out   {wire-response $ev}
  label "Client Codec renders each event in its own wire form; extra re-emitted within a protocol"
}
