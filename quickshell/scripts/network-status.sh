#!/usr/bin/env bash
# Prints one line: type<TAB>device<TAB>ssid<TAB>signal<TAB>ip
# type is one of: wifi, ethernet, none
dev=$(nmcli -t -f DEVICE,TYPE,STATE device 2>/dev/null | awk -F: '$3=="connected" && ($2=="wifi"||$2=="ethernet"){print $1":"$2; exit}')
if [ -z "$dev" ]; then
    printf 'none\t\t\t\t\n'
    exit 0
fi
name=${dev%%:*}
type=${dev##*:}
ip=$(nmcli -g IP4.ADDRESS device show "$name" 2>/dev/null | head -n1 | cut -d/ -f1)
ssid=""
signal=""
if [ "$type" = "wifi" ]; then
    line=$(nmcli -t -f ACTIVE,SSID,SIGNAL device wifi list ifname "$name" --rescan no 2>/dev/null | grep '^yes:' | head -n1)
    rest=${line#yes:}
    signal=${rest##*:}
    ssid=${rest%:*}
fi
printf '%s\t%s\t%s\t%s\t%s\n' "$type" "$name" "$ssid" "$signal" "$ip"
