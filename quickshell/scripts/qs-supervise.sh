#!/bin/sh
# Runs Quickshell and restarts it if it crashes, so the bar/launcher never stay gone.
# A clean exit (e.g. `qs kill`) stops the loop; more than 5 crashes within 60 s gives up
# (to avoid a restart storm on a broken config) and sends a notification.
# If Quickshell crashed while the screen was locked, the compositor keeps showing its
# crash screen, so the new instance is asked to lock again once its IPC is ready.
state="$(dirname "$0")/lock-state.sh"
crashes=0
window_start=0
child=
relocker=
restarted=0
report() {
    echo "$1" >&2
    if command -v logger >/dev/null 2>&1; then
        logger -t halcyon-supervisor -- "$1" || echo "Could not write supervisor event to the journal." >&2
    fi
}
relock() {
    i=0
    while [ "$i" -lt 20 ]; do
        if qs ipc call lock lock >/dev/null 2>&1; then
            report "Locked the session again after the Quickshell crash."
            return 0
        fi
        i=$((i + 1))
        sleep 1
    done
    report "Could not lock the session again; run 'qs ipc call lock lock' or hyprlock."
}
stop() {
    trap - INT TERM HUP
    [ -n "$relocker" ] && kill "$relocker" 2>/dev/null
    if [ -n "$child" ]; then
        kill "$child" 2>/dev/null || :
        wait "$child" 2>/dev/null || :
    fi
    exit 0
}
trap stop INT TERM HUP
while :; do
    qs &
    child=$!
    if [ "$restarted" = 1 ] && "$state" check; then
        relock &
        relocker=$!
    fi
    wait "$child"
    code=$?
    child=
    [ -n "$relocker" ] && kill "$relocker" 2>/dev/null
    relocker=
    [ "$code" -eq 0 ] && exit 0
    restarted=1
    report "Quickshell exited unexpectedly with status $code."
    now=$(date +%s)
    if [ "$crashes" -eq 0 ] || [ $((now - window_start)) -gt 60 ]; then
        crashes=0
        window_start=$now
    fi
    crashes=$((crashes + 1))
    if [ "$crashes" -gt 5 ]; then
        report "Quickshell keeps crashing; gave up restarting. Run 'qs' in a terminal to see the error."
        command -v notify-send >/dev/null 2>&1 &&
            notify-send -u critical "Quickshell keeps crashing" "Gave up restarting. Run 'qs' in a terminal to see the error."
        exit "$code"
    fi
    sleep 1
done
