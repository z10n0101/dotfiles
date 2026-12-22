#!/usr/bin/env bash
# Kontrola ekstenog monitora ASUS PA278CV preko DDC/CI (ddcutil).
#   brightness = VCP 0x10, contrast = VCP 0x12
# Coristi cache fajlove da waybar ne udaraju na DDC magistralu svakog tika;
# tasteri u sway-u zovu iste komande, pa se bar i tastatura sinhronizuju.
set -u

CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/waybar-extmon"
BRIGHT="$CACHE/brightness"
CONTRAST="$CACHE/contrast"
STEP=5
mkdir -p "$CACHE"

read_vcp() { ddcutil getvcp "$1" 2>/dev/null | grep -oP 'value = \K[0-9]+'; }

sync_cache() {
    local v
    v=$(read_vcp 0x10); [ -n "$v" ] && printf '%s' "$v" > "$BRIGHT"
    v=$(read_vcp 0x12); [ -n "$v" ] && printf '%s' "$v" > "$CONTRAST"
}

cache_val() {
    local v=""
    [ -s "$1" ] && v=$(cat "$1")
    [[ "$v" =~ ^[0-9]+$ ]] || v="?"
    printf '%s' "$v"
}

num_val() { # kao cache_val, ali nedostupnu vrednost zamenjuje podrazumevanom
    local v; v=$(cache_val "$1"); [ "$v" = "?" ] && v="${2:-50}"; printf '%s' "$v"
}

clamp() { local n=$1; (( n < 0 )) && n=0; (( n > 100 )) && n=100; printf '%s' "$n"; }

set_vcp() { # <vcp-hex> <value> <cache-file>
    ddcutil setvcp "$1" "$2" 2>/dev/null && printf '%s' "$2" > "$3"
}

json() { printf '{"text":"%s","tooltip":"%s"}\n' "$1" "$2"; }

case "${1:-get}" in
    get)
        # prvi poziv (ili posle force-sync-a) cita stvarno stanje sa monitora
        if [ ! -s "$BRIGHT" ] || [ ! -s "$CONTRAST" ]; then sync_cache; fi
        ;;
    up|down)
        sign=+; [ "$1" = down ] && sign=-
        b=$(clamp $(( $(num_val "$BRIGHT" 70) $sign STEP )))
        set_vcp 0x10 "$b" "$BRIGHT"
        ;;
    cup|cdown)
        sign=+; [ "$1" = cdown ] && sign=-
        c=$(clamp $(( $(num_val "$CONTRAST" 50) $sign STEP )))
        set_vcp 0x12 "$c" "$CONTRAST"
        ;;
    setbright)
        [ -n "${2:-}" ] && set_vcp 0x10 "$(clamp "$2")" "$BRIGHT"
        ;;
    setcontrast)
        [ -n "${2:-}" ] && set_vcp 0x12 "$(clamp "$2")" "$CONTRAST"
        ;;
    sync)
        sync_cache
        ;;
    available)
        # exit 0 iff neki monitor odgovara na DDC/CI; rezultat se kešira 30 s
        # da se magistrala ne saturira dok je monitor upitan (adapter/kabl)
        STAMP="$CACHE/available"
        if [ -s "$STAMP" ]; then
            age=$(( $(date +%s) - $(stat -c %Y "$STAMP") ))
            if [ "$age" -lt 30 ]; then
                [ "$(cat "$STAMP")" = ok ] && exit 0 || exit 1
            fi
        fi
        if ddcutil getvcp 0x10 >/dev/null 2>&1; then
            echo ok > "$STAMP"; exit 0
        else
            echo bad > "$STAMP"; exit 1
        fi
        ;;
    *)
        exit 1
        ;;
esac

b=$(cache_val "$BRIGHT")
c=$(cache_val "$CONTRAST")
case "${1:-get}" in
    up|down|setbright)   json "☀ ${b}"  "PA278CV brightness: ${b}%\nTočkić ili Alt+Shift+, / ." ;;
    cup|cdown|setcontrast) json "🎨 ${c}" "PA278CV contrast: ${c}%\nTočkić ili Alt+Ctrl+, / ." ;;
    *)
        if [ "${1:-get}" = get ]; then
            json "☀ ${b}  🎨 ${c}" "ASUS PA278CV (DDC/CI)\nTočkić: brightness ±${STEP} · LMB/RMB: contrast ±${STEP} · MMB: sinhronizuj\nTasteri: Alt+Shift+,/. brightness · Alt+Ctrl+,/. contrast"
        fi
        ;;
esac
exit 0
