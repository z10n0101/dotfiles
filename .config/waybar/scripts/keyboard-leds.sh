#!/usr/bin/env bash
# Always-on Caps/Num/Scroll Lock indicator for waybar (return-type: json).
# Polls /sys/class/leds — works even without org.freedesktop.seat.
# Emits a waybar JSON line whenever any LED state changes.

read_max() {
    local m=0 v
    for n in "$@"; do
        [ -r "$n/brightness" ] || continue
        v=$(<"$n/brightness")
        (( v > m )) && m=$v
    done
    echo "$m"
}

lit()  { printf '<span color="%s"><b>%s</b></span>' "$2" "$1"; }
dim()  { printf '<span color="#585b70">%s</span>' "$1"; }

emit() {
    local caps=$1 num=$2
    local ct nt
    [ "$caps" = 1 ] && ct=$(lit "CAPS⇪" "#f38ba8") || ct=$(dim "caps⇪")
    [ "$num"  = 1 ] && nt=$(lit "NUM⇩"  "#a6e3a1") || nt=$(dim "num⇩")
    jq -cn \
        --arg t "$ct  $nt" \
        --arg tt "CapsLock: $([ "$caps" = 1 ] && echo ON || echo off)   NumLock: $([ "$num" = 1 ] && echo ON || echo off)" \
        '{"text": $t, "tooltip": $tt}'
}

prev=""
while true; do
    c=$(read_max /sys/class/leds/*::capslock)
    n=$(read_max /sys/class/leds/*::numlock)
    cur="$c$n"
    if [ "$cur" != "$prev" ]; then
        emit "$c" "$n"
        prev=$cur
    fi
    sleep 0.3
done
