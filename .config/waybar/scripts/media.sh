#!/usr/bin/env bash
# Media module for waybar (return-type: json).
# Streams playerctl events; prints one waybar JSON object per change.
# Left-click play/pause, next/prev via scroll (configured in config.jsonc).

empty='{"text":"","class":"stopped","alt":""}'
echo "$empty"

playerctl -f metadata --format '{{status}}
{{playerName}}
{{title}} - {{artist}}' 2>/dev/null |
while IFS= read -r status; do
    IFS= read -r player
    IFS= read -r text
    if [ -z "$text" ] || [ "$text" = " - " ]; then
        echo "$empty"
        continue
    fi
    jq -cn --arg text "$text" --arg cls "$player" --arg alt "$status" \
        '{"text": $text, "class": $cls, "alt": $alt}'
done
