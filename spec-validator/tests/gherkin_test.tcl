# spec-validator/tests/gherkin_test.tcl
package require tcltest
namespace import ::tcltest::*

set libdir [file join [file dirname [info script]] .. lib]
source [file join $libdir gherkin.tcl]

test gherkin-parse-feature "parse feature name" -body {
    set g [::sv::gherkin::parse [file join [file dirname [info script]] fixtures valid.feature]]
    dict get $g name
} -result "Test feature for validation"

test gherkin-parse-background "parse background steps" -body {
    set g [::sv::gherkin::parse [file join [file dirname [info script]] fixtures valid.feature]]
    llength [dict get $g background]
} -result 1

test gherkin-parse-scenarios "parse scenario count" -body {
    set g [::sv::gherkin::parse [file join [file dirname [info script]] fixtures valid.feature]]
    llength [dict get $g scenarios]
} -result 3

test gherkin-parse-scenario-name "parse scenario name" -body {
    set g [::sv::gherkin::parse [file join [file dirname [info script]] fixtures valid.feature]]
    set s [lindex [dict get $g scenarios] 0]
    dict get $s name
} -result "Process a normal event"

test gherkin-parse-trace-tag "parse @trace tag" -body {
    set g [::sv::gherkin::parse [file join [file dirname [info script]] fixtures valid.feature]]
    set s [lindex [dict get $g scenarios] 0]
    dict get $s traces
} -result [list "testnet:process_event"]

test gherkin-parse-multi-trace "parse multiple trace refs" -body {
    set g [::sv::gherkin::parse [file join [file dirname [info script]] fixtures valid.feature]]
    set s [lindex [dict get $g scenarios] 2]
    llength [dict get $s traces]
} -result 2

test gherkin-parse-steps "parse scenario steps" -body {
    set g [::sv::gherkin::parse [file join [file dirname [info script]] fixtures valid.feature]]
    set s [lindex [dict get $g scenarios] 0]
    llength [dict get $s steps]
} -result 3

test gherkin-parse-step-keyword "parse step keyword" -body {
    set g [::sv::gherkin::parse [file join [file dirname [info script]] fixtures valid.feature]]
    set s [lindex [dict get $g scenarios] 0]
    set step [lindex [dict get $s steps] 0]
    dict get $step keyword
} -result "Given"

test gherkin-parse-outline "parse scenario outline" -body {
    set g [::sv::gherkin::parse [file join [file dirname [info script]] fixtures valid.feature]]
    set s [lindex [dict get $g scenarios] 2]
    dict get $s type
} -result "outline"

test gherkin-parse-examples "parse examples table" -body {
    set g [::sv::gherkin::parse [file join [file dirname [info script]] fixtures valid.feature]]
    set s [lindex [dict get $g scenarios] 2]
    llength [dict get $s examples]
} -result 2

test gherkin-all-traces "extract all traces across scenarios" -body {
    set g [::sv::gherkin::parse [file join [file dirname [info script]] fixtures valid.feature]]
    lsort [::sv::gherkin::all_traces $g]
} -result [lsort [list "testnet:process_event" "testnet:handle_error"]]

cleanupTests
