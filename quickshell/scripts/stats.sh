#!/bin/sh
# One line: cpu_total cpu_idle mem_used_kb mem_total_kb temp_millidegrees rx_bytes tx_bytes
read -r _ u n s i w q sq st _ < /proc/stat
total=$((u + n + s + i + w + q + sq + st))
idle=$((i + w))

mem_total=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
mem_avail=$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo)

temp=0
for want in coretemp k10temp zenpower cpu_thermal acpitz; do
    for hw in /sys/class/hwmon/hwmon*; do
        [ "$(cat "$hw/name" 2>/dev/null)" = "$want" ] || continue
        t=$(cat "$hw/temp1_input" 2>/dev/null)
        [ -n "$t" ] && { temp=$t; break 2; }
    done
done
if [ "$temp" = 0 ]; then
    t=$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null)
    [ -n "$t" ] && temp=$t
fi

net=$(awk -F'[: ]+' 'NR > 2 && $2 != "lo" {rx += $3; tx += $11} END {print rx + 0, tx + 0}' /proc/net/dev)

echo "$total $idle $((mem_total - mem_avail)) $mem_total $temp $net"
