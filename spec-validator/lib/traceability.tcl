# spec-validator/lib/traceability.tcl
namespace eval ::sv::trace {

    # Pass 2: Check CPN place types resolve to YANG containers/groupings
    proc check_cpn_yang {cpn_nets yang_mods} {
        set errors [list]
        dict for {netname net} $cpn_nets {
            dict for {placename placedict} [dict get $net places] {
                set typeref [dict get $placedict type]
                # typeref is module:node
                if {![regexp {^([^:]+):(.+)$} $typeref -> mod node]} {
                    lappend errors "CPN $netname place '$placename': malformed type ref '$typeref'"
                    continue
                }
                if {![dict exists $yang_mods $mod]} {
                    lappend errors "CPN $netname place '$placename': YANG module '$mod' not found"
                    continue
                }
                set yang [dict get $yang_mods $mod]
                # Check containers, then groupings
                set found 0
                if {[dict exists $yang containers $node]} {
                    set found 1
                }
                if {[dict exists $yang groupings $node]} {
                    set found 1
                }
                if {!$found} {
                    lappend errors "CPN $netname place '$placename': YANG node '$node' not found in module '$mod'"
                }
            }
        }
        return $errors
    }

    # Pass 2: Check Gherkin @trace tags resolve to CPN transitions
    proc check_gherkin_cpn {gherkin_features cpn_nets} {
        set errors [list]
        dict for {fname feature} $gherkin_features {
            foreach scenario [dict get $feature scenarios] {
                foreach traceref [dict get $scenario traces] {
                    if {![regexp {^([^:]+):(.+)$} $traceref -> net transition]} {
                        lappend errors "Feature '$fname' scenario '[dict get $scenario name]': malformed @trace ref '$traceref'"
                        continue
                    }
                    if {![dict exists $cpn_nets $net]} {
                        lappend errors "Feature '$fname' scenario '[dict get $scenario name]': CPN net '$net' not found"
                        continue
                    }
                    if {![dict exists $cpn_nets $net transitions $transition]} {
                        lappend errors "Feature '$fname' scenario '[dict get $scenario name]': transition '$transition' not found in CPN net '$net'"
                    }
                }
            }
        }
        return $errors
    }

    # Pass 2: Check LikeC4 elements map to YANG modules
    # mapping is a dict: likec4-element-name -> yang-module-name (or "" to skip)
    proc check_likec4_yang {likec4_diags yang_mods mapping} {
        set errors [list]
        dict for {dname diag} $likec4_diags {
            foreach elem [dict get $diag elements] {
                set ename [dict get $elem name]
                if {[dict exists $mapping $ename]} {
                    set mod [dict get $mapping $ename]
                    if {$mod ne "" && ![dict exists $yang_mods $mod]} {
                        lappend errors "LikeC4 element '$ename' maps to YANG module '$mod' which does not exist"
                    }
                }
            }
        }
        return $errors
    }

    # Pass 3: Find YANG containers/groupings not referenced by any CPN place
    proc yang_node_coverage {yang_mods cpn_nets} {
        # Collect all YANG nodes referenced by CPN places
        set referenced [list]
        dict for {netname net} $cpn_nets {
            dict for {placename placedict} [dict get $net places] {
                set typeref [dict get $placedict type]
                if {[regexp {^([^:]+):(.+)$} $typeref -> mod node]} {
                    lappend referenced "$mod:$node"
                }
            }
        }

        # Check every YANG container is referenced
        set gaps [list]
        dict for {modname yang} $yang_mods {
            dict for {cname cdef} [dict get $yang containers] {
                set ref "$modname:$cname"
                if {[lsearch -exact $referenced $ref] == -1} {
                    lappend gaps $ref
                }
            }
        }
        return $gaps
    }

    # Pass 3: Find CPN transitions not covered by any Gherkin @trace
    proc cpn_transition_coverage {cpn_nets gherkin_features} {
        # Collect all traced transitions
        set traced [list]
        dict for {fname feature} $gherkin_features {
            foreach scenario [dict get $feature scenarios] {
                foreach traceref [dict get $scenario traces] {
                    if {[lsearch -exact $traced $traceref] == -1} {
                        lappend traced $traceref
                    }
                }
            }
        }

        # Check every CPN transition is traced
        set gaps [list]
        dict for {netname net} $cpn_nets {
            dict for {tname tdict} [dict get $net transitions] {
                set ref "$netname:$tname"
                if {[lsearch -exact $traced $ref] == -1} {
                    lappend gaps $ref
                }
            }
        }
        return $gaps
    }

    # Pass 5: Find implementation files on disk not in manifest
    proc find_orphan_files {manifest disk_files} {
        set bound [dict keys [dict get $manifest implementation]]
        set orphans [list]
        foreach f $disk_files {
            if {[lsearch -exact $bound $f] == -1} {
                lappend orphans $f
            }
        }
        return $orphans
    }

    # Pass 5: Find spec items (CPN nets) not bound to any implementation file
    proc find_unbound_specs {cpn_nets manifest} {
        # Collect all CPN nets referenced by implementation bindings
        set bound_nets [list]
        dict for {filepath bindings} [dict get $manifest implementation] {
            if {[dict exists $bindings cpn]} {
                set cpn_ref [dict get $bindings cpn]
                if {[llength $cpn_ref] == 1} {
                    # Single net name (not a list)
                    if {[lsearch -exact $bound_nets $cpn_ref] == -1} {
                        lappend bound_nets $cpn_ref
                    }
                } else {
                    foreach n $cpn_ref {
                        if {[lsearch -exact $bound_nets $n] == -1} {
                            lappend bound_nets $n
                        }
                    }
                }
            }
        }

        set unbound [list]
        dict for {netname net} $cpn_nets {
            if {[lsearch -exact $bound_nets $netname] == -1} {
                lappend unbound $netname
            }
        }
        return $unbound
    }

    # Build full traceability matrix (for sv trace show)
    proc build_matrix {yang_mods cpn_nets likec4_diags gherkin_features manifest} {
        set matrix [dict create]

        # For each implementation file, trace through to specs
        dict for {filepath bindings} [dict get $manifest implementation] {
            set entry [dict create file $filepath yang {} cpn {} gherkin {}]

            if {[dict exists $bindings yang]} {
                dict set entry yang [dict get $bindings yang]
            }
            if {[dict exists $bindings cpn]} {
                dict set entry cpn [dict get $bindings cpn]
            }

            # Find gherkin scenarios that trace to the bound CPN nets
            if {[dict exists $bindings cpn]} {
                set cpn_ref [dict get $bindings cpn]
                set scenarios [list]
                dict for {fname feature} $gherkin_features {
                    foreach s [dict get $feature scenarios] {
                        foreach t [dict get $s traces] {
                            if {[regexp {^([^:]+):} $t -> net]} {
                                if {$net eq $cpn_ref || [lsearch -exact $cpn_ref $net] != -1} {
                                    lappend scenarios "[dict get $feature name]::[dict get $s name]"
                                }
                            }
                        }
                    }
                }
                dict set entry gherkin $scenarios
            }

            dict set matrix $filepath $entry
        }
        return $matrix
    }
}
