#!/usr/bin/env bash
# Default-application helper for the Settings "Default apps" page.
#   mimeapps.sh candidates <mime>          lines "<id>.desktop<TAB>Name" of apps that handle <mime>
#   mimeapps.sh query <mime>               prints the current default .desktop id
#   mimeapps.sh set <id.desktop> <mime>... make <id.desktop> the default for each mime type
#                                          (web browsers also get xdg-settings default-web-browser)
case "${1:-}" in
    candidates)
        mime="$2"
        pat="$(printf '%s' "$mime" | sed 's/[.+*?^$()[\]{}|\\]/\\&/g')"
        dirs="${XDG_DATA_HOME:-$HOME/.local/share}:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}:/var/lib/flatpak/exports/share:$HOME/.local/share/flatpak/exports/share"
        IFS=:
        for d in $dirs; do
            [ -d "$d/applications" ] || continue
            grep -rlE "^MimeType=(.*;)?$pat(;.*)?\$" "$d/applications" 2>/dev/null | while read -r f; do
                grep -qE '^(Hidden|NoDisplay)=true' "$f" && continue
                printf '%s\t%s\n' "$(basename "$f")" "$(grep -m1 '^Name=' "$f" | cut -d= -f2-)"
            done
        done | awk -F'\t' '!seen[$1]++' | sort -t"$(printf '\t')" -k2
        ;;
    query)
        xdg-mime query default "$2" 2>/dev/null
        ;;
    set)
        [ $# -ge 3 ] || { echo "usage: $0 set <id.desktop> <mime>..." >&2; exit 1; }
        app="$2"; shift 2
        for m in "$@"; do xdg-mime default "$app" "$m"; done
        case " $* " in *" x-scheme-handler/http "*) xdg-settings set default-web-browser "$app" 2>/dev/null ;; esac
        ;;
    *)
        echo "usage: $0 candidates <mime> | query <mime> | set <id.desktop> <mime>..." >&2
        exit 1
        ;;
esac
