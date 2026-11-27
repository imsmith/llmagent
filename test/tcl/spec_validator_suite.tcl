# Runs the copied spec-validator's own tcltest suite and exits 1 on failure.
package require tcltest
set here [file dirname [file normalize [info script]]]
::tcltest::configure -testdir [file join $here .. .. spec-validator tests] -file *_test.tcl -singleproc 1
proc ::tcltest::cleanupTestsHook {} {
    if {$::tcltest::numTests(Failed) > 0} { exit 1 }
}
::tcltest::runAllTests
