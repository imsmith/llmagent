# spec-validator/lib/yang.tcl
namespace eval ::sv::yang {

    # Tokenize YANG source into a flat list of tokens
    # Tokens: words, open-brace, close-brace, semicolons
    proc tokenize {content} {
        set tokens [list]
        set i 0
        set len [string length $content]
        while {$i < $len} {
            set ch [string index $content $i]
            # Skip whitespace
            if {[string is space $ch]} {
                incr i
                continue
            }
            # Line comment
            if {$ch eq "/" && [string index $content [expr {$i+1}]] eq "/"} {
                set nl [string first "\n" $content $i]
                if {$nl == -1} { break }
                set i [expr {$nl + 1}]
                continue
            }
            # Block comment
            if {$ch eq "/" && [string index $content [expr {$i+1}]] eq "*"} {
                set end [string first "*/" $content $i]
                if {$end == -1} { error "unterminated block comment" }
                set i [expr {$end + 2}]
                continue
            }
            # Braces and semicolons
            if {$ch eq "\{" || $ch eq "\}" || $ch eq ";"} {
                lappend tokens $ch
                incr i
                continue
            }
            # Double-quoted string
            if {$ch eq "\""} {
                set end [string first "\"" $content [expr {$i+1}]]
                if {$end == -1} { error "unterminated string" }
                lappend tokens [string range $content [expr {$i+1}] [expr {$end-1}]]
                set i [expr {$end + 1}]
                continue
            }
            # Single-quoted string (YANG allows both; patterns commonly
            # use single quotes because they contain { } quantifiers
            # that must not be read as structural braces).
            if {$ch eq "'"} {
                set end [string first "'" $content [expr {$i+1}]]
                if {$end == -1} { error "unterminated single-quoted string" }
                lappend tokens [string range $content [expr {$i+1}] [expr {$end-1}]]
                set i [expr {$end + 1}]
                continue
            }
            # Unquoted word
            set start $i
            while {$i < $len} {
                set c [string index $content $i]
                if {[string is space $c] || $c eq "\{" || $c eq "\}" || $c eq ";"} {
                    break
                }
                incr i
            }
            lappend tokens [string range $content $start [expr {$i-1}]]
        }
        return $tokens
    }

    # Parse a block: consume tokens between open-brace and close-brace
    # Returns a list of statements, each statement is a 3-element list: keyword arg children
    proc parse_block {tokensVar posVar} {
        upvar $tokensVar tokens
        upvar $posVar pos
        set stmts [list]
        set len [llength $tokens]
        while {$pos < $len} {
            set tok [lindex $tokens $pos]
            if {$tok eq "\}"} {
                incr pos
                return $stmts
            }
            # keyword
            set keyword $tok
            incr pos
            set arg ""
            set children [list]
            if {$pos < $len} {
                set next [lindex $tokens $pos]
                if {$next eq "\{"} {
                    incr pos
                    set children [parse_block tokens pos]
                } elseif {$next eq ";"} {
                    incr pos
                } else {
                    set arg $next
                    incr pos
                    if {$pos < $len} {
                        set next2 [lindex $tokens $pos]
                        if {$next2 eq "\{"} {
                            incr pos
                            set children [parse_block tokens pos]
                        } elseif {$next2 eq ";"} {
                            incr pos
                        }
                    }
                }
            }
            lappend stmts [list $keyword $arg $children]
        }
        return $stmts
    }

    # Extract leaves from a list of statements
    proc extract_leaves {stmts} {
        set leaves [dict create]
        foreach stmt $stmts {
            lassign $stmt kw name children
            if {$kw eq "leaf"} {
                set leafdict [dict create type "" mandatory "false" default ""]
                foreach child $children {
                    lassign $child ckw carg cchildren
                    switch $ckw {
                        type      { dict set leafdict type $carg }
                        mandatory { dict set leafdict mandatory $carg }
                        default   { dict set leafdict default $carg }
                        description {}
                    }
                }
                if {[dict get $leafdict type] eq ""} {
                    error "parse error: leaf '$name' missing type"
                }
                dict set leaves $name $leafdict
            }
        }
        return $leaves
    }

    # Extract leaf-lists from statements
    proc extract_leaf_lists {stmts} {
        set leaflists [dict create]
        foreach stmt $stmts {
            lassign $stmt kw name children
            if {$kw eq "leaf-list"} {
                set lldict [dict create type ""]
                foreach child $children {
                    lassign $child ckw carg cchildren
                    if {$ckw eq "type"} { dict set lldict type $carg }
                }
                dict set leaflists $name $lldict
            }
        }
        return $leaflists
    }

    # Extract uses references from statements
    proc extract_uses {stmts} {
        set uses [list]
        foreach stmt $stmts {
            lassign $stmt kw name children
            if {$kw eq "uses"} {
                lappend uses $name
            }
        }
        return $uses
    }

    # Extract lists from statements
    proc extract_lists {stmts} {
        set lists [dict create]
        foreach stmt $stmts {
            lassign $stmt kw name children
            if {$kw eq "list"} {
                set listdict [dict create key "" leaves {} leaf-lists {} uses {} lists {}]
                foreach child $children {
                    lassign $child ckw carg cchildren
                    if {$ckw eq "key"} {
                        dict set listdict key $carg
                    }
                }
                dict set listdict leaves [extract_leaves $children]
                dict set listdict leaf-lists [extract_leaf_lists $children]
                dict set listdict uses [extract_uses $children]
                dict set listdict lists [extract_lists $children]
                dict set lists $name $listdict
            }
        }
        return $lists
    }

    # Parse a container from statements
    proc parse_container {stmts} {
        set result [dict create leaves {} leaf-lists {} uses {} lists {} containers {}]
        dict set result leaves [extract_leaves $stmts]
        dict set result leaf-lists [extract_leaf_lists $stmts]
        dict set result uses [extract_uses $stmts]
        dict set result lists [extract_lists $stmts]
        # Nested containers
        set containers [dict create]
        foreach stmt $stmts {
            lassign $stmt kw name children
            if {$kw eq "container"} {
                dict set containers $name [parse_container $children]
            }
        }
        dict set result containers $containers
        return $result
    }

    # Main parse entry point
    proc parse {filepath} {
        set fd [open $filepath r]
        set content [read $fd]
        close $fd

        set tokens [tokenize $content]
        set pos 0

        # Expect: module name open-brace
        if {[lindex $tokens 0] ne "module"} {
            error "parse error: expected 'module', got '[lindex $tokens 0]'"
        }
        set modname [lindex $tokens 1]
        # tokens index 2 should be the open-brace
        set pos 3
        set stmts [parse_block tokens pos]

        set result [dict create name $modname namespace "" prefix "" typedefs {} groupings {} containers {}]

        foreach stmt $stmts {
            lassign $stmt kw name children
            switch $kw {
                namespace {
                    dict set result namespace $name
                }
                prefix {
                    dict set result prefix $name
                }
                typedef {
                    set tddict [dict create]
                    foreach child $children {
                        lassign $child ckw carg cchildren
                        if {$ckw eq "type"} {
                            dict set tddict base-type $carg
                            # Extract enum values if enumeration
                            if {$carg eq "enumeration"} {
                                set enums [list]
                                foreach echild $cchildren {
                                    lassign $echild ekw ename echildren
                                    if {$ekw eq "enum"} {
                                        lappend enums $ename
                                    }
                                }
                                dict set tddict enums $enums
                            }
                        }
                    }
                    dict set result typedefs $name $tddict
                }
                grouping {
                    set grpdict [dict create leaves {} leaf-lists {} uses {}]
                    dict set grpdict leaves [extract_leaves $children]
                    dict set grpdict leaf-lists [extract_leaf_lists $children]
                    dict set grpdict uses [extract_uses $children]
                    dict set result groupings $name $grpdict
                }
                container {
                    dict set result containers $name [parse_container $children]
                }
            }
        }

        return $result
    }
}
