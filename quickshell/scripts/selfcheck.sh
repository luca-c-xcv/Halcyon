#!/bin/sh
# Lists the external tools halcyon uses: "<status>\t<tool>\t<what stops working without it>"
check() {
    if command -v "$1" >/dev/null 2>&1; then s=ok; else s=missing; fi
    printf '%s\t%s\t%s\n' "$s" "$1" "$2"
}
check_any() {
    for t in $1; do command -v "$t" >/dev/null 2>&1 && { printf 'ok\t%s\t%s\n' "$t" "$2"; return; }; done
    printf 'missing\t%s\t%s\n' "$(echo "$1" | tr ' ' '/')" "$2"
}
check hyprctl "Settings, workspaces, window rules, overview"
check hypridle "Idle lock / screen off / suspend"
check brightnessctl "Brightness slider, OSD, gestures"
check nmcli "Wi-Fi / network page and popup"
check pactl "Volume, mixer, microphone indicator"
check paplay "Notification sound"
check playerctl "Media play/pause keybind"
check cliphist "Clipboard history"
check wl-paste "Clipboard history (wl-clipboard)"
check wl-copy "Clipboard history (wl-clipboard)"
check_any "magick convert" "Accent from wallpaper, bar auto colour"
check swaybg "Wallpaper"
check hyprsunset "Night light"
check udisksctl "USB mount / unmount"
check lsblk "USB device list"
check lpstat "Printers page"
check xdg-mime "Default apps page"
check xdg-open "Opening files / links"
check pavucontrol "Volume middle-click"
check loginctl "Lock session"
check curl "Weather"
check jq "Helper scripts"
check notify-send "Script notifications"
check qs "Quickshell CLI (IPC keybinds, log viewer)"
