#!/usr/bin/env tclsh
#
# Tests for scripts/mdlint.tcl (the four house markdown rules plus front
# matter and box-drawing) and the structural checks on arch/mrd.md,
# arch/prd.md, ISSUES.md and the MRD/PRD source extract.
#
# Run: tclsh test/tcl/mdlint_test.tcl

package require tcltest 2.5
namespace import ::tcltest::*

set here [file dirname [file normalize [info script]]]
set root [file normalize [file join $here .. ..]]
set lint [file join $root scripts mdlint.tcl]
set fixdir [makeDirectory mdlint_fixtures]

# Write a fixture, run the linter on it, return {exitcode output}.
proc lint_text {name body} {
    set path [file join $::fixdir $name]
    set fh [open $path w]
    puts -nonewline $fh $body
    close $fh
    set code 0
    set out ""
    if {[catch {exec tclsh $::lint $path} out opts]} {
        set code [lindex [dict get $opts -errorcode] end]
    }
    return [list $code $out]
}

proc rule_of {name body rule} {
    lassign [lint_text $name $body] code out
    expr {$code == 1 && [string first $rule $out] >= 0}
}

# ---------------------------------------------------------------------------
# Linter rules
# ---------------------------------------------------------------------------

test md040-fence-needs-language {bare fence is MD040} -body {
    rule_of md040.md "# T\n\n```\nx\n```\n" MD040
} -result 1

test md031-fence-needs-blank-lines {fence hugging text is MD031} -body {
    rule_of md031.md "# T\n\ntext\n```bash\nx\n```\n\n" MD031
} -result 1

test md032-list-needs-blank-lines {list hugging text is MD032} -body {
    rule_of md032.md "# T\n\ntext\n- a\n- b\n\n" MD032
} -result 1

test md024-duplicate-heading {same heading twice is MD024} -body {
    rule_of md024.md "# T\n\n## Same\n\nx\n\n## Same\n\ny\n" MD024
} -result 1

test md024-siblings-only {same subheading under different parents is allowed} -body {
    lint_text md024ok.md "# T\n\n## A\n\n### Symptom\n\nx\n\n## B\n\n### Symptom\n\ny\n"
} -result {0 {}}

test frontmatter-forbidden {leading --- is FRONTMATTER} -body {
    rule_of fm.md "---\ntitle: x\n---\n\n# T\n" FRONTMATTER
} -result 1

test boxdraw-forbidden {unicode box drawing is BOXDRAW} -body {
    rule_of box.md "# T\n\n───\n" BOXDRAW
} -result 1

test md032-continuation-end {a heading right after a list continuation line is MD032} -body {
    rule_of md032c.md "# T\n\n- a\n  more a\n## H\n\nx\n" MD032
} -result 1

test clean-file-passes {a lint-clean file exits 0 with no output} -body {
    lint_text clean.md "# T\n\nIntro.\n\n- a\n- b\n\n```bash\necho hi\n```\n\nDone.\n"
} -result {0 {}}

# ---------------------------------------------------------------------------
# Structural checks on the MRD/PRD source extract
# ---------------------------------------------------------------------------

set vault [file join $::env(HOME) Documents remote.vault.001 src]
set extract [file join $root docs superpowers plans 2026-11-26-mrd-prd-source-extract.md]

proc slurp {path} {
    set fh [open $path r]; fconfigure $fh -encoding utf-8
    set s [read $fh]; close $fh; return $s
}

# Parse extract blocks into a list of dicts {claim source date speaker supplies}.
proc extract_blocks {path} {
    set blocks {}
    set cur {}
    foreach line [split [slurp $path] "\n"] {
        if {[regexp {^### (.+)$} $line -> claim]} {
            if {[dict size $cur]} { lappend blocks $cur }
            set cur [dict create claim $claim]
        } elseif {[regexp {^- (source|date|speaker|supplies): (.+)$} $line -> k v]} {
            dict set cur $k [string trim $v]
        } elseif {[regexp {^> ?(.*)$} $line -> q] && [dict size $cur]} {
            dict append cur quote " $q"
        }
    }
    if {[dict size $cur]} { lappend blocks $cur }
    return $blocks
}

# Normalise prose for quote matching: drop markdown decoration, collapse
# whitespace, straighten quotes, lowercase.
proc norm {s} {
    set s [string map [list "\u2019" ' "\u2018" ' "\u201c" \" "\u201d" \" "\u2014" -- "\u2192" -> "**" "" "`" "" "_" "" "> " "" "\[\[" "" "\]\]" ""] $s]
    regsub -all {\s+} $s " " s
    string tolower [string trim $s]
}

proc resolve_source {src} {
    regsub {^GHOST/} $src {003 Technology/90-99/99 conversations with the ghost/} src
    if {[file exists [file join $::root $src]]} { return [file join $::root $src] }
    if {[file exists [file join $::vault $src]]} { return [file join $::vault $src] }
    return ""
}

# Every "..."-separated fragment of the block's quote must occur in its source.
proc quote_in_source {quote path} {
    set text [norm [slurp $path]]
    foreach frag [split [string map {"..." "\u0000"} $quote] "\u0000"] {
        set frag [norm $frag]
        if {$frag eq ""} continue
        if {[string first $frag $text] < 0} { return 0 }
    }
    return 1
}

proc source_exists {src} {
    regsub {^GHOST/} $src {003 Technology/90-99/99 conversations with the ghost/} src
    if {[file exists [file join $::root $src]]} { return 1 }
    expr {[file exists [file join $::vault $src]]}
}

test source-extract-shape {extract blocks are complete, cited, and mostly Ian} -constraints [expr {[file exists $extract] ? "" : "skipExtract"}] -body {
    set blocks [extract_blocks $::extract]
    set problems {}
    if {[llength $blocks] < 25} { lappend problems "only [llength $blocks] blocks" }
    set ian 0
    foreach b $blocks {
        foreach k {source date speaker supplies} {
            if {![dict exists $b $k]} { lappend problems "[dict get $b claim]: missing $k" }
        }
        if {[dict exists $b source] && ![source_exists [dict get $b source]]} {
            lappend problems "[dict get $b claim]: no such source [dict get $b source]"
        } elseif {[dict exists $b source] && [dict exists $b quote]} {
            set path [resolve_source [dict get $b source]]
            if {![quote_in_source [dict get $b quote] $path]} {
                lappend problems "[dict get $b claim]: quote not found in [dict get $b source]"
            }
        }
        if {[dict exists $b speaker]} {
            set sp [dict get $b speaker]
            if {$sp ni {ian model}} { lappend problems "[dict get $b claim]: speaker $sp" }
            if {$sp eq "ian"} { incr ian }
        }
    }
    if {$ian < 15} { lappend problems "only $ian ian blocks" }
    join $problems "\n"
} -result {}

# ---------------------------------------------------------------------------
# ISSUES.md drift entries
# ---------------------------------------------------------------------------

set issues [file join $root ISSUES.md]

# Split ISSUES.md into entries keyed by ## title; each value is the body.
proc issue_entries {text} {
    set entries {}
    set title ""
    set body {}
    foreach line [split $text "\n"] {
        if {[regexp {^## (.+)$} $line -> t]} {
            if {$title ne ""} { lappend entries $title [join $body "\n"] }
            set title $t; set body {}
        } elseif {$title ne ""} { lappend body $line }
    }
    if {$title ne ""} { lappend entries $title [join $body "\n"] }
    return $entries
}

# ---------------------------------------------------------------------------
# arch/prd.md
# ---------------------------------------------------------------------------

set prd [file join $root arch prd.md]
set prd_sections {"Executive Summary" "Vocabulary" "Product Goals" "Functional Requirements"
    "Non-Functional Requirements" "Data Models" "Action Models" "Diagrams" "Acceptance Criteria"
    "Open Questions" "Release Plan" "Sources"}
set vocab_terms {Job Orchestrator Plan Scheduler Task Performer Tool Ad Kind Binding
    Policy Dispatcher Turn Codec Event "Tuple space" Agent Hub}
set forbidden_words {assistant copilot "prompt engineering" agentic}

# Return the body text of a ## section (up to the next ##), or "" if absent.
# Return the body of a heading section: lines after "<hashes> <name>" up to
# the next heading of the same or higher level.
proc section {text name {hashes ##}} {
    set out {}
    set in 0
    set lvl [string length $hashes]
    foreach line [split $text "\n"] {
        if {[regexp {^(#+) (.*)$} $line -> h t]} {
            if {$in && [string length $h] <= $lvl} { break }
            if {$h eq $hashes && $t eq $name} { set in 1; continue }
        }
        if {$in} { lappend out $line }
    }
    join $out "\n"
}
# Drop fenced code blocks, keeping prose lines only.
proc prose_only {text} {
    set out {}
    set in 0
    foreach line [split $text "\n"] {
        if {[regexp {^\s*```} $line]} { set in [expr {!$in}]; continue }
        if {!$in} { lappend out $line }
    }
    join $out "\n"
}
proc h2_list {text} {
    set out {}
    foreach {_ h} [regexp -all -inline -line {^## (.+)$} $text] { lappend out $h }
    return $out
}

test prd-skeleton {headings in order, vocabulary complete, forbidden words quarantined} -constraints [expr {[file exists $prd] ? "" : "skipPrd"}] -body {
    set text [slurp $::prd]
    set problems {}
    if {[join [h2_list $text] |] ne [join $::prd_sections |]} { lappend problems "headings: [h2_list $text]" }
    set vocab [section $text Vocabulary]
    foreach t $::vocab_terms {
        if {[string first "**$t**" $vocab] < 0} { lappend problems "vocabulary lacks $t" }
    }
    set quarantine [section $vocab "Words we do not use" ###]
    # Fenced blocks are data (wire enums like role=assistant), not prose.
    set rest [prose_only [string map [list $quarantine ""] $text]]
    foreach w $::forbidden_words {
        if {[regexp -nocase -- "\\y$w\\y" $rest]} { lappend problems "forbidden word outside quarantine: $w" }
    }
    join $problems "\n"
} -result {}

# ---------------------------------------------------------------------------
# arch/mrd.md
# ---------------------------------------------------------------------------

set mrd [file join $root arch mrd.md]
set mrd_sections {"Product Concept" "Market Problem" "Target Market" "Product Requirements"
    "Differentiation" "Success Metrics" "Release Plan" "Sources"}

# Parse a 4-column Sources table (Claim | Source | Date | Speaker) into dicts.
proc sources_rows {text} {
    set rows {}
    foreach line [split [section $text Sources] "\n"] {
        if {![regexp {^\| (.+?) \| (.+?) \| (.+?) \| (.+?) \|$} $line -> claim src date sp]} continue
        if {$claim eq "Claim" || [string match "---*" $claim]} continue
        lappend rows [dict create claim $claim source [string trim $src "`"] date $date speaker $sp]
    }
    return $rows
}

test mrd-shape {sections in order, sources real, no model claim in requirements} -constraints [expr {[file exists $mrd] ? "" : "skipMrd"}] -body {
    set text [slurp $::mrd]
    set problems {}
    if {[join [h2_list $text] |] ne [join $::mrd_sections |]} { lappend problems "headings: [h2_list $text]" }
    set rows [sources_rows $text]
    if {[llength $rows] < 12} { lappend problems "only [llength $rows] source rows" }
    set reqs [section $text "Product Requirements"]
    foreach r $rows {
        if {![source_exists [dict get $r source]]} { lappend problems "no such source [dict get $r source]" }
        if {[dict get $r speaker] eq "model" && [string first "\[[dict get $r claim]" $reqs] >= 0} {
            lappend problems "model claim cited in Product Requirements: [dict get $r claim]"
        }
    }
    foreach {_ claim date} [regexp -all -inline {\[([^\]]+?),\s+(\d{4}-\d{2}(?:-\d{2})?)\]} [prose_only $text]] {
        regsub -all {\s+} $claim " " claim
        set hit 0
        foreach r $rows {
            if {[dict get $r claim] eq $claim && [dict get $r date] eq $date} { set hit 1; break }
        }
        if {!$hit} { lappend problems "bracket \[$claim, $date\] matches no Sources row" }
    }
    set tm [section $text "Target Market"]
    if {![regexp {\m100\M} $tm] || ![regexp {10,?000} $tm]} { lappend problems "target market lacks the 100 / 10000 ceiling" }
    if {[string first "### What llmagent is not" [section $text Differentiation]] < 0} { lappend problems "no 'What llmagent is not'" }
    join $problems "\n"
} -result {}

set fr_codes {SUB PERF INTRO TURN COORD AGENT EVENT OPS}
set fr_subsystems {"Tool substrate" "Performers" "Introspection" "Turn and codecs"
    "Coordination" "Agents" "Events" "Operational"}
set nfr_heads {Performance Reliability Maintainability Observability Security}

proc h3_list {text} {
    set out {}
    foreach {_ h} [regexp -all -inline -line {^### (.+)$} $text] { lappend out $h }
    return $out
}
proc fr_ids {text} { regexp -all -inline {FR-[A-Z]+-[0-9]+} $text }

test prd-requirements {eight subsystems, well-formed contiguous FR ids, five NFR heads} -constraints [expr {[file exists $prd] && [string first "_Pending._" [section [slurp $prd] "Functional Requirements"]] < 0 ? "" : "skipReq"}] -body {
    set text [slurp $::prd]
    set problems {}
    set fr [section $text "Functional Requirements"]
    if {[join [h3_list $fr] |] ne [join $::fr_subsystems |]} { lappend problems "FR subheadings: [h3_list $fr]" }
    set defined [regexp -all -inline -line {^- \*\*(FR-[A-Z]+-[0-9]+)\*\* (.*)$} $fr]
    array set count {}
    array set seen {}
    foreach {_ id sentence} $defined {
        if {![regexp {^FR-(SUB|PERF|INTRO|TURN|COORD|AGENT|EVENT|OPS)-([0-9]+)$} $id -> code n]} { lappend problems "bad id $id"; continue }
        if {[info exists seen($id)]} { lappend problems "duplicate $id" }
        set seen($id) 1
        lappend count($code) $n
        if {[string first "`" $sentence] >= 0} { lappend problems "$id names code" }
    }
    foreach code $::fr_codes {
        if {![info exists count($code)]} { lappend problems "no FRs for $code"; continue }
        set ns [lsort -integer $count($code)]
        if {[llength $ns] < 3} { lappend problems "$code has [llength $ns] FRs" }
        for {set i 0} {$i < [llength $ns]} {incr i} {
            if {[lindex $ns $i] != $i + 1} { lappend problems "$code numbering gap at [lindex $ns $i]"; break }
        }
    }
    set nfr [section $text "Non-Functional Requirements"]
    if {[join [h3_list $nfr] |] ne [join $::nfr_heads |]} { lappend problems "NFR subheadings: [h3_list $nfr]" }
    foreach h $::nfr_heads {
        if {![regexp {NFR-[0-9]+} [section $nfr $h ###]]} { lappend problems "no NFR under $h" }
    }
    join $problems "\n"
} -result {}

set dm_aggregates {Types Ad Policy Turn Event Tuple Pattern AgentState Call ToolCall StreamEvent}
set am_flows {dispatch-under-policy hub-generate-turn tool-discovery-and-registration
              agent-orchestration-loop tuple-space-handoff introspection event-log-and-bus supervision-and-ops}
proc index_bullets {text} { regexp -all -inline -line {^- \*\*([A-Za-z-]+)\*\* (.*)$} $text }

test prd-models {eleven data-model bullets and eight action-model bullets index real files; no fences remain} -constraints [expr {[file exists $prd] && [string first "_Pending._" [section [slurp $prd] "Action Models"]] < 0 ? "" : "skipModels"}] -body {
    set text [slurp $::prd]
    set problems {}
    set ids [fr_ids [section $text "Functional Requirements"]]
    set dm [section $text "Data Models"]
    if {[regexp {```} $dm]} { lappend problems "Data Models still has a fence" }
    set names {}
    foreach {_ name rest} [index_bullets $dm] {
        lappend names $name
        if {![regexp {Owner: (FR-[A-Z]+-[0-9]+|PRD Vocabulary)\.} $rest -> owner]} { lappend problems "$name has no Owner"; continue }
        if {[string match FR-* $owner] && $owner ni $ids} { lappend problems "$name owner $owner undefined" }
        if {![regexp {File: `(arch/data-models/[a-z-]+\.yang)`} $rest -> file]} { lappend problems "$name has no File"; continue }
        if {![file exists [file join $::root $file]]} { lappend problems "$name file $file missing" }
    }
    if {[join $names |] ne [join $::dm_aggregates |]} { lappend problems "aggregates: $names" }
    set am [section $text "Action Models"]
    if {[regexp {```} $am]} { lappend problems "Action Models still has a fence" }
    set manifest [slurp [file join $::root arch/spec-manifest.tcl]]
    set names {}
    foreach {_ name rest} [index_bullets $am] {
        lappend names $name
        if {![regexp {File: `(arch/action-models/([a-z-]+)\.cpn\.tcl)`} $rest -> file key]} { lappend problems "$name has no File"; continue }
        if {![file exists [file join $::root $file]]} { lappend problems "$name file $file missing" }
        if {![regexp -line "^\\s+$key\\s+$file\$" $manifest]} { lappend problems "$name is not a manifest cpn key" }
    }
    if {[join $names |] ne [join $::am_flows |]} { lappend problems "flows: $names" }
    join $problems "\n"
} -result {}

test prd-acceptance {every FR has a Given/when/then criterion; release rows verified; sources approved} -constraints [expr {[file exists $prd] && [string first "_Pending._" [section [slurp $prd] "Acceptance Criteria"]] < 0 ? "" : "skipAccept"}] -body {
    set text [slurp $::prd]
    set problems {}
    set defined [lsort -unique [fr_ids [section $text "Functional Requirements"]]]
    set ac [section $text "Acceptance Criteria"]
    set cited [lsort -unique [fr_ids $ac]]
    foreach id $defined { if {$id ni $cited} { lappend problems "$id has no criterion" } }
    foreach id $cited { if {$id ni $defined} { lappend problems "$id cited but undefined" } }
    foreach line [split $ac "\n"] {
        if {![regexp {^- \[ \] \*\*FR-} $line]} continue
        if {![regexp {Given } $line] || ![regexp {, when } $line] || ![regexp {, then } $line]} {
            lappend problems "not Given/when/then: [string range $line 0 60]"
        }
    }
    set titles {}
    foreach f [glob -nocomplain [file join $::root arch features *.feature]] { lappend titles {*}[regexp -all -inline -line {^\s+Scenario: (FR-[A-Z]+-[0-9]+):} [slurp $f]] }
    foreach id $defined { if {$id ni $titles} { lappend problems "$id has no scenario under arch/features" } }
    set oq [section $text "Open Questions"]
    if {![regexp {(?n)^1\. .*2026-05-19} $oq]} { lappend problems "Open Questions entry 1 does not cite the 2026-05-19 essay" }
    set rp [section $text "Release Plan"]
    set rows 0
    set spec_rows {}
    foreach line [split $rp "\n"] {
        if {![regexp {^\| (.+?) \| (.+?) \| (.+?) \| (.+?) \|$} $line -> item src status verified]} continue
        if {$item eq "Item" || [string match "---*" $item]} continue
        incr rows
        set v [string trim $verified "` "]
        if {$v eq "agento"} continue
        if {![file exists [file join $::root $v]]} { lappend problems "release row '$item' verified against missing $v" }
        if {![string match "lib/*" $v] && ![string match "docs/superpowers/specs/*" $v] && ![string match "arch/*" $v] && ![string match "test/*" $v]} { lappend problems "release row '$item' verified against $v (not lib/, specs/, arch/ or test/)" }
        if {$item in {"Data models" "Action models" "Acceptance scenarios" "Diagrams"}} {
            lappend spec_rows $item
            if {[string trim $status] ne "Done" || $v ne "arch/spec-manifest.tcl"} { lappend problems "release row '$item' must be Done, verified against arch/spec-manifest.tcl" }
        }
    }
    if {$rows < 8} { lappend problems "only $rows release rows" }
    foreach want {"Data models" "Action models" "Acceptance scenarios" "Diagrams"} { if {$want ni $spec_rows} { lappend problems "release row '$want' missing" } }
    # A row citing an FR that an open ISSUES.md entry names may not say plain Done.
    set drift_ids {}
    foreach {t b} [issue_entries [slurp $::issues]] {
        if {[regexp {\*\*Fixed:\*\*} $b]} continue
        if {[regexp -line {^\*\*PRD:\*\* (.+)$} $b -> ids]} { lappend drift_ids {*}[regexp -all -inline {NFR-[0-9]+|FR-[A-Z]+-[0-9]+} $ids] }
    }
    foreach line [split $rp "\n"] {
        if {![regexp {^\| (.+?) \| (.+?) \| (.+?) \| (.+?) \|$} $line -> item src status verified]} continue
        if {[string trim $status] ne "Done"} continue
        set range [regexp -all -inline {FR-([A-Z]+)-([0-9]+)} $src]
        if {[regexp {FR-([A-Z]+)-([0-9]+) to FR-[A-Z]+-([0-9]+)} $src -> code lo hi]} {
            for {set n $lo} {$n <= $hi} {incr n} { lappend range "FR-$code-$n" }
        }
        foreach id $range {
            if {[regexp {^FR-} $id] && $id in $drift_ids} { lappend problems "release row '$item' says Done but $id has open drift" }
        }
    }
    set src [section $text Sources]
    if {![regexp -nocase {approved} $src] || ![regexp {2026-11-26} $src]} { lappend problems "Sources lacks the approved-2026-11-26 line" }
    join $problems "\n"
} -result {}

test issues-drift {PRD lines cite real ids; entries complete; nothing fixed is refiled; agent loop not filed} -constraints [expr {[file exists $issues] && [regexp {\*\*PRD:\*\*} [slurp $issues]] ? "" : "skipDrift"}] -body {
    set problems {}
    set prd_ids [lsort -unique [regexp -all -inline {NFR-[0-9]+|FR-[A-Z]+-[0-9]+} [slurp $::prd]]]
    set fixed_titles {}
    set entries [issue_entries [slurp $::issues]]
    foreach {title body} $entries {
        if {[regexp {\*\*Fixed:\*\*} $body]} { lappend fixed_titles [norm $title] }
    }
    foreach {title body} $entries {
        if {![regexp -line {^\*\*PRD:\*\* (.+)$} $body -> ids]} continue
        foreach id [regexp -all -inline {NFR-[0-9]+|FR-[A-Z]+-[0-9]+} $ids] {
            if {$id ni $prd_ids} { lappend problems "$title cites unknown $id" }
        }
        foreach h {"### Symptom" "### Why it matters" "### What should change"} {
            if {[string first $h $body] < 0} { lappend problems "$title lacks $h" }
        }
        if {[regexp {\*\*Filed:\*\* 2026-11-26} $body]} {
            if {[norm $title] in $fixed_titles} { lappend problems "$title refiles a fixed issue" }
            set sym [section $body Symptom ###]
            if {[regexp {FR-AGENT-} $ids] && [regexp -nocase {orchestrator} $sym]} {
                lappend problems "$title files the agent loop's shape as drift"
            }
        }
    }
    join $problems "\n"
} -result {}

# tcltest exits 0 even when tests fail; make failure visible to make(1).
proc ::tcltest::cleanupTestsHook {} {
    if {$::tcltest::numTests(Failed) > 0} { exit 1 }
}
cleanupTests
