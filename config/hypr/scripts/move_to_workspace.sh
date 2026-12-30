#!/usr/bin/env bash
set -euo pipefail

# Athenian Silicon — Move Active Window to Paired Dual-Monitor Scene
# Usage: move_to_workspace.sh <1..6|11> [--silent]
# Keeps DP-1 windows on the primary workspace (1..5, 11) and HDMI-A-1 windows
# on the paired secondary workspace (6..10, 12).
# Automatically floats + centers windows moved into [ 06: FFA ] (11/12) and
# re-tiles windows moved back into [ 01 ]–[ 05 ] (1..10).

ID="${1:-}"
SILENT=0
if [[ "${2:-}" == "--silent" ]]; then
    SILENT=1
fi

case "$ID" in
    1) PRI=1;  SEC=6;  LABEL="01: DEV" ;;
    2) PRI=2;  SEC=7;  LABEL="02: SEO" ;;
    3) PRI=3;  SEC=8;  LABEL="03: LAB" ;;
    4) PRI=4;  SEC=9;  LABEL="04: GFX" ;;
    5) PRI=5;  SEC=10; LABEL="05: PLAY" ;;
    6|11) PRI=11; SEC=12; LABEL="06: FFA" ;;
    *)
        echo "Usage: $0 <1..6|11> [--silent]" >&2
        exit 1
        ;;
esac

WIN_JSON="$(hyprctl activewindow -j 2>/dev/null || echo '{}')"
ADDR="$(printf '%s' "$WIN_JSON" | jq -r '.address // empty')"
[[ -z "$ADDR" ]] && exit 0

CLS="$(printf '%s' "$WIN_JSON" | jq -r '.class // "window"')"
MON_ID="$(printf '%s' "$WIN_JSON" | jq -r '.monitor // empty')"
MON_NAME=""
if [[ -n "$MON_ID" ]]; then
    MON_NAME="$(hyprctl monitors -j 2>/dev/null | jq -r --argjson id "$MON_ID" '.[] | select(.id == $id) | .name' | head -n1)"
fi

if [[ "$MON_NAME" == "HDMI-A-1" ]]; then
    TARGET="$SEC"
    TARGET_MON="HDMI-A-1"
else
    TARGET="$PRI"
    TARGET_MON="DP-1"
fi

hyprctl dispatch "hl.dsp.window.move({ workspace = ${TARGET}, silent = true })" >/dev/null

if (( TARGET == 11 || TARGET == 12 )); then
    hyprctl dispatch "hl.dsp.window.float({ action = \"set\", window = \"address:${ADDR}\" })" >/dev/null
    read -r MON_X MON_Y MON_W MON_H < <(
        hyprctl monitors -j | jq -r --arg m "$TARGET_MON" '.[] | select(.name == $m) | "\(.x) \(.y) \(.width) \(.height)"' | head -n1
    )
    MON_X="${MON_X:-0}"
    MON_Y="${MON_Y:-0}"
    MON_W="${MON_W:-1920}"
    MON_H="${MON_H:-1080}"
    W=1360
    H=800
    (( W > MON_W - 80 )) && W=$((MON_W - 80))
    (( H > MON_H - 80 )) && H=$((MON_H - 80))
    CX=$((MON_X + (MON_W - W) / 2))
    CY=$((MON_Y + (MON_H - H) / 2))
    hyprctl dispatch "hl.dsp.window.resize({ x = ${W}, y = ${H}, window = \"address:${ADDR}\" })" >/dev/null
    hyprctl dispatch "hl.dsp.window.move({ x = ${CX}, y = ${CY}, window = \"address:${ADDR}\" })" >/dev/null
else
    hyprctl dispatch "hl.dsp.window.float({ action = \"unset\", window = \"address:${ADDR}\" })" >/dev/null
fi

if (( SILENT == 1 )); then
    if command -v notify-send >/dev/null 2>&1; then
        notify-send "Athenian Silicon" "Moved ${CLS} → [ ${LABEL} ]"
    fi
else
    "$HOME/.config/hypr/scripts/switch_workspace.sh" "$ID"
fi
