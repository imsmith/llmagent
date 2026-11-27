# spec-validator/tests/conformance_test.tcl
package require tcltest
namespace import ::tcltest::*

set libdir [file join [file dirname [info script]] .. lib]
source [file join $libdir conformance.tcl]

# Minimal YANG structure for testing
set yang_mods [dict create testmod [dict create \
    name testmod \
    containers [dict create session [dict create \
        leaves [dict create \
            cid [dict create type string mandatory true default ""] \
            is-valid [dict create type boolean mandatory false default true]] \
        leaf-lists {} uses {} lists {} containers {}]]]]

test conform-json-valid "valid JSON matches YANG" -body {
    set json_content {{"session": {"cid": "abc123", "is-valid": true}}}
    set errors [::sv::conform::check_json $json_content testmod $yang_mods]
    llength $errors
} -result 0

test conform-json-missing-mandatory "missing mandatory leaf flagged" -body {
    set json_content {{"session": {"is-valid": true}}}
    set errors [::sv::conform::check_json $json_content testmod $yang_mods]
    expr {[llength $errors] > 0}
} -result 1

test conform-json-extra-props "extra properties allowed" -body {
    set json_content {{"session": {"cid": "abc123", "is-valid": true, "extra": "ok"}}}
    set errors [::sv::conform::check_json $json_content testmod $yang_mods]
    llength $errors
} -result 0

test conform-code-transitions "code file has expected function names" -body {
    set code "proc process_event {args} {}\nproc handle_error {args} {}"
    set transitions [list process_event handle_error]
    set errors [::sv::conform::check_code_transitions $code $transitions]
    llength $errors
} -result 0

test conform-code-missing "missing function flagged" -body {
    set code "proc process_event {args} {}"
    set transitions [list process_event handle_error]
    set errors [::sv::conform::check_code_transitions $code $transitions]
    llength $errors
} -result 1

cleanupTests
