# spec-validator/lib/gherkin.tcl
namespace eval ::sv::gherkin {

    proc parse {filepath} {
        set fd [open $filepath r]
        set lines [split [read $fd] "\n"]
        close $fd

        set result [dict create name "" background {} scenarios {}]
        set scenarios [list]
        set current_scenario ""
        set current_tags [list]
        set current_traces [list]
        set in_background 0
        set in_examples 0
        set examples_headers [list]
        set background_steps [list]

        foreach line $lines {
            set trimmed [string trim $line]

            # Skip empty lines and comments
            if {$trimmed eq "" || [string index $trimmed 0] eq "#"} {
                continue
            }

            # Feature line
            if {[regexp {^Feature:\s*(.+)$} $trimmed -> name]} {
                dict set result name $name
                continue
            }

            # Tags
            if {[string index $trimmed 0] eq "@"} {
                # Parse @trace tags
                if {[regexp {^@trace\((.+)\)$} $trimmed -> traceBody]} {
                    set refs [split $traceBody ","]
                    foreach ref $refs {
                        lappend current_traces [string trim $ref]
                    }
                } else {
                    lappend current_tags $trimmed
                }
                continue
            }

            # Background
            if {[regexp {^Background:} $trimmed]} {
                set in_background 1
                set in_examples 0
                continue
            }

            # Scenario Outline
            if {[regexp {^Scenario Outline:\s*(.+)$} $trimmed -> name]} {
                # Save previous scenario
                if {$current_scenario ne ""} {
                    lappend scenarios $current_scenario
                }
                set current_scenario [dict create \
                    name $name \
                    type "outline" \
                    tags $current_tags \
                    traces $current_traces \
                    steps [list] \
                    examples [list]]
                set current_tags [list]
                set current_traces [list]
                set in_background 0
                set in_examples 0
                continue
            }

            # Scenario
            if {[regexp {^Scenario:\s*(.+)$} $trimmed -> name]} {
                if {$current_scenario ne ""} {
                    lappend scenarios $current_scenario
                }
                set current_scenario [dict create \
                    name $name \
                    type "scenario" \
                    tags $current_tags \
                    traces $current_traces \
                    steps [list] \
                    examples [list]]
                set current_tags [list]
                set current_traces [list]
                set in_background 0
                set in_examples 0
                continue
            }

            # Examples header
            if {[regexp {^Examples:} $trimmed]} {
                set in_examples 1
                set examples_headers [list]
                continue
            }

            # Examples table row
            if {$in_examples && [string index $trimmed 0] eq "|"} {
                set cells [list]
                set parts [split $trimmed "|"]
                foreach part $parts {
                    set val [string trim $part]
                    if {$val ne ""} {
                        lappend cells $val
                    }
                }
                if {[llength $examples_headers] == 0} {
                    set examples_headers $cells
                } else {
                    set row [dict create]
                    foreach h $examples_headers v $cells {
                        dict set row $h $v
                    }
                    if {$current_scenario ne ""} {
                        set ex [dict get $current_scenario examples]
                        lappend ex $row
                        dict set current_scenario examples $ex
                    }
                }
                continue
            }

            # Steps (Given/When/Then/And/But)
            if {[regexp {^(Given|When|Then|And|But)\s+(.+)$} $trimmed -> keyword text]} {
                set step [dict create keyword $keyword text $text]
                if {$in_background} {
                    lappend background_steps $step
                } elseif {$current_scenario ne ""} {
                    set steps [dict get $current_scenario steps]
                    lappend steps $step
                    dict set current_scenario steps $steps
                }
                set in_examples 0
                continue
            }
        }

        # Save last scenario
        if {$current_scenario ne ""} {
            lappend scenarios $current_scenario
        }

        dict set result background $background_steps
        dict set result scenarios $scenarios
        return $result
    }

    # Extract all unique trace references across all scenarios
    proc all_traces {parsed} {
        set traces [list]
        foreach s [dict get $parsed scenarios] {
            foreach t [dict get $s traces] {
                if {[lsearch -exact $traces $t] == -1} {
                    lappend traces $t
                }
            }
        }
        return $traces
    }
}
