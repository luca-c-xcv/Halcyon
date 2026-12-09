#!/usr/bin/env bash
# Generic freedesktop Secret Service helper (gnome-keyring, KWallet, KeePassXC...).
#   keyring.sh status   -> "running|stopped<TAB>locked|unlocked<TAB>item count"
#   keyring.sh list     -> one item label per line
#   keyring.sh lock | unlock
DEST=org.freedesktop.secrets
SVC=/org/freedesktop/secrets
COLL=$SVC/aliases/default

gd() { gdbus call --session --dest "$DEST" "$@" 2>/dev/null; }
prop() { gd --object-path "$1" --method org.freedesktop.DBus.Properties.Get "$2" "$3"; }

case "${1:-}" in
    status)
        if ! locked=$(prop "$COLL" org.freedesktop.Secret.Collection Locked); then
            printf 'stopped\t-\t0\n'; exit 0
        fi
        n=$(prop "$COLL" org.freedesktop.Secret.Collection Items | grep -o "'/[^']*'" | wc -l)
        [[ "$locked" == *true* ]] && l=locked || l=unlocked
        printf 'running\t%s\t%s\n' "$l" "$n"
        ;;
    list)
        items=$(prop "$COLL" org.freedesktop.Secret.Collection Items | grep -o "'/[^']*'" | tr -d "'")
        for i in $items; do
            prop "$i" org.freedesktop.Secret.Item Label | sed -E "s/^\(<'(.*)'>,\)$/\1/"
        done | sort -f
        ;;
    lock)
        gd --object-path "$SVC" --method org.freedesktop.Secret.Service.Lock "[objectpath '$COLL']" >/dev/null || exit 1
        ;;
    unlock)
        out=$(gd --object-path "$SVC" --method org.freedesktop.Secret.Service.Unlock "[objectpath '$COLL']") || exit 1
        prompt=$(printf '%s' "$out" | grep -o "'/org/freedesktop/secrets/prompt/[^']*'" | tr -d "'")
        [[ -n "$prompt" ]] && gd --object-path "$prompt" --method org.freedesktop.Secret.Prompt.Prompt "" >/dev/null
        ;;
    *) echo "usage: keyring.sh status|list|lock|unlock" >&2; exit 2 ;;
esac
