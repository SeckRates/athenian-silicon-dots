#!/usr/bin/env bash
set -euo pipefail

# Tiles up to 7 floating Gamescope windows (Yohoho! Puzzle Pirates fleet)
# onto secondary monitor HDMI-A-1 (1920x1080 at offset x=1920, y=0).
# Layout: 4 clients across top row (480x540), 3 clients across bottom row (640x540).

command -v hyprctl >/dev/null 2>&1 && command -v jq >/dev/null 2>&1 || exit 0

BASE_X=1920
BASE_Y=0
TOP_Y=38
ROW1_H=521
ROW2_H=521
ROW2_Y=$((TOP_Y + ROW1_H))

mapfile -t ADDRS < <(hyprctl clients -j | jq -r '.[] | select(.class | test("gamescope"; "i")) | .address' | head -n 7)

COUNT="${#ADDRS[@]}"
if (( COUNT == 0 )); then
    command -v notify-send >/dev/null 2>&1 && notify-send "YPP Fleet Grid" "No Gamescope clients detected."
    exit 0
fi

for i in "${!ADDRS[@]}"; do
    addr="${ADDRS[$i]}"
    if (( i < 4 )); then
        w=480
        h="$ROW1_H"
        x=$((BASE_X + i * 480))
        y="$TOP_Y"
    else
        j=$((i - 4))
        w=640
        h="$ROW2_H"
        x=$((BASE_X + j * 640))
        y="$ROW2_Y"
    fi
    hyprctl --batch \
        "dispatch movetoworkspacesilent 8,address:${addr}; \
         dispatch setfloating address:${addr}; \
         dispatch resizewindowpixel exact ${w} ${h},address:${addr}; \
         dispatch movewindowpixel exact ${x} ${y},address:${addr}" >/dev/null
done

command -v notify-send >/dev/null 2>&1 && notify-send "YPP Fleet Grid" "Arranged ${COUNT} Gamescope client(s) on 08: FLEET."
