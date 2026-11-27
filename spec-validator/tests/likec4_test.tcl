# spec-validator/tests/likec4_test.tcl
package require tcltest
namespace import ::tcltest::*

set libdir [file join [file dirname [info script]] .. lib]
source [file join $libdir likec4.tcl]

test likec4-parse-elements "parse element declarations" -body {
    set l [::sv::likec4::parse [file join [file dirname [info script]] fixtures valid.likec4]]
    set elems [dict get $l elements]
    llength $elems
} -result 6

test likec4-parse-system "parse system element" -body {
    set l [::sv::likec4::parse [file join [file dirname [info script]] fixtures valid.likec4]]
    dict exists [dict get $l elements_by_name] sentinel_integration
} -result 1

test likec4-parse-container "parse container element" -body {
    set l [::sv::likec4::parse [file join [file dirname [info script]] fixtures valid.likec4]]
    set elem [dict get [dict get $l elements_by_name] auth_shim]
    dict get $elem kind
} -result "container"

test likec4-parse-component "parse component element" -body {
    set l [::sv::likec4::parse [file join [file dirname [info script]] fixtures valid.likec4]]
    set elem [dict get [dict get $l elements_by_name] proxy]
    dict get $elem kind
} -result "component"

test likec4-parse-parent "parse element parent" -body {
    set l [::sv::likec4::parse [file join [file dirname [info script]] fixtures valid.likec4]]
    set elem [dict get [dict get $l elements_by_name] proxy]
    dict get $elem parent
} -result "auth_shim"

test likec4-parse-relationships "parse relationships" -body {
    set l [::sv::likec4::parse [file join [file dirname [info script]] fixtures valid.likec4]]
    llength [dict get $l relationships]
} -result 1

test likec4-parse-rel-source "parse relationship source" -body {
    set l [::sv::likec4::parse [file join [file dirname [info script]] fixtures valid.likec4]]
    set rel [lindex [dict get $l relationships] 0]
    dict get $rel source
} -result "sentinel_integration.auth_shim"

cleanupTests
