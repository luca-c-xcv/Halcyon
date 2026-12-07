#!/usr/bin/env bash
# Date/time helper around timedatectl.
#   datetime.sh status          -> "<timezone><TAB>yes|no (NTP)"
#   datetime.sh tz <zone>       -> set timezone (polkit prompt)
#   datetime.sh ntp yes|no      -> toggle automatic time sync (polkit prompt)
case "${1:-}" in
    status) printf '%s\t%s\n' "$(timedatectl show -p Timezone --value)" "$(timedatectl show -p NTP --value)" ;;
    tz) timedatectl list-timezones | grep -qxF -- "$2" && pkexec timedatectl set-timezone "$2" ;;
    ntp) pkexec timedatectl set-ntp "$([ "$2" = yes ] && echo true || echo false)" ;;
esac
