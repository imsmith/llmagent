# Guards that keep the written docs in step with lib/. Run from the repo
# root: tclsh test/tcl/docs_test.tcl. See
# docs/superpowers/specs/2026-11-30-docs-refresh-design.md.
package require tcltest
namespace import ::tcltest::*

set root [file normalize [file join [file dirname [info script]] .. ..]]

proc slurp {path} {
    set fh [open $path r]
    fconfigure $fh -encoding utf-8
    set text [read $fh]
    close $fh
    return $text
}

proc lib_files {} {
    global root
    lsort [split [string trim [exec find [file join $root lib] -name *.ex]] "\n"]
}

# Every column-0 defmodule in a file that does not switch its moduledoc off.
proc public_modules {} {
    set mods {}
    foreach f [lib_files] {
        set text [slurp $f]
        if {[string first "@moduledoc false" $text] >= 0} continue
        foreach line [split $text "\n"] {
            if {[regexp {^defmodule ([A-Za-z0-9_.]+)} $line -> m]} { lappend mods $m }
        }
    }
    lsort $mods
}

# Whole-name match: LLMAgent.Tool is not satisfied by LLMAgent.Tool.Kinds.
proc names? {text m} {
    set pat [string cat {(^|[^A-Za-z0-9_.])} [string map {. \\.} $m] {([^A-Za-z0-9_.]|$)}]
    regexp $pat $text
}

proc missing_from {text} {
    set missing {}
    foreach m [public_modules] {
        if {![names? $text $m]} { lappend missing $m }
    }
    return $missing
}

test readme-names-every-public-module {every public module is named in README.md} -body {
    missing_from [slurp [file join $root README.md]]
} -result {}

test exdoc-groups-every-public-module {every public module is in the docs: block of mix.exs} -body {
    set text [slurp [file join $root mix.exs]]
    set at [string first "defp docs do" $text]
    set block [string range $text $at end]
    set to [string first "\n  end\n" $block]
    missing_from [string range $block 0 $to]
} -result {}

test doctests-registered {every lib module with an iex> example is doctested} -body {
    set suite [slurp [file join $root test doctest_test.exs]]
    set missing {}
    foreach f [lib_files] {
        set text [slurp $f]
        if {[string first "iex>" $text] < 0} continue
        if {![regexp -line {^defmodule ([A-Za-z0-9_.]+)} $text -> m]} continue
        set pat [string cat {(?n)^\s*doctest } [string map {. \\.} $m] {(\s|$)}]
        if {![regexp $pat $suite]} { lappend missing $m }
    }
    lsort $missing
} -result {}

proc ::tcltest::cleanupTestsHook {} {
    if {$::tcltest::numTests(Failed) > 0} { exit 1 }
}
cleanupTests
