#!/bin/sh
# Feeds cliphist from the Wayland clipboard. $1 = text | image. Replaces a stale watcher on reload.
kind="${1:-text}"
pkill -f "wl-paste --type $kind --watch" 2>/dev/null
exec wl-paste --type "$kind" --watch cliphist store
