#!/usr/bin/env bash
# Screenshot wrapper for waybar:
#  - strips compositor-internal WAYLAND_SOCKET (stale fd from waybar breaks grim)
#  - --wait so the mouse button pressed on the bar icon doesn't leak into slurp
#  - flock: only one screenshot in flight, no overlapping grabs
#  - logs everything to /tmp/shot-debug.log
# Usage: shot.sh area|output|window [copy|save]

unset WAYLAND_SOCKET

mode=$1            # area | output | window
action=${2:-save}  # copy | save
dest="$HOME/Pictures"

exec 9>/tmp/shot.lock
flock -n 9 || { notify-send -a shot "Screenshot" "već traje jedna selekcija (Esc je prekida)"; exit 1; }

log() {
    printf '%s | %s | %s\n' "$(date '+%H:%M:%S')" "$action $mode" "$*" \
        >> /tmp/shot-debug.log
}

log "start; WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-MISSING} WAYLAND_SOCKET=${WAYLAND_SOCKET:-unset}"

if [ "$action" = copy ]; then
    out=$(grimshot --wait 1 --notify copy "$mode" 2>&1 9>&-)
else
    mkdir -p "$dest"
    file="$dest/screenshot-$(date +%Y-%m-%d-%H%M%S).png"
    out=$(grimshot --wait 1 --notify save "$mode" "$file" 2>&1 9>&-)
fi
rc=$?
[ -n "$out" ] && log "grimshot rc=$rc out: $out"
[ $rc -ne 0 ] && [ "$out" != "selection cancelled" ] && \
    notify-send -a shot "Screenshot failed (rc=$rc)" "$out"
exit $rc
