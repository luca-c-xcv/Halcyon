#!/bin/sh
printf '%s\n' 'Recent Halcyon supervisor and portal events:'
if command -v journalctl >/dev/null 2>&1; then
    if ! journalctl --user --no-pager -n 100 -t halcyon-supervisor -t halcyon-portal 2>&1; then
        echo "Could not read the user journal."
    fi
else
    echo "journalctl is unavailable."
fi

printf '\n%s\n' 'Hyprland portal service:'
if command -v systemctl >/dev/null 2>&1; then
    if ! systemctl --user --no-pager --lines=20 status xdg-desktop-portal-hyprland.service 2>&1; then
        echo "Portal service is not active or its status is unavailable."
    fi
else
    echo "systemctl is unavailable."
fi
