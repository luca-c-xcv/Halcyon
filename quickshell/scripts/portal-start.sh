#!/bin/sh
# Import this session before retrying a backend that may have failed on logout.
if ! dbus-update-activation-environment --systemd --all; then
    echo "Could not import the desktop session environment for XDG portals." >&2
    exit 1
fi

if ! command -v systemctl >/dev/null 2>&1; then
    echo "systemctl unavailable; cannot recover the Hyprland portal service." >&2
    exit 1
fi

service=xdg-desktop-portal-hyprland.service
if systemctl --user is-failed --quiet "$service"; then
    if ! systemctl --user reset-failed "$service"; then
        echo "Could not clear the failed Hyprland portal state." >&2
        exit 1
    fi
    if ! systemctl --user start --no-block "$service"; then
        echo "Could not start the Hyprland portal service." >&2
        exit 1
    fi
fi
