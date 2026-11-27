# spec-validator/lib/report.tcl
namespace eval ::sv::report {

    proc pass_result {passname status errors} {
        set marker [expr {$status eq "ok" ? "PASS" : "FAIL"}]
        set output "  \[$marker\] $passname"
        if {$status ne "ok" && [llength $errors] > 0} {
            append output "\n"
            foreach err $errors {
                append output "         - $err\n"
            }
        }
        return $output
    }

    proc summary {results} {
        set output "Validation Results:\n"
        set all_ok 1
        set total_errors 0
        foreach r $results {
            lassign $r name status nerrors
            set errors [list]
            if {$status ne "ok"} {
                set all_ok 0
                # Generate placeholder error messages for count
                for {set i 0} {$i < $nerrors} {incr i} {
                    lappend errors "error $i"
                }
            }
            append output [pass_result $name $status $errors]
            append output "\n"
            incr total_errors $nerrors
        }
        if {$all_ok} {
            append output "\nAll passes succeeded.\n"
        } else {
            append output "\nValidation failed with $total_errors error(s).\n"
        }
        return $output
    }

    proc trace_matrix {matrix} {
        set output "Traceability Matrix:\n"
        append output [format "  %-40s %-15s %-15s %s\n" "File" "YANG" "CPN" "Gherkin"]
        append output "  [string repeat - 90]\n"
        dict for {filepath entry} $matrix {
            set yang_str [dict get $entry yang]
            set cpn_str [dict get $entry cpn]
            set gherkin_str [join [dict get $entry gherkin] ", "]
            append output [format "  %-40s %-15s %-15s %s\n" $filepath $yang_str $cpn_str $gherkin_str]
        }
        return $output
    }

    proc gaps {gap_list} {
        set output "Unimplemented Spec Items:\n"
        if {[llength $gap_list] == 0} {
            append output "  None — all spec items have implementation bindings.\n"
        } else {
            foreach g $gap_list {
                append output "  - $g\n"
            }
        }
        return $output
    }

    proc orphans {orphan_list} {
        set output "Untraced Implementation Files:\n"
        if {[llength $orphan_list] == 0} {
            append output "  None — all implementation files are bound to specs.\n"
        } else {
            foreach o $orphan_list {
                append output "  - $o\n"
            }
        }
        return $output
    }
}
