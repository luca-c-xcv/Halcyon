#!/usr/bin/env bash
# Wallpaper helper (swaybg is used because it needs no GPU render node, like the original setup).
#   wallpaper.sh set <file>   remember <file> and show it
#   wallpaper.sh restore      show the remembered wallpaper (or dark_minimal.png)
#   wallpaper.sh current      print the remembered wallpaper path
cfg="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
state="$cfg/wallpaper"
fallback="$cfg/wallpapers/dark_minimal.png"

show() {
    pkill -x swaybg 2>/dev/null
    sleep 0.1
    setsid swaybg -m fill -i "$1" >/dev/null 2>&1 &
}

case "${1:-}" in
    set)
        [ -f "${2:-}" ] || { echo "no such file: ${2:-}" >&2; exit 1; }
        printf '%s\n' "$2" > "$state"
        show "$2"
        ;;
    restore)
        file="$(cat "$state" 2>/dev/null)"
        [ -f "$file" ] || file="$fallback"
        [ -f "$file" ] && show "$file"
        ;;
    current)
        cat "$state" 2>/dev/null || echo "$fallback"
        ;;
    *)
        echo "usage: $0 set <file> | restore | current" >&2
        exit 1
        ;;
esac
