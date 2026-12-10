#!/bin/sh
report() {
    echo "$1" >&2
    if command -v logger >/dev/null 2>&1; then
        logger -t halcyon-portal -- "$1" || echo "Could not write portal event to the journal." >&2
    fi
}

# Import this session before retrying a backend that may have failed on logout.
if ! dbus-update-activation-environment --systemd --all; then
    report "Could not import the desktop session environment for XDG portals."
    exit 1
fi

if ! command -v systemctl >/dev/null 2>&1; then
    report "systemctl unavailable; cannot recover the Hyprland portal service."
    exit 1
fi

service=xdg-desktop-portal-hyprland.service
if systemctl --user is-failed --quiet "$service"; then
    if ! systemctl --user reset-failed "$service"; then
        report "Could not clear the failed Hyprland portal state."
        exit 1
    fi
    if ! systemctl --user start --no-block "$service"; then
        report "Could not start the Hyprland portal service."
        exit 1
    fi
fi
