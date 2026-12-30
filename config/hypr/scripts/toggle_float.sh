#!/usr/bin/env bash
set -euo pipefail

# Athenian Silicon — Toggle Floating with Instant Centered Pop-Out
# When floating a tiled window, pops it out to 1360x800 centered on its monitor
# so it is immediately visibly floating and ready to drag/resize.

WIN_JSON="$(hyprctl activewindow -j 2>/dev/null || echo '{}')"
ADDR="$(printf '%s' "$WIN_JSON" | jq -r '.address // empty')"
[[ -z "$ADDR" ]] && exit 0

WAS_FLOAT="$(printf '%s' "$WIN_JSON" | jq -r '.floating // false')"
MON_ID="$(printf '%s' "$WIN_JSON" | jq -r '.monitor // empty')"

hyprctl dispatch 'hl.dsp.window.float({ action = "toggle" })' >/dev/null

if [[ "$WAS_FLOAT" == "false" ]]; then
    read -r MON_X MON_Y MON_W MON_H < <(
        hyprctl monitors -j | jq -r --argjson id "${MON_ID:-0}" '.[] | select(.id == $id) | "\(.x) \(.y) \(.width) \(.height)"' | head -n1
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

    hyprctl dispatch "hl.dsp.window.resize({ x = ${W}, y = ${H} })" >/dev/null
    hyprctl dispatch "hl.dsp.window.move({ x = ${CX}, y = ${CY} })" >/dev/null
fi
