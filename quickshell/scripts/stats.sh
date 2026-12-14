#!/bin/sh
# One line: cpu_total cpu_idle mem_used_kb mem_total_kb temp_millidegrees rx_bytes tx_bytes
read -r _ u n s i w q sq st _ < /proc/stat
total=$((u + n + s + i + w + q + sq + st))
idle=$((i + w))

set -- $(awk '/^MemTotal:/ {total=$2} /^MemAvailable:/ {avail=$2} END {print total, avail}' /proc/meminfo)
mem_total=$1
mem_avail=$2

temp=0
for want in coretemp k10temp zenpower cpu_thermal acpitz; do
    for hw in /sys/class/hwmon/hwmon*; do
        read -r name 2>/dev/null < "$hw/name" || continue
        [ "$name" = "$want" ] || continue
        read -r t 2>/dev/null < "$hw/temp1_input" || continue
        [ -n "$t" ] && { temp=$t; break 2; }
    done
done
if [ "$temp" = 0 ]; then
    if read -r t 2>/dev/null < /sys/class/thermal/thermal_zone0/temp; then
        [ -n "$t" ] && temp=$t
    fi
fi

net=$(awk -F'[: ]+' 'NR > 2 && $2 != "lo" {rx += $3; tx += $11} END {print rx + 0, tx + 0}' /proc/net/dev)

echo "$total $idle $((mem_total - mem_avail)) $mem_total $temp $net"
