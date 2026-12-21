#!/usr/bin/env bash
# Starts the Secret Service chosen in Settings > Keyring and routes the XDG Secret portal to it.
#   secret-service.sh start     -> start the chosen provider and update the portal preference
#   secret-service.sh list      -> installed providers, one "id<TAB>label" per line
#   secret-service.sh resolve   -> id of the provider that start would use ("none" if there is none)
# Provider setting: "secrets.provider" in qs-settings.json: auto | gnome-keyring | kwallet | none.
# "auto" takes the first installed provider in the order above; "none" starts nothing.
cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
settings="$cfg/hypr/qs-settings.json"
portal_conf="$cfg/xdg-desktop-portal/hyprland-portals.conf"
portals_dir="${HALCYON_PORTALS_DIR:-/usr/share/xdg-desktop-portal/portals}"
key=org.freedesktop.impl.portal.Secret

installed() {
    case "$1" in
        gnome-keyring) command -v gnome-keyring-daemon >/dev/null 2>&1 ;;
        kwallet) command -v ksecretd >/dev/null 2>&1 || command -v kwalletd6 >/dev/null 2>&1 ;;
        *) return 1 ;;
    esac
}

label() {
    case "$1" in
        gnome-keyring) echo "GNOME Keyring" ;;
        kwallet) echo "KDE Wallet" ;;
    esac
}

wanted() {
    local v=auto
    [[ -r "$settings" ]] && command -v jq >/dev/null 2>&1 \
        && v=$(jq -r '.secrets.provider // "auto"' "$settings" 2>/dev/null)
    case "$v" in
        gnome-keyring | kwallet | none) echo "$v" ;;
        *) echo auto ;;
    esac
}

resolve() {
    local w p
    w=$(wanted)
    case "$w" in
        none) echo none; return ;;
        auto) ;;
        *) installed "$w" && { echo "$w"; return; } ;;
    esac
    for p in gnome-keyring kwallet; do
        installed "$p" && { echo "$p"; return; }
    done
    echo none
}

# Keeps the Secret line of the portal config in step with the provider so that apps using
# the portal (Brave, Flatpak apps) talk to the same store as libsecret apps.
route_portal() {
    [[ -f "$portal_conf" ]] || return 0
    local target="" tmp
    [[ "$1" != none && -f "$portals_dir/$1.portal" ]] && target="$key=$1"
    tmp=$(mktemp "$portal_conf.XXXXXX") || return 1
    awk -v key="$key" -v target="$target" '
        index($0, key "=") == 1 { next }
        { print }
        /^\[preferred\]/ && target != "" { print target }
    ' "$portal_conf" > "$tmp" && cat "$tmp" > "$portal_conf"
    rm -f "$tmp"
}

start_provider() {
    case "$1" in
        gnome-keyring) gnome-keyring-daemon --start --components=secrets >/dev/null ;;
        kwallet)
            gdbus call --session --dest org.freedesktop.DBus --object-path /org/freedesktop/DBus \
                --method org.freedesktop.DBus.StartServiceByName org.kde.secretservicecompat 0 \
                >/dev/null 2>&1 || { command -v ksecretd >/dev/null 2>&1 && ksecretd >/dev/null 2>&1 & }
            ;;
    esac
}

case "${1:-}" in
    start)
        p=$(resolve)
        route_portal "$p"
        [[ "$p" == none ]] || start_provider "$p"
        ;;
    list)
        for p in gnome-keyring kwallet; do
            installed "$p" && printf '%s\t%s\n' "$p" "$(label "$p")"
        done
        ;;
    resolve) resolve ;;
    *) echo "usage: secret-service.sh start|list|resolve" >&2; exit 2 ;;
esac
exit 0
