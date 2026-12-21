#!/usr/bin/env bash
# Prints the next wallpaper path: "shuffle" picks a random image different from the current one,
# "order" takes the next one in alphabetical order. Searches the same folders as the wallpaper picker.
mode="${1:-shuffle}"
cfg="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
cur="$(cat "$cfg/wallpaper" 2>/dev/null)"
p="$(xdg-user-dir PICTURES 2>/dev/null)"
list="$(find "$HOME/Pictures/Wallpapers" "$HOME/pictures/Wallpapers" "$p/Wallpapers" "$cfg/wallpapers" -maxdepth 3 -type f \
    \( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' -o -iname '*.bmp' -o -iname '*.avif' \) \
    2>/dev/null | sort -u)"
[ -n "$list" ] || exit 1
count="$(printf '%s\n' "$list" | wc -l)"
if [ "$count" -lt 2 ]; then printf '%s\n' "$list"; exit 0; fi
if [ "$mode" = "order" ]; then
    next="$(printf '%s\n' "$list" | awk -v cur="$cur" 'found { print; exit } $0 == cur { found = 1 }')"
    [ -n "$next" ] || next="$(printf '%s\n' "$list" | head -n1)"
else
    next="$(printf '%s\n' "$list" | grep -vxF -- "$cur" | shuf -n1)"
fi
printf '%s\n' "$next"
