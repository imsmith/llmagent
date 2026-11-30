# Checks on the spec stack under arch/ that the copied validator does not make.
package require tcltest
namespace import ::tcltest::*
set here [file dirname [file normalize [info script]]]
set root [file normalize [file join $here .. ..]]
source [file join $root spec-validator lib yang.tcl]

proc slurp {path} { set fd [open $path]; set s [read $fd]; close $fd; return $s }

# Walk every statement list; a leaf with both mandatory true and a default is invalid YANG (RFC 7950 7.6.4).
proc bad_leaves {stmts path} {
    set bad {}
    foreach st $stmts {
        lassign $st kw arg children
        if {$kw eq "leaf"} {
            set m 0; set d 0
            foreach c $children { lassign $c ck ca; if {$ck eq "mandatory" && $ca eq "true"} { set m 1 }; if {$ck eq "default"} { set d 1 } }
            if {$m && $d} { lappend bad "$path/$arg" }
        }
        lappend bad {*}[bad_leaves $children "$path/$arg"]
    }
    return $bad
}

test yang-no-mandatory-default {no leaf is both mandatory and defaulted} -body {
    set problems {}
    foreach f [lsort [glob [file join $::root arch data-models *.yang]]] {
        set tokens [::sv::yang::tokenize [slurp $f]]
        set pos 3
        lappend problems {*}[bad_leaves [::sv::yang::parse_block tokens pos] [file tail $f]]
    }
    join $problems "\n"
} -result {}

# Arc typing: a variable bound on an in-arc flows only to out-places of the same type; every transition has a label.
test cpn-arc-typing-and-labels {variables keep their place type across a transition; every transition labelled} -body {
    set problems {}
    foreach f [lsort [glob [file join $::root arch action-models *.cpn.tcl]]] {
        set body [slurp $f]; set n [file tail $f]
        array unset ptype
        foreach {_ pl ty} [regexp -all -inline -- {place ([a-z-]+)\s+-type ([a-z-]+:[a-z-]+)} $body] { set ptype($pl) $ty }
        set tcount 0
        foreach chunk [lrange [split [string map {"\ntransition " "\x01"} $body] "\x01"] 1 end] {
            incr tcount
            set tname [lindex [split $chunk] 0]
            set tbody [string range $chunk 0 [string first "\n\}" $chunk]]
            if {![regexp -line {^\s+label "} $tbody]} { lappend problems "$n/$tname has no label" }
            array unset vtype
            foreach {_ arcs} [regexp -all -inline -line {^\s+in\s+(.*)$} $tbody] {
                foreach {_ pl var} [regexp -all -inline {\{([a-z-]+) ([a-z]+)\}} $arcs] { if {[info exists ptype($pl)]} { set vtype($var) $ptype($pl) } }
            }
            foreach {_ arcs} [regexp -all -inline -line {^\s+out\s+(.*)$} $tbody] {
                foreach {_ pl var} [regexp -all -inline {\{([a-z-]+) \$([a-z]+)\}} $arcs] {
                    if {![info exists vtype($var)]} { lappend problems "$n/$tname: \$$var is not bound on an in-arc" }
                    if {[info exists vtype($var)] && [info exists ptype($pl)] && $vtype($var) ne $ptype($pl)} {
                        lappend problems "$n/$tname: \$$var is $vtype($var) but $pl is $ptype($pl)"
                    }
                }
            }
        }
        if {$tcount == 0} { lappend problems "$n has no transitions" }
    }
    join $problems "\n"
} -result {}

test diagrams-name-every-module {every column-0 defmodule under lib/ is named in an as-built diagram} -body {
    set text ""
    foreach f [glob [file join $root arch diagrams *-as-built.c4]] { append text [slurp $f] }
    set missing {}
    foreach f [split [exec find [file join $root lib] -name *.ex] "\n"] {
        foreach line [split [slurp $f] "\n"] {
            if {[regexp {^defmodule ([A-Za-z0-9_.]+)} $line -> m] && [string first $m $text] < 0} { lappend missing $m }
        }
    }
    lsort $missing
} -result {}

proc ::tcltest::cleanupTestsHook {} {
    if {$::tcltest::numTests(Failed) > 0} { exit 1 }
}
cleanupTests
