#!/bin/sh
# Remembers that the session is locked, so the supervisor can lock again if Quickshell
# crashes while the screen is locked. The marker lives in the runtime directory and is
# removed on logout. Usage: lock-state.sh set|clear|check
dir="${XDG_RUNTIME_DIR:-}"
[ -n "$dir" ] && [ -d "$dir" ] || exit 1
marker="$dir/halcyon-locked"
case "$1" in
    set) : > "$marker" ;;
    clear) rm -f "$marker" ;;
    check) [ -e "$marker" ] ;;
    *) echo "Usage: $0 set|clear|check" >&2; exit 2 ;;
esac
