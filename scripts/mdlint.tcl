#!/usr/bin/env tclsh
#
# mdlint.tcl — the house markdown rules, nothing more.
#
#   MD040        fenced code block without a language tag
#   MD031        fence not surrounded by blank lines
#   MD032        list not surrounded by blank lines
#   MD024        duplicate heading text under the same parent (siblings only)
#   FRONTMATTER  file begins with a `---` block (YAML is forbidden here)
#   BOXDRAW      unicode box-drawing characters
#
# Usage: tclsh scripts/mdlint.tcl FILE...
# Exit 0 when clean, 1 otherwise; one `file:line: RULE message` per hit.
#
# ponytail: single pass, no nested-list awareness. Upgrade if a false
# positive turns up; the suite in test/tcl/mdlint_test.tcl pins behaviour.

proc blank {s} { regexp {^\s*$} $s }
proc listline {s} { regexp {^\s*(?:[-*+]|\d+\.)\s} $s }
proc fenceline {s} { regexp {^\s*(?:```|~~~)} $s }
proc continuation {s} { regexp {^\s{2,}\S} $s }

proc lint_file {path} {
    set fh [open $path r]
    fconfigure $fh -encoding utf-8
    set lines [split [string trimright [read $fh] "\n"] "\n"]
    close $fh
    set hits {}
    set n [llength $lines]
    if {$n > 0 && [lindex $lines 0] eq "---"} {
        lappend hits "$path:1: FRONTMATTER file begins with a --- block"
    }
    set infence 0
    array set seen {}
    set parents {}
    for {set i 0} {$i < $n} {incr i} {
        set line [lindex $lines $i]
        set ln [expr {$i + 1}]
        set prev [expr {$i > 0 ? [lindex $lines $i-1] : ""}]
        set next [expr {$i + 1 < $n ? [lindex $lines $i+1] : ""}]
        if {[regexp {[─-╿]} $line]} {
            lappend hits "$path:$ln: BOXDRAW unicode box-drawing character"
        }
        if {[fenceline $line]} {
            if {!$infence} {
                if {[regexp {^\s*(?:```|~~~)\s*$} $line]} {
                    lappend hits "$path:$ln: MD040 fenced code block has no language"
                }
                if {$i > 0 && ![blank $prev]} {
                    lappend hits "$path:$ln: MD031 fence should be preceded by a blank line"
                }
            } else {
                if {$i + 1 < $n && ![blank $next]} {
                    lappend hits "$path:$ln: MD031 fence should be followed by a blank line"
                }
            }
            set infence [expr {!$infence}]
            continue
        }
        if {$infence} continue
        if {[regexp {^(#+)\s+(.*\S)\s*$} $line -> hashes text]} {
            set level [string length $hashes]
            set parents [lrange $parents 0 [expr {$level - 2}]]
            set key [join [concat $parents [list $text]] "\u0000"]
            if {[info exists seen($key)]} {
                lappend hits "$path:$ln: MD024 duplicate heading \"$text\" (first at line $seen($key))"
            } else {
                set seen($key) $ln
            }
            lappend parents $text
        }
        # A list item's trailing continuation line also ends the list.
        if {[continuation $line] && $i > 0 && ([listline $prev] || [continuation $prev])
            && $i + 1 < $n && ![blank $next] && ![listline $next] && ![continuation $next]} {
            lappend hits "$path:$ln: MD032 list should be followed by a blank line"
        }
        if {[listline $line]} {
            if {$i > 0 && ![blank $prev] && ![listline $prev] && ![continuation $prev]} {
                lappend hits "$path:$ln: MD032 list should be preceded by a blank line"
            }
            if {$i + 1 < $n && ![blank $next] && ![listline $next] && ![continuation $next]} {
                lappend hits "$path:$ln: MD032 list should be followed by a blank line"
            }
        }
    }
    return $hits
}

set bad 0
foreach path $argv {
    foreach h [lint_file $path] { puts $h; set bad 1 }
}
exit $bad
