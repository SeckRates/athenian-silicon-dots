#!/usr/bin/env bash
set -euo pipefail

# Athenian Silicon — Paired Dual-Monitor Workspace Switcher
# Switches primary DP-1 workspace (1..5, or 6/11 for 06:ENT) and paired
# secondary HDMI-A-1 workspace (6..10, or 12 for 06:ENT-2) in lockstep
# while preserving focus on the user's current monitor.

ID="${1:-}"
if [[ "$ID" =~ ^[1-5]$ ]]; then
    PRI="$ID"
    SEC=$((ID + 5))
elif [[ "$ID" == "6" || "$ID" == "11" ]]; then
    PRI=11
    SEC=12
else
    echo "Usage: $0 <1..6|11>" >&2
    exit 1
fi

FOCUSED_MON="$(hyprctl monitors -j | jq -r '.[] | select(.focused == true) | .name' | head -n1)"

if [[ "$FOCUSED_MON" == "HDMI-A-1" ]]; then
    hyprctl dispatch "hl.dsp.focus({ workspace = ${PRI} })" >/dev/null
    hyprctl dispatch "hl.dsp.focus({ workspace = ${SEC} })" >/dev/null
else
    hyprctl dispatch "hl.dsp.focus({ workspace = ${SEC} })" >/dev/null
    hyprctl dispatch "hl.dsp.focus({ workspace = ${PRI} })" >/dev/null
fi
