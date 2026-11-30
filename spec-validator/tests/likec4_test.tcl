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
    set elem [dict get [dict get $l elements_by_name] sentinel_integration.auth_shim]
    dict get $elem kind
} -result "container"

test likec4-parse-component "parse component element" -body {
    set l [::sv::likec4::parse [file join [file dirname [info script]] fixtures valid.likec4]]
    set elem [dict get [dict get $l elements_by_name] sentinel_integration.auth_shim.proxy]
    dict get $elem kind
} -result "component"

test likec4-parse-parent "parse element parent" -body {
    set l [::sv::likec4::parse [file join [file dirname [info script]] fixtures valid.likec4]]
    set elem [dict get [dict get $l elements_by_name] sentinel_integration.auth_shim.proxy]
    dict get $elem parent
} -result "sentinel_integration.auth_shim"

test likec4-parse-relationships "parse relationships" -body {
    set l [::sv::likec4::parse [file join [file dirname [info script]] fixtures valid.likec4]]
    llength [dict get $l relationships]
} -result 1

test likec4-parse-rel-source "parse relationship source" -body {
    set l [::sv::likec4::parse [file join [file dirname [info script]] fixtures valid.likec4]]
    set rel [lindex [dict get $l relationships] 0]
    dict get $rel source
} -result "sentinel_integration.auth_shim"

set fx [file join [file dirname [info script]] fixtures]

test likec4-kinds-in "kinds found despite nested style braces" -body {
    set k [::sv::likec4::kinds_in [file join $fx assignment.likec4]]
    list [lsort [dict get $k element]] [dict get $k relationship]
} -result {{component container system} ipc}

test likec4-assignment-elements "assignment dialect yields the same six elements" -body {
    llength [dict get [::sv::likec4::parse [file join $fx assignment.likec4]] elements]
} -result 6

test likec4-assignment-fqn "elements are keyed by fqn" -body {
    set e [dict get [::sv::likec4::parse [file join $fx assignment.likec4]] elements_by_name]
    list [dict exists $e sentinel_integration.auth_shim.proxy] [dict get [dict get $e sentinel_integration.auth_shim] parent]
} -result {1 sentinel_integration}

test likec4-assignment-title "single-quoted titles" -body {
    dict get [dict get [dict get [::sv::likec4::parse [file join $fx assignment.likec4]] elements_by_name] sentinel_integration] title
} -result "Sentinel Integration"

test likec4-parse-ignores-model-in-prose "description containing 'model' does not open a model block" -body {
    llength [dict get [::sv::likec4::parse [file join $fx assignment.likec4]] elements]
} -result 6

test likec4-parse-unlabelled-relationship "two relationships, one kinded and scoped, one bare" -body {
    set rels [dict get [::sv::likec4::parse [file join $fx assignment.likec4]] relationships]
    set r0 [lindex $rels 0]; set r1 [lindex $rels 1]
    list [llength $rels] [dict get $r0 kind] [dict get $r0 scope] [dict get $r0 label] [dict get $r1 kind] [dict get $r1 label]
} -result {2 ipc sentinel_integration {sends data} {} {}}

test likec4-parse-views "views with of and include lists" -body {
    set v [dict get [::sv::likec4::parse [file join $fx assignment.likec4]] views]
    list [llength $v] [dict get [lindex $v 0] includes] [dict get [lindex $v 1] of] [dict get [lindex $v 1] includes]
} -result {2 {sentinel_integration sentinel_integration.auth_shim} sentinel_integration.auth_shim *}

test likec4-parse-with-passed-kinds "a file without specification parses when kinds are passed" -body {
    set fd [file tempfile tmp nospec.likec4]
    puts $fd "model {\n  extend sentinel_integration {\n    extra = container {\n      title 'Extra'\n    }\n  }\n}"
    close $fd
    set p [::sv::likec4::parse $tmp {system container component}]
    file delete $tmp
    list [llength [dict get $p elements]] [dict get [lindex [dict get $p elements] 0] fqn]
} -result {1 sentinel_integration.extra}

proc load_ws {args} {
    set diags [dict create]; set decl [dict create element {} relationship {} deploymentNode {}]
    foreach f [list assignment.likec4 {*}$args] {
        set p [file join $::fx $f]
        dict for {k v} [::sv::likec4::kinds_in $p] { dict set decl $k [lsort -unique [concat [dict get $decl $k] $v]] }
    }
    foreach f [list assignment.likec4 {*}$args] {
        dict set diags [file rootname $f] [::sv::likec4::parse [file join $::fx $f] [dict get $decl element]]
    }
    return [list $diags $decl]
}

test check-clean "assignment fixture passes every check" -body {
    ::sv::likec4::check {*}[load_ws]
} -result {}

test check-undeclared-kind "undeclared element kind" -body {
    ::sv::likec4::check {*}[load_ws broken-kind.likec4]
} -match glob -result {*undeclared element kind 'silo'*}

test check-duplicate-top-level "duplicate top-level element" -body {
    ::sv::likec4::check {*}[load_ws broken-dup.likec4]
} -match glob -result {*duplicate top-level element 'sentinel_integration'*}

test check-dangling-relationship "dangling relationship end" -body {
    ::sv::likec4::check {*}[load_ws broken-rel.likec4]
} -match glob -result {*relationship end 'nowhere' does not resolve*}

test check-dangling-view "view include does not resolve" -body {
    ::sv::likec4::check {*}[load_ws broken-view.likec4]
} -match glob -result {*view ctx: 'sentinel_integration.ghost' does not resolve*}

test check-resolves-scoped-ends "ends inside extend resolve against the scope" -body {
    ::sv::likec4::check {*}[load_ws scoped.likec4]
} -result {}

test check-skips-deployment-file "deployment-only file is not an error" -body {
    ::sv::likec4::check {*}[load_ws deploy.likec4]
} -result {}

test parse-inline-title-and-bare "inline titles, bodiless elements, comments, dot-kind and bodied relationships" -body {
    set p [::sv::likec4::parse [file join $fx forms.likec4] {system container component}]
    set e [dict get $p elements_by_name]
    set rels [dict get $p relationships]
    list [dict get [dict get $e sentinel_integration.inline] title] [dict exists $e sentinel_integration.inline.kid] [dict get [dict get $e sentinel_integration.inline.kid] title] [dict exists $e sentinel_integration.bare] [llength $rels] [dict get [lindex $rels 0] label] [dict get [lindex $rels 1] kind] [dict get [lindex $rels 2] label]
} -result {{Inline title} 1 Kid 1 3 x ipc {with body}}

test check-forms-clean "the forms fixture passes every check" -body {
    ::sv::likec4::check {*}[load_ws forms.likec4]
} -result {}

test check-unrecognised-relationship "a relationship line the parser cannot read is an error, not a skip" -body {
    ::sv::likec4::check {*}[load_ws broken-relform.likec4]
} -match glob -result {*unrecognised relationship*broken-relform.likec4*}

test check-brace-in-quotes "a brace inside a quoted description does not swallow the views block" -body {
    ::sv::likec4::check {*}[load_ws broken-brace.likec4]
} -match glob -result {*view v1: 'sentinel_integration.ghost' does not resolve*}

cleanupTests
