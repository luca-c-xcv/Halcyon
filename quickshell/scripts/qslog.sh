#!/bin/sh
# Last lines of the running Quickshell log, without colour codes.
n="${1:-300}"
{ qs log --no-color --tail "$n" 2>&1 || qs log 2>&1 | tail -n "$n"; } | sed 's/\x1b\[[0-9;]*m//g' | tail -n "$n"
