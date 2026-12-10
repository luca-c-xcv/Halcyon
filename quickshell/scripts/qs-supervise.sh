#!/bin/sh
# Runs Quickshell and restarts it if it crashes, so the bar/launcher never stay gone.
# A clean exit (e.g. `qs kill`) stops the loop; more than 5 crashes within 60 s gives up
# (to avoid a restart storm on a broken config) and sends a notification.
crashes=0
window_start=0
child=
report() {
    echo "$1" >&2
    if command -v logger >/dev/null 2>&1; then
        logger -t halcyon-supervisor -- "$1" || echo "Could not write supervisor event to the journal." >&2
    fi
}
stop() {
    trap - INT TERM HUP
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
    wait "$child"
    code=$?
    child=
    [ "$code" -eq 0 ] && exit 0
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
