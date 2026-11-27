package require tcltest
namespace import ::tcltest::*

set libdir [file join [file dirname [info script]] .. lib]
source [file join $libdir cpn.tcl]

test cpn-parse-version "parse CPN version" -body {
    set c [::sv::cpn::parse [file join [file dirname [info script]] fixtures valid.cpn]]
    dict get $c version
} -result "1.0"

test cpn-parse-imports "parse yang imports" -body {
    set c [::sv::cpn::parse [file join [file dirname [info script]] fixtures valid.cpn]]
    lindex [dict get $c imports] 0
} -result "testmod"

test cpn-parse-places "parse places" -body {
    set c [::sv::cpn::parse [file join [file dirname [info script]] fixtures valid.cpn]]
    dict get $c places session type
} -result "testmod:session"

test cpn-parse-place-count "correct number of places" -body {
    set c [::sv::cpn::parse [file join [file dirname [info script]] fixtures valid.cpn]]
    llength [dict keys [dict get $c places]]
} -result 4

test cpn-parse-init "parse init markings" -body {
    set c [::sv::cpn::parse [file join [file dirname [info script]] fixtures valid.cpn]]
    dict get $c init session
} -result {}

test cpn-parse-transition "parse transition" -body {
    set c [::sv::cpn::parse [file join [file dirname [info script]] fixtures valid.cpn]]
    dict exists $c transitions process_event
} -result 1

test cpn-parse-transition-in "parse transition input arcs" -body {
    set c [::sv::cpn::parse [file join [file dirname [info script]] fixtures valid.cpn]]
    set t [dict get $c transitions process_event]
    llength [dict get $t in]
} -result 2

test cpn-parse-transition-guard "parse transition guard" -body {
    set c [::sv::cpn::parse [file join [file dirname [info script]] fixtures valid.cpn]]
    set t [dict get $c transitions process_event]
    list [dict get $t guard target] [dict get $t guard expression]
} -result {local {$s(is-valid) == 1}}

test cpn-parse-guard-shell "parse a shell guard target" -body {
    set tmpfile [::tcltest::makeFile {
        cpn-spec 1.0
        yang import testmod
        place p -type testmod:session
        transition t {
            in {p x}
            guard {shell "az group show --name x-rg succeeds"}
        }
    } shellguard.cpn]
    set c [::sv::cpn::parse $tmpfile]
    set g [dict get $c transitions t guard]
    list [dict get $g target] [dict get $g expression]
} -result {shell {az group show --name x-rg succeeds}}

test cpn-parse-guard-http "parse an http guard target" -body {
    set tmpfile [::tcltest::makeFile {
        cpn-spec 1.0
        yang import testmod
        place p -type testmod:session
        transition t {
            in {p x}
            guard {http "GET /healthz returns 200"}
        }
    } httpguard.cpn]
    set c [::sv::cpn::parse $tmpfile]
    dict get $c transitions t guard target
} -result "http"

test cpn-parse-guard-retry "parse a retry guard target" -body {
    set tmpfile [::tcltest::makeFile {
        cpn-spec 1.0
        yang import testmod
        place p -type testmod:session
        transition t {
            in {p x}
            guard {retry some-other-transition}
        }
    } retryguard.cpn]
    set c [::sv::cpn::parse $tmpfile]
    set g [dict get $c transitions t guard]
    list [dict get $g target] [dict get $g expression]
} -result {retry some-other-transition}

test cpn-invalid-guard-target "reject unknown guard target" -body {
    set tmpfile [::tcltest::makeFile {
        cpn-spec 1.0
        yang import testmod
        place p -type testmod:session
        transition t {
            in {p x}
            guard {carrier-pigeon "eventually"}
        }
    } badguard.cpn]
    ::sv::cpn::parse $tmpfile
} -returnCodes error -match glob -result "*guard target must be one of*"

test cpn-parse-transition-out "parse transition output arcs" -body {
    set c [::sv::cpn::parse [file join [file dirname [info script]] fixtures valid.cpn]]
    set t [dict get $c transitions process_event]
    llength [dict get $t out]
} -result 2

test cpn-parse-transition-label "parse transition label" -body {
    set c [::sv::cpn::parse [file join [file dirname [info script]] fixtures valid.cpn]]
    set t [dict get $c transitions process_event]
    dict get $t label
} -result "Process an event from the queue"

test cpn-parse-transition-priority "parse transition priority" -body {
    set c [::sv::cpn::parse [file join [file dirname [info script]] fixtures valid.cpn]]
    set t [dict get $c transitions handle_error]
    dict get $t priority
} -result 1

test cpn-default-priority "default priority is 0" -body {
    set c [::sv::cpn::parse [file join [file dirname [info script]] fixtures valid.cpn]]
    set t [dict get $c transitions process_event]
    dict get $t priority
} -result 0

test cpn-invalid-missing-type "reject place without -type" -body {
    set tmpfile [::tcltest::makeFile {
        cpn-spec 1.0
        yang import testmod
        place bad_place
    } bad.cpn]
    ::sv::cpn::parse $tmpfile
} -returnCodes error -match glob -result "*missing -type*"

cleanupTests
