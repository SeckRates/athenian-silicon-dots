#!/usr/bin/env bash
set -euo pipefail

# Athenian Silicon — RTX 3070 VRAM & Thermal Guard
# Outputs JSON (default), --waybar, or --plain

MODE="${1:-json}"
WARN_MIB=6500
CRIT_MIB=7500
CRIT_TEMP=83

USED_MIB=0
TOTAL_MIB=8192
TEMP=0
UTIL=0
STATE="ok"

if command -v nvidia-smi >/dev/null 2>&1; then
    if raw="$(nvidia-smi --query-gpu=memory.used,memory.total,temperature.gpu,utilization.gpu --format=csv,noheader,nounits 2>/dev/null | head -n1)"; then
        IFS=',' read -r r_used r_total r_temp r_util <<< "$raw"
        USED_MIB="$(echo "${r_used:-0}" | tr -d '[:space:]')"
        TOTAL_MIB="$(echo "${r_total:-8192}" | tr -d '[:space:]')"
        TEMP="$(echo "${r_temp:-0}" | tr -d '[:space:]')"
        UTIL="$(echo "${r_util:-0}" | tr -d '[:space:]')"
        # Strip decimal fractions emitted by newer NVIDIA drivers (e.g. temp "43.09")
        USED_MIB="${USED_MIB%%.*}"
        TOTAL_MIB="${TOTAL_MIB%%.*}"
        TEMP="${TEMP%%.*}"
        UTIL="${UTIL%%.*}"
        [[ "$USED_MIB" =~ ^[0-9]+$ ]] || USED_MIB=0
        [[ "$TOTAL_MIB" =~ ^[0-9]+$ ]] || TOTAL_MIB=8192
        [[ "$TEMP" =~ ^[0-9]+$ ]] || TEMP=0
        [[ "$UTIL" =~ ^[0-9]+$ ]] || UTIL=0
    fi
fi

USED_GB="$(awk -v m="$USED_MIB" 'BEGIN { printf "%.1f", m / 1024 }')"
TOTAL_GB="$(awk -v m="$TOTAL_MIB" 'BEGIN { printf "%.1f", m / 1024 }')"
PCT="$(awk -v u="$USED_MIB" -v t="$TOTAL_MIB" 'BEGIN { if (t > 0) printf "%d", (u * 100) / t; else print 0 }')"

if (( USED_MIB >= CRIT_MIB || TEMP >= CRIT_TEMP )); then
    STATE="crit"
elif (( USED_MIB > WARN_MIB )); then
    STATE="warn"
else
    STATE="ok"
fi

case "$MODE" in
    --waybar)
        ICON="󰢮"
        [[ "$STATE" == "warn" ]] && ICON=""
        [[ "$STATE" == "crit" ]] && ICON="󰀦"
        printf '{"text":"%s %sG/%sG %s°C","tooltip":"NVIDIA RTX 3070\\nVRAM: %s / %s MiB (%s%%)\\nTemp: %s°C | Util: %s%%","class":"%s"}\n' \
            "$ICON" "$USED_GB" "$TOTAL_GB" "$TEMP" "$USED_MIB" "$TOTAL_MIB" "$PCT" "$TEMP" "$UTIL" "$STATE"
        ;;
    --plain)
        printf "NVIDIA RTX 3070 (%sG / %sG • %s°C)\n" "$USED_GB" "$TOTAL_GB" "$TEMP"
        ;;
    *)
        printf '{"used_mib":%d,"total_mib":%d,"used_gb":%s,"total_gb":%s,"pct":%d,"temp":%d,"util":%d,"state":"%s"}\n' \
            "$USED_MIB" "$TOTAL_MIB" "$USED_GB" "$TOTAL_GB" "$PCT" "$TEMP" "$UTIL" "$STATE"
        ;;
esac
