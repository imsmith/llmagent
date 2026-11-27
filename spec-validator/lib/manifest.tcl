namespace eval ::sv::manifest {
    proc parse {filepath} {
        set result [dict create version "" yang {} cpn {} likec4 {} gherkin {} implementation {}]
        set interp [interp create -safe]

        interp eval $interp {
            proc spec-manifest {version} {
                uplevel #0 [list set _sv_version $version]
            }
            proc yang {body} {
                uplevel #0 [list set _sv_yang $body]
            }
            proc cpn {body} {
                uplevel #0 [list set _sv_cpn $body]
            }
            proc likec4 {body} {
                uplevel #0 [list set _sv_likec4 $body]
            }
            proc gherkin {body} {
                uplevel #0 [list set _sv_gherkin $body]
            }
            proc implementation {body} {
                uplevel #0 [list set _sv_impl $body]
            }
        }

        set fd [open $filepath r]
        set content [read $fd]
        close $fd

        interp eval $interp $content

        set version [interp eval $interp {set _sv_version}]
        if {$version ne "1.0"} {
            interp delete $interp
            error "unsupported manifest version: $version"
        }

        dict set result version $version

        foreach section {yang cpn likec4 gherkin} {
            set varname "_sv_$section"
            set body [interp eval $interp [list set $varname]]
            foreach {name path} $body {
                dict set result $section $name $path
            }
        }

        set implbody [interp eval $interp {set _sv_impl}]
        foreach {implpath bindings} $implbody {
            set binddict [dict create]
            foreach {key val} $bindings {
                dict set binddict $key $val
            }
            dict set result implementation $implpath $binddict
        }

        interp delete $interp
        return $result
    }
}
