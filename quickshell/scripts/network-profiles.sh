#!/usr/bin/env bash
set -euo pipefail

connections=$(nmcli -t -f UUID,TYPE connection show)
while IFS=: read -r uuid type; do
    [[ "$type" == *wireless* ]] || continue
    ssid=$(nmcli -g 802-11-wireless.ssid connection show uuid "$uuid") || continue
    [[ -n "$ssid" ]] && printf '%s\t%s\n' "$uuid" "$ssid"
done <<< "$connections"
