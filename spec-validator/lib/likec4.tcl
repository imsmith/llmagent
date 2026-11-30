# spec-validator/lib/likec4.tcl
#
# Reads the LikeC4 subset used under arch/diagrams: both element forms
# (`kind name {` and `name = kind {`, with an optional inline title and an
# optional body), `extend` scopes, relationships in arrow or dot-kind form
# with optional label, technology and body, and views. Element kinds are
# workspace-wide: `parse` takes the kinds declared in other files and unions
# them with the file's own. A relationship line it cannot read is recorded
# as an error, never skipped.
namespace eval ::sv::likec4 {

    proc slurp {filepath} {
        set fd [open $filepath r]
        set content [read $fd]
        close $fd
        return $content
    }

    # Kinds declared in a file, found line by line so nested style blocks
    # inside a specification cannot truncate the scan.
    proc kinds_in {filepath} {
        set out [dict create element {} relationship {} deploymentNode {}]
        foreach line [split [slurp $filepath] "\n"] {
            if {[regexp {^\s*(element|relationship|deploymentNode)\s+(\w+)} $line -> what kind]} {
                dict lappend out $what $kind
            }
        }
        return $out
    }

    # Drop a // comment that is outside quotes.
    proc strip_comment {line} {
        set q ""
        set n [string length $line]
        for {set i 0} {$i < $n} {incr i} {
            set ch [string index $line $i]
            if {$q ne ""} {
                if {$ch eq $q} { set q "" }
            } elseif {$ch eq "'" || $ch eq "\""} {
                set q $ch
            } elseif {$ch eq "/" && [string index $line [expr {$i + 1}]] eq "/"} {
                return [string range $line 0 [expr {$i - 1}]]
            }
        }
        return $line
    }

    # Body of the brace block whose opening brace is on line $i: the lines
    # strictly between the opening brace and its match, braces inside quotes
    # not counted. Sets $nextVar to the index of the line after the close.
    proc body_lines {lines i nextVar} {
        upvar $nextVar next
        set n [llength $lines]
        set depth 0
        set opened 0
        set body [list]
        set q ""
        while {$i < $n} {
            set line [lindex $lines $i]
            incr i
            set cur ""
            foreach ch [split $line ""] {
                if {$q ne ""} {
                    if {$ch eq $q} { set q "" }
                } elseif {$ch eq "'" || $ch eq "\""} {
                    set q $ch
                } elseif {$ch eq "\x7b"} {
                    incr depth
                    if {!$opened} { set opened 1; set cur ""; continue }
                } elseif {$ch eq "\x7d"} {
                    incr depth -1
                    if {$opened && $depth == 0} {
                        if {[string trim $cur] ne ""} { lappend body $cur }
                        set next $i
                        return $body
                    }
                }
                if {$opened} { append cur $ch }
            }
            set q ""
            if {$opened && ($cur ne "" || [llength $body] > 0)} { lappend body $cur }
        }
        set next $i
        return $body
    }

    proc parse {filepath {kinds {}}} {
        set file [file tail $filepath]
        set result [dict create elements {} elements_by_name {} relationships {} views {} kinds_used {} errors {}]
        set known [lsort -unique [concat $kinds [dict get [kinds_in $filepath] element]]]

        set elements [list]
        set by_name [dict create]
        set rels [list]
        set views [list]
        set used [dict create element {} relationship {}]
        set errors [list]

        set lines [list]
        foreach raw [split [slurp $filepath] "\n"] { lappend lines [strip_comment $raw] }
        set n [llength $lines]
        set i 0
        while {$i < $n} {
            set t [string trim [lindex $lines $i]]
            if {[regexp {^model\s*\{} $t]} {
                set body [body_lines $lines $i i]
                parse_elements $body $known "" $file elements by_name rels used errors
                continue
            }
            if {[regexp {^views\s*\{} $t]} {
                set body [body_lines $lines $i i]
                parse_views $body $file views
                continue
            }
            incr i
        }

        dict set result elements $elements
        dict set result elements_by_name $by_name
        dict set result relationships $rels
        dict set result views $views
        dict set result kinds_used $used
        dict set result errors $errors
        return $result
    }

    # Relationship forms: `a -> b`, `a -[kind]-> b`, `a .kind b`, each with an
    # optional quoted label, optional quoted technology, optional brace body.
    set rel_tail {(?:\s+(["'])([^"']*)\4)?(?:\s+(["'])([^"']*)\6)?\s*(\{)?\s*$}
    variable re_arrow [string cat {^(\S+)\s+-(?:\[(\w+)\]-)?>\s+(\S+)} $rel_tail]
    variable re_dot [string cat {^(\S+)\s+\.(\w+)\s+(\S+)} $rel_tail]
    variable re_assign {^(\w+)\s*=\s*(\w+)(?:\s+(["'])([^"']*)\3)?\s*(\{)?\s*$}
    variable re_kindfirst {^(\w+)\s+(\w+)(?:\s+(["'])([^"']*)\3)?\s*(\{)?\s*$}

    proc parse_elements {lines known parent file elementsVar byNameVar relsVar usedVar errorsVar} {
        upvar $elementsVar elements
        upvar $byNameVar by_name
        upvar $relsVar rels
        upvar $usedVar used
        upvar $errorsVar errors
        variable re_arrow; variable re_dot; variable re_assign; variable re_kindfirst

        set n [llength $lines]
        set i 0
        while {$i < $n} {
            set t [string trim [lindex $lines $i]]
            if {$t eq ""} { incr i; continue }

            if {[regexp {^extend\s+(\S+)\s*\{} $t -> scope]} {
                set body [body_lines $lines $i i]
                parse_elements $body $known $scope $file elements by_name rels used errors
                continue
            }

            set is_rel 0
            if {[regexp $re_arrow $t -> src kind dst q label q2 tech brace]} {
                set is_rel 1
            } elseif {[regexp $re_dot $t -> src kind dst q label q2 tech brace]} {
                set is_rel 1
            }
            if {$is_rel} {
                lappend rels [dict create source $src target $dst label $label kind $kind scope $parent file $file]
                if {$kind ne ""} { dict lappend used relationship $kind }
                if {$brace ne ""} { body_lines $lines $i i } else { incr i }
                continue
            }
            if {[string first "->" $t] >= 0} {
                lappend errors "unrecognised relationship '$t' ($file)"
                incr i
                continue
            }

            set kind ""; set name ""; set title ""; set brace ""
            if {[regexp $re_assign $t -> n1 k1 q tt b]} {
                set name $n1; set kind $k1; set title $tt; set brace $b
            } elseif {[regexp $re_kindfirst $t -> k2 n2 q tt b] && $k2 in $known} {
                set name $n2; set kind $k2; set title $tt; set brace $b
            }
            if {$kind ne ""} {
                set fqn [expr {$parent eq "" ? $name : "$parent.$name"}]
                set rest [list]
                if {$brace ne ""} {
                    set body [body_lines $lines $i i]
                    set own 1
                    foreach bl $body {
                        if {[string first "\x7b" $bl] >= 0} { set own 0 }
                        if {$own && [regexp {^\s*title\s+(["'])(.*?)\1} $bl -> q tt]} { set title $tt } else { lappend rest $bl }
                    }
                } else {
                    incr i
                }
                set elem [dict create kind $kind name $name fqn $fqn title $title parent $parent file $file]
                lappend elements $elem
                dict set by_name $fqn $elem
                dict lappend used element $kind
                parse_elements $rest $known $fqn $file elements by_name rels used errors
                continue
            }
            incr i
        }
    }

    proc parse_views {lines file viewsVar} {
        upvar $viewsVar views
        set n [llength $lines]
        set i 0
        while {$i < $n} {
            set t [string trim [lindex $lines $i]]
            if {[regexp {^(?:deployment\s+)?view\s+(\w+)(?:\s+of\s+(\S+))?\s*\{} $t -> name of]} {
                set body [body_lines $lines $i i]
                set includes [list]
                foreach bl $body {
                    if {[regexp {^\s*include\s+(.*)$} $bl -> inc]} {
                        foreach part [split $inc ","] {
                            set p [string trim $part]
                            if {$p ne ""} { lappend includes $p }
                        }
                    }
                }
                lappend views [dict create name $name of $of includes $includes file $file]
                continue
            }
            incr i
        }
    }

    # Does $name resolve in $scope? A name resolves when it is a fqn in the
    # workspace, or scope.name is, walking the scope up one segment at a
    # time; `*` always resolves.
    proc resolves {name scope fqns} {
        if {$name eq "*" || [dict exists $fqns $name]} { return 1 }
        set parts [split $scope "."]
        while {[llength $parts] > 0} {
            if {[dict exists $fqns "[join $parts .].$name"]} { return 1 }
            set parts [lrange $parts 0 end-1]
        }
        return 0
    }

    # Semantic checks over the whole workspace. $diags is the manifest-key ->
    # parse-result dict; $declared the union of kinds_in over the workspace.
    # Returns a list of error strings, empty when clean.
    proc check {diags declared} {
        set errors [list]
        dict for {dname diag} $diags { lappend errors {*}[dict get $diag errors] }
        set fqns [dict create]
        set top [dict create]
        set ekinds [dict get $declared element]
        set rkinds [dict get $declared relationship]

        dict for {dname diag} $diags {
            foreach e [dict get $diag elements] {
                set fqn [dict get $e fqn]
                set file [dict get $e file]
                dict set fqns $fqn 1
                if {[dict get $e parent] eq ""} {
                    if {[dict exists $top $fqn]} {
                        lappend errors "duplicate top-level element '$fqn' ([dict get $top $fqn], $file)"
                    } else {
                        dict set top $fqn $file
                    }
                }
                if {[dict get $e kind] ni $ekinds} {
                    lappend errors "undeclared element kind '[dict get $e kind]' at $fqn ($file)"
                }
            }
        }

        dict for {dname diag} $diags {
            foreach r [dict get $diag relationships] {
                set file [dict get $r file]
                set kind [dict get $r kind]
                if {$kind ne "" && $kind ni $rkinds} {
                    lappend errors "undeclared relationship kind '$kind' ($file)"
                }
                foreach end {source target} {
                    set name [dict get $r $end]
                    if {![resolves $name [dict get $r scope] $fqns]} {
                        lappend errors "relationship end '$name' does not resolve ($file)"
                    }
                }
            }
            foreach v [dict get $diag views] {
                set file [dict get $v file]
                set vname [dict get $v name]
                set of [dict get $v of]
                if {$of ne "" && ![resolves $of "" $fqns]} {
                    lappend errors "view $vname: '$of' does not resolve ($file)"
                }
                foreach inc [dict get $v includes] {
                    if {![resolves $inc "" $fqns]} {
                        lappend errors "view $vname: '$inc' does not resolve ($file)"
                    }
                }
            }
        }
        return $errors
    }
}
