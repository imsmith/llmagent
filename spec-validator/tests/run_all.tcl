#!/usr/bin/env tclsh
package require tcltest
namespace import ::tcltest::*

configure {*}$argv -testdir [file dirname [file normalize [info script]]] -file *_test.tcl

runAllTests
