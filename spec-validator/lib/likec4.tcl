# spec-validator/lib/likec4.tcl
namespace eval ::sv::likec4 {

    proc parse {filepath} {
        set fd [open $filepath r]
        set content [read $fd]
        close $fd

        set result [dict create elements {} elements_by_name {} relationships {}]
        set elements [list]
        set elements_by_name [dict create]
        set relationships [list]

        # Known element kinds from specification block
        set known_kinds [list]

        # Parse specification block for element kinds
        if {[regexp "specification\\s*\\x7b(\[^\\x7d\]*)\\x7d" $content -> specblock]} {
            foreach line [split $specblock "\n"] {
                set trimmed [string trim $line]
                if {[regexp {^element\s+(\w+)} $trimmed -> kind]} {
                    lappend known_kinds $kind
                }
            }
        }

        # Parse model block - recursive descent on braces
        set model_start [string first "model" $content]
        if {$model_start == -1} {
            return $result
        }

        # Find the opening brace of model
        set brace_start [string first "\{" $content $model_start]
        if {$brace_start == -1} {
            return $result
        }

        # Extract model body by brace matching
        set depth 1
        set pos [expr {$brace_start + 1}]
        set len [string length $content]
        while {$pos < $len && $depth > 0} {
            set ch [string index $content $pos]
            if {$ch eq "\x7b"} { incr depth }
            if {$ch eq "\x7d"} { incr depth -1 }
            incr pos
        }
        set model_body [string range $content [expr {$brace_start + 1}] [expr {$pos - 2}]]

        # Recursive element parser
        parse_elements $model_body $known_kinds "" elements elements_by_name relationships

        dict set result elements $elements
        dict set result elements_by_name $elements_by_name
        dict set result relationships $relationships
        return $result
    }

    proc parse_elements {body known_kinds parent elementsVar byNameVar relsVar} {
        upvar $elementsVar elements
        upvar $byNameVar elements_by_name
        upvar $relsVar relationships

        set lines [split $body "\n"]
        set i 0
        set nlines [llength $lines]

        while {$i < $nlines} {
            set line [string trim [lindex $lines $i]]

            # Skip empty lines and comments
            if {$line eq "" || [string match "//*" $line]} {
                incr i
                continue
            }

            # Relationship: source -> target "label"
            if {[regexp {^(\S+)\s+->\s+(\S+)\s+"([^"]*)"} $line -> src dst label]} {
                lappend relationships [dict create source $src target $dst label $label]
                incr i
                continue
            }

            # Element declaration: kind name LBRACE
            set matched 0
            foreach kind $known_kinds {
                if {[regexp "^${kind}\\s+(\\w+)\\s*\\x7b" $line -> name]} {
                    # Find matching close brace
                    set depth 1
                    set child_lines [list]
                    incr i
                    while {$i < $nlines && $depth > 0} {
                        set cline [lindex $lines $i]
                        foreach ch [split $cline ""] {
                            if {$ch eq "\x7b"} { incr depth }
                            if {$ch eq "\x7d"} { incr depth -1 }
                        }
                        if {$depth > 0} {
                            lappend child_lines $cline
                        }
                        incr i
                    }

                    set title ""
                    set child_body [list]
                    foreach cl $child_lines {
                        set tcl [string trim $cl]
                        if {[regexp {^title\s+"([^"]*)"} $tcl -> t]} {
                            set title $t
                        } else {
                            lappend child_body $cl
                        }
                    }

                    set elem [dict create kind $kind name $name title $title parent $parent]
                    lappend elements $elem
                    dict set elements_by_name $name $elem

                    # Recurse into children
                    set child_text [join $child_body "\n"]
                    parse_elements $child_text $known_kinds $name elements elements_by_name relationships

                    set matched 1
                    break
                }
            }

            if {!$matched} {
                incr i
            }
        }
    }
}
