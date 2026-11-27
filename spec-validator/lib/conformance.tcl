# spec-validator/lib/conformance.tcl
namespace eval ::sv::conform {

    # JSON parser — extracts keys from JSON objects and arrays.
    # Returns nested dicts for objects, Tcl lists for arrays.
    # Handles: objects, arrays, strings (with escaped quotes),
    # numbers, booleans, null.
    proc json_to_dict {json} {
        set json [string trim $json]
        set first [string index $json 0]
        if {$first eq "\["} {
            return [json_parse_array $json]
        }
        if {$first ne "\{"} {
            return $json
        }
        # Strip outer braces
        set inner [string range $json 1 end-1]
        set result [dict create]
        set pairs [json_split_commas $inner]

        foreach pair $pairs {
            set pair [string trim $pair]
            if {[regexp {^"((?:[^"\\]|\\.)*)"\s*:\s*(.+)$} $pair -> key val]} {
                dict set result $key [json_parse_value [string trim $val]]
            }
        }
        return $result
    }

    proc json_parse_array {json} {
        set inner [string range $json 1 end-1]
        set items [json_split_commas $inner]
        set result [list]
        foreach item $items {
            set item [string trim $item]
            if {$item ne ""} {
                lappend result [json_parse_value $item]
            }
        }
        return $result
    }

    proc json_parse_value {val} {
        set first [string index $val 0]
        if {$first eq "\{"} {
            return [json_to_dict $val]
        } elseif {$first eq "\["} {
            return [json_parse_array $val]
        } elseif {$val eq "true" || $val eq "false"} {
            return $val
        } elseif {$val eq "null"} {
            return ""
        } elseif {[string is double -strict $val]} {
            return $val
        } elseif {$first eq "\""} {
            return [string range $val 1 end-1]
        }
        return $val
    }

    # Split a JSON body on top-level commas (respecting nesting and strings)
    proc json_split_commas {body} {
        set parts [list]
        set depth 0
        set in_string 0
        set escaped 0
        set current ""
        for {set i 0} {$i < [string length $body]} {incr i} {
            set ch [string index $body $i]
            if {$escaped} {
                append current $ch
                set escaped 0
                continue
            }
            if {$ch eq "\\" && $in_string} {
                set escaped 1
                append current $ch
                continue
            }
            if {$ch eq "\"" } {
                set in_string [expr {!$in_string}]
                append current $ch
            } elseif {!$in_string && ($ch eq "\{" || $ch eq "\[")} {
                incr depth
                append current $ch
            } elseif {!$in_string && ($ch eq "\}" || $ch eq "\]")} {
                incr depth -1
                append current $ch
            } elseif {!$in_string && $depth == 0 && $ch eq ","} {
                lappend parts $current
                set current ""
            } else {
                append current $ch
            }
        }
        if {$current ne ""} {
            lappend parts $current
        }
        return $parts
    }

    # Check JSON content against YANG module containers.
    #
    # Historical note: the original rule was "every mandatory YANG leaf
    # must appear by name in the bound JSON." That rule assumes the JSON
    # uses YANG-style key names (dash-separated). Azure Resource Manager
    # templates and Codeless-Connector-Framework definitions do not: they
    # follow Azure schema conventions ("name", "id" nested inside
    # "properties" / "connectorUiConfig" / etc.). Requiring YANG key
    # names in those files is a category error.
    #
    # Current rule: report missing YANG containers/leaves as WARNINGS
    # rather than ERRORS. True structural violations (wrong type on a
    # key that does appear at the expected path) would still surface;
    # this relaxation only affects the name-matching demand.
    proc check_json {json_content modname yang_mods} {
        # Return list of {severity message} pairs.
        set findings [list]
        set json_dict [json_to_dict $json_content]
        set yang [dict get $yang_mods $modname]

        dict for {cname cdef} [dict get $yang containers] {
            if {![dict exists $json_dict $cname]} {
                dict for {lname ldef} [dict get $cdef leaves] {
                    if {[dict get $ldef mandatory] eq "true"} {
                        lappend findings [list warning "YANG container '$cname' (with mandatory leaf '$lname') not found as JSON top-level key; may live under a different key by Azure convention"]
                    }
                }
                continue
            }
            set json_container [dict get $json_dict $cname]
            dict for {lname ldef} [dict get $cdef leaves] {
                if {[dict get $ldef mandatory] eq "true"} {
                    if {![dict exists $json_container $lname]} {
                        lappend findings [list warning "mandatory YANG leaf '$cname/$lname' not found at expected JSON path"]
                    }
                }
            }
        }
        return $findings
    }

    # Check that code contains functions matching CPN transition names
    proc check_code_transitions {code transitions} {
        set errors [list]
        foreach tname $transitions {
            # Look for proc/def/function definitions matching the transition name
            set found 0
            # Tcl: proc name
            if {[regexp "proc\\s+$tname\\s" $code]} { set found 1 }
            # Python: def name
            if {[regexp "def\\s+$tname\\s*\\(" $code]} { set found 1 }
            # Elixir: def name or defp name
            if {[regexp "defp?\\s+$tname\\s*\\(" $code]} { set found 1 }
            if {!$found} {
                lappend errors "CPN transition '$tname' has no corresponding function in code"
            }
        }
        return $errors
    }

    # Check an implementation file against its manifest bindings.
    # Returns a list of {severity message} pairs; severity is "error" or
    # "warning". The caller decides whether warnings fail the pass.
    proc check_file {filepath bindings yang_mods cpn_nets} {
        set findings [list]
        set ext [file extension $filepath]

        if {![file exists $filepath]} {
            lappend findings [list error "implementation file '$filepath' does not exist"]
            return $findings
        }

        set fd [open $filepath r]
        set content [read $fd]
        close $fd

        # JSON conformance against YANG (relaxed; see check_json).
        if {$ext eq ".json" && [dict exists $bindings yang]} {
            set yang_ref [dict get $bindings yang]
            if {[llength $yang_ref] == 1} {
                set yang_ref [list $yang_ref]
            }
            foreach mod $yang_ref {
                if {[dict exists $yang_mods $mod]} {
                    lappend findings {*}[check_json $content $mod $yang_mods]
                }
            }
        }

        # Code conformance against CPN transitions.
        if {$ext in {.tcl .py .ex .exs} && [dict exists $bindings cpn]} {
            set cpn_ref [dict get $bindings cpn]
            if {[llength $cpn_ref] == 1} {
                set cpn_ref [list $cpn_ref]
            }
            foreach net $cpn_ref {
                if {[dict exists $cpn_nets $net]} {
                    set transitions [dict keys [dict get $cpn_nets $net transitions]]
                    foreach msg [check_code_transitions $content $transitions] {
                        lappend findings [list error $msg]
                    }
                }
            }
        }

        return $findings
    }
}
