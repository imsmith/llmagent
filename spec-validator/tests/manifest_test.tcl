package require tcltest
namespace import ::tcltest::*

set libdir [file join [file dirname [info script]] .. lib]
source [file join $libdir manifest.tcl]

test manifest-parse-version "parse manifest version" -body {
    set m [::sv::manifest::parse [file join [file dirname [info script]] fixtures valid-manifest.tcl]]
    dict get $m version
} -result "1.0"

test manifest-parse-yang "parse yang declarations" -body {
    set m [::sv::manifest::parse [file join [file dirname [info script]] fixtures valid-manifest.tcl]]
    dict get $m yang testmod
} -result "fixtures/valid.yang"

test manifest-parse-cpn "parse cpn declarations" -body {
    set m [::sv::manifest::parse [file join [file dirname [info script]] fixtures valid-manifest.tcl]]
    dict get $m cpn testnet
} -result "fixtures/valid.cpn"

test manifest-parse-impl "parse implementation bindings" -body {
    set m [::sv::manifest::parse [file join [file dirname [info script]] fixtures valid-manifest.tcl]]
    dict get $m implementation {fixtures/orphan.py} yang
} -result "testmod"

test manifest-parse-impl-cpn "parse implementation cpn binding" -body {
    set m [::sv::manifest::parse [file join [file dirname [info script]] fixtures valid-manifest.tcl]]
    dict get $m implementation {fixtures/orphan.py} cpn
} -result "testnet"

test manifest-bad-version "reject bad version" -body {
    set tmpfile [::tcltest::makeFile {spec-manifest 2.0} bad-manifest.tcl]
    ::sv::manifest::parse $tmpfile
} -returnCodes error -match glob -result "*unsupported manifest version*"

cleanupTests
