#!/usr/bin/env tclsh
#
# Tests for scripts/mdlint.tcl (the four house markdown rules plus front
# matter and box-drawing) and the structural checks on arch/mrd.md,
# arch/prd.md, ISSUES.md and the MRD/PRD source extract.
#
# Run: tclsh test/tcl/mdlint_test.tcl

package require tcltest 2.5
namespace import ::tcltest::*

set here [file dirname [file normalize [info script]]]
set root [file normalize [file join $here .. ..]]
set lint [file join $root scripts mdlint.tcl]
set fixdir [makeDirectory mdlint_fixtures]

# Write a fixture, run the linter on it, return {exitcode output}.
proc lint_text {name body} {
    set path [file join $::fixdir $name]
    set fh [open $path w]
    puts -nonewline $fh $body
    close $fh
    set code 0
    set out ""
    if {[catch {exec tclsh $::lint $path} out opts]} {
        set code [lindex [dict get $opts -errorcode] end]
    }
    return [list $code $out]
}

proc rule_of {name body rule} {
    lassign [lint_text $name $body] code out
    expr {$code == 1 && [string first $rule $out] >= 0}
}

# ---------------------------------------------------------------------------
# Linter rules
# ---------------------------------------------------------------------------

test md040-fence-needs-language {bare fence is MD040} -body {
    rule_of md040.md "# T\n\n```\nx\n```\n" MD040
} -result 1

test md031-fence-needs-blank-lines {fence hugging text is MD031} -body {
    rule_of md031.md "# T\n\ntext\n```bash\nx\n```\n\n" MD031
} -result 1

test md032-list-needs-blank-lines {list hugging text is MD032} -body {
    rule_of md032.md "# T\n\ntext\n- a\n- b\n\n" MD032
} -result 1

test md024-duplicate-heading {same heading twice is MD024} -body {
    rule_of md024.md "# T\n\n## Same\n\nx\n\n## Same\n\ny\n" MD024
} -result 1

test md024-siblings-only {same subheading under different parents is allowed} -body {
    lint_text md024ok.md "# T\n\n## A\n\n### Symptom\n\nx\n\n## B\n\n### Symptom\n\ny\n"
} -result {0 {}}

test frontmatter-forbidden {leading --- is FRONTMATTER} -body {
    rule_of fm.md "---\ntitle: x\n---\n\n# T\n" FRONTMATTER
} -result 1

test boxdraw-forbidden {unicode box drawing is BOXDRAW} -body {
    rule_of box.md "# T\n\n───\n" BOXDRAW
} -result 1

test clean-file-passes {a lint-clean file exits 0 with no output} -body {
    lint_text clean.md "# T\n\nIntro.\n\n- a\n- b\n\n```bash\necho hi\n```\n\nDone.\n"
} -result {0 {}}

cleanupTests
