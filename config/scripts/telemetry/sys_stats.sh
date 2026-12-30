#!/usr/bin/env bash
set -euo pipefail

# Athenian Silicon — System Telemetry Collector (CPU, RAM, Uptime, Media, Hz)

# Fast CPU delta sample (0.12s window)
read -r _ u1 n1 s1 i1 w1 q1 sq1 _ < /proc/stat
sleep 0.12
read -r _ u2 n2 s2 i2 w2 q2 sq2 _ < /proc/stat

t1=$((u1 + n1 + s1 + i1 + w1 + q1 + sq1))
t2=$((u2 + n2 + s2 + i2 + w2 + q2 + sq2))
dt=$((t2 - t1))
di=$(((i2 + w2) - (i1 + w1)))
if (( dt > 0 )); then
    CPU_PCT=$(( (100 * (dt - di)) / dt ))
else
    CPU_PCT=0
fi

# RAM from /proc/meminfo
MEM_TOTAL_KB="$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)"
MEM_AVAIL_KB="$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo)"
MEM_USED_KB=$((MEM_TOTAL_KB - MEM_AVAIL_KB))
RAM_USED_GB="$(awk -v k="$MEM_USED_KB" 'BEGIN { printf "%.1f", k / 1048576 }')"
RAM_TOTAL_GB="$(awk -v k="$MEM_TOTAL_KB" 'BEGIN { printf "%.1f", k / 1048576 }')"
RAM_PCT=$(( (100 * MEM_USED_KB) / MEM_TOTAL_KB ))

# Compact uptime
UPTIME_STR="$(uptime -p 2>/dev/null | sed -E 's/^up //; s/ hours?/h/g; s/ minutes?/m/g; s/ days?/d/g; s/,//g' || echo "—")"

# Active media via playerctl (JSON-safe escaping)
MEDIA_TITLE="Idle"
MEDIA_STATUS="Stopped"
if command -v playerctl >/dev/null 2>&1; then
    mstat="$(playerctl status 2>/dev/null | head -n1 || true)"
    if [[ -n "$mstat" ]]; then
        MEDIA_STATUS="$mstat"
        raw_title="$(playerctl metadata --format '{{artist}} - {{title}}' 2>/dev/null | head -n1 || true)"
        [[ -z "$raw_title" || "$raw_title" == " - " ]] && raw_title="$(playerctl metadata --format '{{playerName}}' 2>/dev/null | head -n1 || echo "mpv")"
        MEDIA_TITLE="${raw_title//\\/\\\\}"
        MEDIA_TITLE="${MEDIA_TITLE//\"/\\\"}"
        MEDIA_TITLE="${MEDIA_TITLE:0:46}"
    fi
fi

HZ="240Hz"
if command -v hyprctl >/dev/null 2>&1 && command -v jq >/dev/null 2>&1; then
    detected_hz="$(hyprctl monitors -j 2>/dev/null | jq -r '.[] | select(.name=="DP-1") | (.refreshRate | round | tostring) + "Hz"' 2>/dev/null || true)"
    [[ -n "$detected_hz" && "$detected_hz" != "null" ]] && HZ="$detected_hz"
fi

# Compact CPU model name
CPU_NAME="$(awk -F: '/^model name/ {gsub(/^[ \t]+/, "", $2); gsub(/\(R\)|\(TM\)|CPU |@.*$/, "", $2); gsub(/[0-9]+th Gen /, "", $2); print $2; exit}' /proc/cpuinfo | sed 's/  */ /g; s/ $//' || echo "CPU")"
CPU_NAME="${CPU_NAME//\\/\\\\}"
CPU_NAME="${CPU_NAME//\"/\\\"}"

printf '{"cpu_pct":%d,"cpu_name":"%s","ram_used_gb":%s,"ram_total_gb":%s,"ram_pct":%d,"uptime":"%s","media":"%s","media_status":"%s","hz":"%s"}\n' \
    "$CPU_PCT" "$CPU_NAME" "$RAM_USED_GB" "$RAM_TOTAL_GB" "$RAM_PCT" "$UPTIME_STR" "$MEDIA_TITLE" "$MEDIA_STATUS" "$HZ"
