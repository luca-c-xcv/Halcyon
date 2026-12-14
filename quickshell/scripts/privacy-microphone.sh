#!/usr/bin/env bash
set -o pipefail
if command -v pactl >/dev/null 2>&1 && command -v jq >/dev/null 2>&1; then
    pactl -f json list source-outputs | jq -r '
        .[]? | select(.corked != true)
        | (.properties["application.name"] // .properties["application.process.binary"] // "app") as $n
        | select($n != "PulseAudio Volume Control" and $n != "pavucontrol")
        | "mic\t" + $n'
else
    echo "Microphone detection requires pactl and jq." >&2
    exit 1
fi
