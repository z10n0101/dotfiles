#!/usr/bin/env bash
# Power menu for waybar (rofi-based, no wmenu dependency).

choice=$(printf '🔒 Lock\n💤 Suspend\n🔃 Reboot\n⏻ Shutdown\n💾 Hibernate\n🚪 Logout' \
    | rofi -dmenu -p "power" -mesg "What next?")

case "$choice" in
    *Lock*)    swaylock -f -c 1e1e2e ;;
    *Suspend*) systemctl suspend ;;
    *Reboot*)  systemctl reboot ;;
    *Shutdown*) systemctl poweroff ;;
    *Hibernate*) systemctl hibernate ;;
    *Logout*)  swaymsg exit ;;
esac
