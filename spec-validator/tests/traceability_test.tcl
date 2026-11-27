# spec-validator/tests/traceability_test.tcl
package require tcltest
namespace import ::tcltest::*

set libdir [file join [file dirname [info script]] .. lib]
source [file join $libdir traceability.tcl]

# Build minimal parsed structures for testing
set yang_mods [dict create testmod [dict create \
    name testmod \
    containers [dict create session [dict create \
        leaves [dict create cid [dict create type string mandatory true default ""] \
                            is-valid [dict create type boolean mandatory false default true]] \
        leaf-lists {} uses {} lists {} containers {}] \
      event [dict create \
        leaves [dict create severity [dict create type severity-level mandatory false default ""] \
                            message [dict create type string mandatory false default ""]] \
        leaf-lists {} uses {common-fields} lists {} containers {}]] \
    groupings [dict create common-fields [dict create \
        leaves [dict create timestamp [dict create type string mandatory false default ""] \
                            source-ip [dict create type string mandatory false default ""]] \
        leaf-lists {} uses {}]] \
    typedefs [dict create severity-level [dict create base-type enumeration]]]]

set cpn_nets [dict create testnet [dict create \
    version "1.0" \
    imports {testmod} \
    places [dict create \
        session [dict create type testmod:session] \
        event_queue [dict create type testmod:event] \
        processed [dict create type testmod:event] \
        error_state [dict create type testmod:event]] \
    init [dict create session {} event_queue {}] \
    transitions [dict create \
        process_event [dict create in {{session s} {event_queue evt}} out {{session $s} {processed $evt}} guard {$s(is-valid) == 1} priority 0 label ""] \
        handle_error [dict create in {{event_queue evt}} out {{error_state $evt}} guard {$evt(severity) eq "critical"} priority 1 label ""]]]]

set gherkin_features [dict create testfeature [dict create \
    name "Test feature" \
    background {} \
    scenarios [list \
        [dict create name "Process event" type scenario tags {} traces {testnet:process_event} steps {} examples {}] \
        [dict create name "Handle error" type scenario tags {} traces {testnet:handle_error} steps {} examples {}]]]]

set likec4_diags [dict create testdiag [dict create \
    elements [list \
        [dict create kind system name sentinel_integration title "Sentinel" parent ""] \
        [dict create kind container name auth_shim title "Auth Shim" parent sentinel_integration]] \
    elements_by_name [dict create \
        sentinel_integration [dict create kind system name sentinel_integration title "Sentinel" parent ""] \
        auth_shim [dict create kind container name auth_shim title "Auth Shim" parent sentinel_integration]] \
    relationships {}]]

# --- Consistency tests (Pass 2) ---

test trace-cpn-yang-valid "CPN place types resolve to YANG" -body {
    set errors [::sv::trace::check_cpn_yang $cpn_nets $yang_mods]
    llength $errors
} -result 0

test trace-cpn-yang-invalid "CPN bad type ref caught" -body {
    set bad_cpn [dict create badnet [dict create \
        imports {testmod} \
        places [dict create p1 [dict create type testmod:nonexistent]] \
        transitions {}]]
    set errors [::sv::trace::check_cpn_yang $bad_cpn $yang_mods]
    llength $errors
} -result 1

test trace-gherkin-cpn-valid "Gherkin @trace refs resolve to CPN transitions" -body {
    set errors [::sv::trace::check_gherkin_cpn $gherkin_features $cpn_nets]
    llength $errors
} -result 0

test trace-gherkin-cpn-invalid "Gherkin bad @trace ref caught" -body {
    set bad_gherkin [dict create f [dict create \
        scenarios [list [dict create name "bad" traces {testnet:nonexistent} steps {} examples {}]]]]
    set errors [::sv::trace::check_gherkin_cpn $bad_gherkin $cpn_nets]
    llength $errors
} -result 1

# --- LikeC4-YANG consistency tests (Pass 2) ---

test trace-likec4-yang-valid "LikeC4 elements map to YANG modules" -body {
    # sentinel_integration maps to testmod module
    set mapping [dict create sentinel_integration testmod auth_shim ""]
    set errors [::sv::trace::check_likec4_yang $likec4_diags $yang_mods $mapping]
    llength $errors
} -result 0

test trace-likec4-yang-invalid "LikeC4 element with bad YANG mapping caught" -body {
    set bad_mapping [dict create sentinel_integration nonexistent_module]
    set errors [::sv::trace::check_likec4_yang $likec4_diags $yang_mods $bad_mapping]
    expr {[llength $errors] > 0}
} -result 1

# --- Coverage tests (Pass 3) ---

test trace-cpn-coverage "every CPN transition covered by Gherkin" -body {
    set gaps [::sv::trace::cpn_transition_coverage $cpn_nets $gherkin_features]
    llength $gaps
} -result 0

test trace-cpn-coverage-gap "uncovered CPN transition detected" -body {
    set partial_gherkin [dict create f [dict create \
        scenarios [list [dict create name "only one" traces {testnet:process_event} steps {} examples {}]]]]
    set gaps [::sv::trace::cpn_transition_coverage $cpn_nets $partial_gherkin]
    llength $gaps
} -result 1

test trace-yang-coverage "every YANG container referenced by CPN" -body {
    set gaps [::sv::trace::yang_node_coverage $yang_mods $cpn_nets]
    # session and event are both referenced by CPN places
    llength $gaps
} -result 0

test trace-yang-coverage-gap "unreferenced YANG container detected" -body {
    set extra_yang [dict create testmod [dict create \
        name testmod \
        containers [dict create \
            session [dict create leaves {} leaf-lists {} uses {} lists {} containers {}] \
            event [dict create leaves {} leaf-lists {} uses {} lists {} containers {}] \
            unreferenced [dict create leaves {} leaf-lists {} uses {} lists {} containers {}]] \
        groupings {} typedefs {}]]
    set gaps [::sv::trace::yang_node_coverage $extra_yang $cpn_nets]
    llength $gaps
} -result 1

# --- Orphan tests (Pass 5) ---

test trace-orphan-impl "unbound implementation file detected" -body {
    set manifest [dict create implementation [dict create \
        {file1.py} [dict create yang testmod cpn testnet] \
        {file2.py} [dict create yang testmod cpn testnet]]]
    set disk_files [list "file1.py" "file2.py" "file3.py"]
    set orphans [::sv::trace::find_orphan_files $manifest $disk_files]
    llength $orphans
} -result 1

test trace-orphan-spec "unbound spec item detected" -body {
    set manifest [dict create implementation [dict create \
        {file1.py} [dict create yang testmod cpn testnet]]]
    # testnet has 2 transitions but only 1 file
    set unbound [::sv::trace::find_unbound_specs $cpn_nets $manifest]
    # This should be 0 — file1.py binds to testnet which covers both transitions
    llength $unbound
} -result 0

cleanupTests
