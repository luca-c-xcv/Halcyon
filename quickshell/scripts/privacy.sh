#!/usr/bin/env bash
# Prints one line per active capture: "mic<TAB>app" for microphone streams, "cam<TAB>process" for webcams.
if command -v pactl >/dev/null 2>&1 && command -v jq >/dev/null 2>&1; then
    pactl -f json list source-outputs 2>/dev/null | jq -r '
        .[]? | select(.corked != true)
        | (.properties["application.name"] // .properties["application.process.binary"] // "app") as $n
        | select($n != "PulseAudio Volume Control" and $n != "pavucontrol")
        | "mic\t" + $n' 2>/dev/null
fi
for p in /proc/[0-9]*; do
    ls -l "$p"/fd 2>/dev/null | grep -q '/dev/video' || continue
    c="$(cat "$p"/comm 2>/dev/null)"
    case "$c" in pipewire|wireplumber|"") continue ;; esac
    printf 'cam\t%s\n' "$c"
done | sort -u
