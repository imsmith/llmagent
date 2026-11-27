namespace eval ::sv::cpn {

    proc parse {filepath} {
        set result [dict create version "" imports {} places {} init {} transitions {}]

        set interp [interp create -safe]

        # State variables in the safe interp
        interp eval $interp {
            set _cpn_version ""
            set _cpn_imports [list]
            set _cpn_places [dict create]
            set _cpn_init [dict create]
            set _cpn_transitions [dict create]

            proc cpn-spec {version} {
                set ::_cpn_version $version
            }

            proc yang {subcmd args} {
                if {$subcmd ne "import"} {
                    error "unknown yang subcommand: $subcmd"
                }
                foreach mod $args {
                    lappend ::_cpn_imports $mod
                }
            }

            proc place {name args} {
                set type ""
                foreach {flag val} $args {
                    if {$flag eq "-type"} { set type $val }
                }
                if {$type eq ""} {
                    error "place '$name' missing -type"
                }
                dict set ::_cpn_places $name [dict create type $type]
            }

            proc init {placename value} {
                dict set ::_cpn_init $placename $value
            }

            proc transition {name body} {
                set ::_cpn_current_t [dict create in {} out {} guard [dict create target "" expression ""] priority 0 label ""]

                # Define sub-commands for transition body
                proc in {args} {
                    dict set ::_cpn_current_t in $args
                }
                proc out {args} {
                    dict set ::_cpn_current_t out $args
                }
                proc guard {spec} {
                    if {[llength $spec] != 2} {
                        error "guard requires {target expression}, got: $spec"
                    }
                    lassign $spec target expr
                    if {$target ni {local shell http retry}} {
                        error "guard target must be one of: local shell http retry (got '$target')"
                    }
                    dict set ::_cpn_current_t guard [dict create target $target expression $expr]
                }
                proc priority {n} {
                    dict set ::_cpn_current_t priority $n
                }
                proc label {s} {
                    dict set ::_cpn_current_t label $s
                }

                uplevel 1 $body

                # Clean up sub-command procs
                rename in ""
                rename out ""
                rename guard ""
                rename priority ""
                rename label ""

                dict set ::_cpn_transitions $name $::_cpn_current_t
            }
        }

        set fd [open $filepath r]
        set content [read $fd]
        close $fd

        interp eval $interp $content

        dict set result version [interp eval $interp {set _cpn_version}]
        dict set result imports [interp eval $interp {set _cpn_imports}]
        dict set result places [interp eval $interp {set _cpn_places}]
        dict set result init [interp eval $interp {set _cpn_init}]
        dict set result transitions [interp eval $interp {set _cpn_transitions}]

        interp delete $interp
        return $result
    }
}
