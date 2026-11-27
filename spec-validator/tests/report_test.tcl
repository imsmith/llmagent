# spec-validator/tests/report_test.tcl
package require tcltest
namespace import ::tcltest::*

set libdir [file join [file dirname [info script]] .. lib]
source [file join $libdir report.tcl]

test report-pass-ok "format passing pass" -body {
    set output [::sv::report::pass_result "parse" "ok" {}]
    string match "*PASS*parse*" $output
} -result 1

test report-pass-fail "format failing pass with errors" -body {
    set errors [list "missing leaf 'cid'" "bad type ref 'foo:bar'"]
    set output [::sv::report::pass_result "consistency" "fail" $errors]
    string match "*FAIL*consistency*" $output
} -result 1

test report-pass-fail-errors "errors listed in output" -body {
    set errors [list "missing leaf 'cid'"]
    set output [::sv::report::pass_result "consistency" "fail" $errors]
    string match "*missing leaf*" $output
} -result 1

test report-summary-all-pass "summary with all passes OK" -body {
    set results [list \
        [list manifest ok 0] \
        [list parse ok 0] \
        [list consistency ok 0] \
        [list coverage ok 0] \
        [list conformance ok 0] \
        [list orphans ok 0]]
    set output [::sv::report::summary $results]
    string match "*All passes succeeded*" $output
} -result 1

test report-summary-failure "summary with failure" -body {
    set results [list \
        [list manifest ok 0] \
        [list parse fail 3]]
    set output [::sv::report::summary $results]
    string match "*failed*" $output
} -result 1

test report-trace-matrix "format traceability matrix" -body {
    set matrix [dict create \
        {file1.py} [dict create file file1.py yang testmod cpn testnet gherkin {Feature::Scenario1}]]
    set output [::sv::report::trace_matrix $matrix]
    string match "*file1.py*testmod*testnet*" $output
} -result 1

cleanupTests
