#!/bin/sh
# Settings backup for halcyon.
#   backup.sh export [DIR]            writes DIR/halcyon-backup-<date>.tar.gz (default DIR: $HOME); prints its path
#   backup.sh import FILE [--hypr]    restores qs-settings.json (and hyprland.conf with --hypr); old files get a .bak
cfg="${XDG_CONFIG_HOME:-$HOME/.config}/hypr"
# Archives hold personal settings: keep them readable by the owner only.
umask 077

case "$1" in
export)
    dir="${2:-$HOME}"
    out="$dir/halcyon-backup-$(date +%Y%m%d-%H%M%S).tar.gz"
    files=""
    for f in qs-settings.json hyprland.conf; do [ -f "$cfg/$f" ] && files="$files $f"; done
    [ -n "$files" ] || { echo "nothing to back up" >&2; exit 1; }
    # shellcheck disable=SC2086
    tar -czf "$out" -C "$cfg" $files || exit 1
    echo "$out"
    ;;
import)
    file="$2"
    [ -f "$file" ] || { echo "file not found: $file" >&2; exit 1; }
    list="$(tar -tzf "$file" 2>/dev/null)" || { echo "not a valid backup archive" >&2; exit 1; }
    echo "$list" | grep -qx 'qs-settings.json' || { echo "archive has no qs-settings.json" >&2; exit 1; }
    members="qs-settings.json"
    if [ "$3" = "--hypr" ] && echo "$list" | grep -qx 'hyprland.conf'; then members="$members hyprland.conf"; fi
    stamp="$(date +%s)"
    mkdir -p "$cfg"
    for m in $members; do [ -f "$cfg/$m" ] && cp "$cfg/$m" "$cfg/$m.bak.$stamp"; done
    # shellcheck disable=SC2086
    tar -xzf "$file" -C "$cfg" --no-same-owner $members || exit 1
    echo "restored: $members"
    ;;
*)
    echo "usage: backup.sh export [DIR] | import FILE [--hypr]" >&2
    exit 2
    ;;
esac
