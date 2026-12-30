#!/usr/bin/env bash
set -euo pipefail

# Athenian Silicon — Global Cross-Workspace Alt+Tab Window Switcher
# Uses Quickshell's live-thumbnail ScreencopyView switcher when running,
# falling back cleanly to the Athenian Rofi window list otherwise.

DIR="${1:-next}"

if command -v qs >/dev/null 2>&1 && pgrep -x quickshell >/dev/null 2>&1; then
    if [[ "$DIR" == "prev" ]]; then
        exec qs ipc call athenian cycleWindowPrev
    else
        exec qs ipc call athenian cycleWindow
    fi
fi

# Rofi fallback
if pgrep -x rofi >/dev/null 2>&1; then
    pkill -x rofi 2>/dev/null || true
    exit 0
fi

command -v hyprctl >/dev/null 2>&1 && command -v jq >/dev/null 2>&1 && command -v rofi >/dev/null 2>&1 || exit 0

mapfile -t ADDRS < <(
    hyprctl clients -j | jq -r 'map(select(.mapped == true)) | sort_by(.focusHistoryID) | .[].address'
)

(( ${#ADDRS[@]} == 0 )) && exit 0

SEL_ROW=0
(( ${#ADDRS[@]} > 1 )) && SEL_ROW=1

IDX="$(
    hyprctl clients -j \
    | jq -r 'map(select(.mapped == true)) | sort_by(.focusHistoryID) | .[] | "[\(.workspace.name)]  \(.class)  —  \(.title)"' \
    | rofi -dmenu -i -format i -selected-row "$SEL_ROW" \
        -p "󰖯" \
        -theme "$HOME/.config/rofi/athenian.rasi" \
        -theme-str 'textbox-header { content: "ATHENIAN ARCH  •  ACTIVE WINDOWS"; }' \
        -theme-str 'entry { placeholder: "Switch to open program..."; }' \
        -kb-row-down "Down,Alt+Tab" \
        -kb-row-up "Up,Alt+ISO_Left_Tab" \
        2>/dev/null || true
)"

[[ -z "$IDX" || ! "$IDX" =~ ^[0-9]+$ ]] && exit 0
TARGET="${ADDRS[$IDX]:-}"
[[ -z "$TARGET" ]] && exit 0

hyprctl dispatch "hl.dsp.focus({ window = \"address:${TARGET}\" })" >/dev/null
