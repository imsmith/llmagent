# arch/action-models/tool-discovery-and-registration.cpn.tcl
#
# PRD flow "tool-discovery-and-registration" (arch/prd.md, Action Models), lifted verbatim with
# place types resolved to arch/data-models.
# Spec: 2026-05-03-tool-discovery-design.md §5; 2026-05-07-mdns-llm-discovery.md. FR-SUB-4, FR-SUB-5, FR-PERF-5.

cpn-spec 1.0

yang import llmagent-ad llmagent-event

place shim-line           -type llmagent-ad:ad
place ad-decoded          -type llmagent-ad:ad
place ad-announced        -type llmagent-ad:ad
place ad-validated        -type llmagent-ad:ad
place ad-registered       -type llmagent-ad:ad
place ad-expired          -type llmagent-ad:ad
place subscriber-told     -type llmagent-event:event

transition decode-wire {
  in    {shim-line line}
  out   {ad-decoded $line}
  label "Port adapter decodes one wire line into an Ad, keeping meta"
}

transition announce {
  in    {ad-decoded ad}
  out   {ad-announced $ad}
  label "Untrusted party writes the Ad to the Tuple space"
}

transition register-direct {
  in    {ad-decoded ad}
  out   {ad-validated $ad}
  label "Trusted caller registers directly"
}

transition validate-announced {
  in    {ad-announced ad}
  out   {ad-validated $ad}
  label "Announcement path validates and produces an identical Ad with an expiring lease"
}

transition store {
  in    {ad-validated ad}
  out   {ad-registered $ad} {subscriber-told {}}
  label "Discovery stores the Ad; subscribers hear added or updated"
}

transition renew {
  in    {ad-registered ad}
  out   {ad-validated $ad}
  label "Re-assertion renews the lease; no separate heartbeat"
}

transition evict {
  in    {ad-registered ad}
  out   {ad-expired $ad} {subscriber-told {}}
  label "Lease passes; subscribers hear removed"
}
