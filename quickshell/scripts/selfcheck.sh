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
check_any "strata $HOME/.local/bin/strata" "File manager (SUPER+N): ./install.sh --strata"
check pavucontrol "Volume middle-click"
check gdbus "Keyring page (Secret Service status)"
check seahorse "Keyring page: manage saved passwords"
check gnome-keyring-daemon "Secret Service: Wi-Fi passwords, app keyrings (any provider works)"
check nm-applet "Wi-Fi password storage / prompts (NetworkManager secret agent)"
check blueman-applet "Bluetooth pairing prompts (agent)"
polkit=missing
for a in /usr/lib/hyprpolkitagent/hyprpolkitagent /usr/libexec/hyprpolkitagent /usr/bin/lxqt-policykit-agent \
        /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1 /usr/lib/policykit-1-gnome/polkit-gnome-authentication-agent-1 \
        /usr/libexec/polkit-gnome-authentication-agent-1 /usr/lib/polkit-kde-authentication-agent-1 \
        /usr/lib64/polkit-kde-authentication-agent-1 /usr/libexec/polkit-kde-authentication-agent-1 \
        /usr/lib/*/libexec/polkit-kde-authentication-agent-1 /usr/lib/*/polkit-kde-authentication-agent-1; do
    [ -x "$a" ] && { polkit=ok; break; }
done
printf '%s\tpolkit agent\tAuthentication prompts (hyprpolkitagent, lxqt-policykit, polkit-gnome or polkit-kde)\n' "$polkit"
check loginctl "Lock session"
check curl "Weather"
check jq "Helper scripts"
check notify-send "Script notifications"
check qs "Quickshell CLI (IPC keybinds, log viewer)"
