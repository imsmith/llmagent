# spec-validator/tests/yang_test.tcl
package require tcltest
namespace import ::tcltest::*

set libdir [file join [file dirname [info script]] .. lib]
source [file join $libdir yang.tcl]

test yang-parse-module "parse module name" -body {
    set y [::sv::yang::parse [file join [file dirname [info script]] fixtures valid.yang]]
    dict get $y name
} -result "testmod"

test yang-parse-namespace "parse namespace" -body {
    set y [::sv::yang::parse [file join [file dirname [info script]] fixtures valid.yang]]
    dict get $y namespace
} -result "urn:test:testmod"

test yang-parse-prefix "parse prefix" -body {
    set y [::sv::yang::parse [file join [file dirname [info script]] fixtures valid.yang]]
    dict get $y prefix
} -result "tm"

test yang-parse-typedef "parse typedef" -body {
    set y [::sv::yang::parse [file join [file dirname [info script]] fixtures valid.yang]]
    dict exists $y typedefs severity-level
} -result 1

test yang-parse-container "parse container with leaves" -body {
    set y [::sv::yang::parse [file join [file dirname [info script]] fixtures valid.yang]]
    set session [dict get $y containers session]
    dict get $session leaves cid type
} -result "string"

test yang-parse-mandatory "parse mandatory flag" -body {
    set y [::sv::yang::parse [file join [file dirname [info script]] fixtures valid.yang]]
    set session [dict get $y containers session]
    dict get $session leaves cid mandatory
} -result "true"

test yang-parse-default "parse default value" -body {
    set y [::sv::yang::parse [file join [file dirname [info script]] fixtures valid.yang]]
    set session [dict get $y containers session]
    dict get $session leaves is-valid default
} -result "true"

test yang-parse-grouping "parse grouping" -body {
    set y [::sv::yang::parse [file join [file dirname [info script]] fixtures valid.yang]]
    dict exists $y groupings common-fields
} -result 1

test yang-parse-uses "parse uses reference" -body {
    set y [::sv::yang::parse [file join [file dirname [info script]] fixtures valid.yang]]
    set event [dict get $y containers event]
    lsearch -exact [dict get $event uses] "common-fields"
} -result 0

test yang-parse-list "parse list with key" -body {
    set y [::sv::yang::parse [file join [file dirname [info script]] fixtures valid.yang]]
    set event [dict get $y containers event]
    dict get $event lists tags key
} -result "name"

test yang-invalid "reject invalid YANG" -body {
    ::sv::yang::parse [file join [file dirname [info script]] fixtures invalid.yang]
} -returnCodes error -match glob -result "*parse error*"

cleanupTests
