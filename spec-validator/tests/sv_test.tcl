# spec-validator/tests/sv_test.tcl
package require tcltest
namespace import ::tcltest::*

set bindir [file join [file dirname [info script]] .. bin]
set sv [file join $bindir sv]
set testsdir [file dirname [info script]]
set fixturesdir [file join $testsdir fixtures]

test sv-help "sv with no args shows usage" -body {
    set result [exec tclsh $sv 2>@1]
} -returnCodes 1 -match glob -result "*Usage*"

test sv-validate-parse "sv validate --pass parse with valid fixtures" -body {
    exec tclsh $sv validate --pass parse --manifest [file join $fixturesdir valid-manifest.tcl] --basedir $testsdir
} -match glob -result "*PASS*parse*"

test sv-validate-consistency "sv validate --pass consistency" -body {
    exec tclsh $sv validate --pass parse --pass consistency --manifest [file join $fixturesdir valid-manifest.tcl] --basedir $testsdir
} -match glob -result "*PASS*consistency*"

test sv-trace-show "sv trace show" -body {
    exec tclsh $sv trace show --manifest [file join $fixturesdir valid-manifest.tcl] --basedir $testsdir
} -match glob -result "*Traceability*"

cleanupTests
