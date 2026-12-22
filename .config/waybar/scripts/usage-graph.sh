#!/usr/bin/env bash
# Usage module for waybar (return-type: json): usage-graph.sh cpu|memory
# Shows a rolling sparkline of the last 8 samples + current percent.
# class: normal | high (>70%) | critical (>90%)

mode="${1:-cpu}"
BLOCKS=(▁ ▂ ▄ ▆ █)
HISTORY=()
SAMPLES=8

to_block() {
    local pct=$1 idx=$(( (pct + 12) / 20 ))
    (( idx >= ${#BLOCKS[@]} )) && idx=$(( ${#BLOCKS[@]} - 1 ))
    echo -n "${BLOCKS[$idx]}"
}

cpu_read() {
    # echoes "idle total" from /proc/stat aggregate line
    read -r _ u n s i io irq sirq st _ < /proc/stat
    idle=$((i + io))
    total=$((u + n + s + i + io + irq + sirq + st))
    echo "$idle $total"
}

mem_read() {
    local total avail
    total=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
    avail=$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo)
    echo $(( (total - avail) * 100 / total ))
}

emit() {
    local pct=$1 label=$2 glyph=""
    local cls="normal"
    (( pct > 70 )) && cls="high"
    (( pct > 90 )) && cls="critical"
    local line=""
    for h in "${HISTORY[@]}"; do line+=$(to_block "$h"); done
    jq -cn --arg text "$line $pct%" --arg tip "$label: $pct%" --arg cls "$cls" \
        '{"text": $text, "tooltip": $tip, "class": $cls}'
}

if [ "$mode" = "memory" ]; then
    while true; do
        pct=$(mem_read)
        HISTORY+=("$pct")
        (( ${#HISTORY[@]} > SAMPLES )) && HISTORY=("${HISTORY[@]:1}")
        emit "$pct" "RAM"
        sleep 3
    done
else
    read -r p_idle p_total < <(cpu_read)
    while true; do
        sleep 2
        read -r c_idle c_total < <(cpu_read)
        dt=$((c_total - p_total)); di=$((c_idle - p_idle))
        (( dt <= 0 )) && dt=1
        pct=$(( (100 * (dt - di)) / dt ))
        p_idle=$c_idle; p_total=$c_total
        HISTORY+=("$pct")
        (( ${#HISTORY[@]} > SAMPLES )) && HISTORY=("${HISTORY[@]:1}")
        emit "$pct" "CPU"
    done
fi
