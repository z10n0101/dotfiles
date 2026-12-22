#!/usr/bin/env bash
# Volume up/down for waybar scroll: adjusts ALL sinks together (speakers +
# bluetooth), so the bar reading always matches whatever output is active.
# Usage: volume.sh up|down

dir=${1:-up}
step=2

case "$dir" in
    up)   sign="+" ;;
    down) sign="-" ;;
    *)    exit 1 ;;
esac

sinks=$(pactl list sinks short | awk '{print $1}')
[ -z "$sinks" ] && exit 1

for sink in $sinks; do
    pactl set-sink-volume "$sink" "${sign}${step}%"
done
