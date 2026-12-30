#!/usr/bin/env bash
set -euo pipefail

# Athenian Silicon — Screenshot Utility (GNOME shortcut parity + remembered last region)
# Modes:
#   region  (Super+Shift+D) — interactive overlay pre-filled with last region; Enter confirms
#   capture <geom>          — save geometry, capture via grim, copy & notify (used by overlay)
#   last    (Super+Shift+R) — instant re-capture of the exact last screenshot area
#   window  (Super+Shift+S) — active window capture
#   full    (Print)         — full-screen capture

MODE="${1:-region}"
OUT_DIR="$HOME/Pictures/Screenshots"
STATE_DIR="$HOME/.cache/athenian"
LAST_FILE="$STATE_DIR/last_screenshot_region"
mkdir -p "$OUT_DIR" "$STATE_DIR"
OUT="$OUT_DIR/screenshot_$(date +%Y%m%d_%H%M%S).png"

run_slurp_region() {
    local prev=""
    if [[ -s "$LAST_FILE" ]]; then
        prev="$(<"$LAST_FILE")"
        # Feed previous region as a highlighted hint box: click inside to reuse it,
        # or drag anywhere else to pick & remember a new region.
        printf '%s\n' "$prev" | slurp -d \
            -b '#0D101488' \
            -c '#4FB3C4ff' \
            -B '#C8A46444' \
            -w 2 \
            -F 'JetBrainsMono Nerd Font' 2>/dev/null || true
    else
        slurp -d \
            -b '#0D101488' \
            -c '#4FB3C4ff' \
            -s '#4FB3C422' \
            -w 2 \
            -F 'JetBrainsMono Nerd Font' 2>/dev/null || true
    fi
}

case "$MODE" in
    region)
        if command -v qs >/dev/null 2>&1 && pgrep -x quickshell >/dev/null 2>&1; then
            PREV=""
            [[ -s "$LAST_FILE" ]] && PREV="$(<"$LAST_FILE")"
            exec qs ipc call athenian openScreenshot "$PREV"
        fi
        GEOM="$(run_slurp_region)"
        [[ -z "$GEOM" ]] && exit 0
        printf '%s\n' "$GEOM" > "$LAST_FILE"
        grim -g "$GEOM" "$OUT"
        DESC="Region screenshot"
        ;;
    capture)
        GEOM="${2:-}"
        [[ -z "$GEOM" ]] && exit 0
        printf '%s\n' "$GEOM" > "$LAST_FILE"
        grim -g "$GEOM" "$OUT"
        DESC="Region screenshot"
        ;;
    last)
        if [[ -s "$LAST_FILE" ]]; then
            GEOM="$(<"$LAST_FILE")"
            grim -g "$GEOM" "$OUT"
            DESC="Repeat region screenshot"
        else
            GEOM="$(run_slurp_region)"
            [[ -z "$GEOM" ]] && exit 0
            printf '%s\n' "$GEOM" > "$LAST_FILE"
            grim -g "$GEOM" "$OUT"
            DESC="Region screenshot"
        fi
        ;;
    window)
        GEOM=""
        if command -v hyprctl >/dev/null 2>&1 && command -v jq >/dev/null 2>&1; then
            GEOM="$(hyprctl activewindow -j 2>/dev/null | jq -r 'if .at and .size and (.size[0] > 0) and (.size[1] > 0) then "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])" else "" end' 2>/dev/null || true)"
        fi
        if [[ -z "$GEOM" ]]; then
            GEOM="$(run_slurp_region)"
            [[ -z "$GEOM" ]] && exit 0
            printf '%s\n' "$GEOM" > "$LAST_FILE"
            DESC="Region screenshot"
        else
            DESC="Active window screenshot"
        fi
        grim -g "$GEOM" "$OUT"
        ;;
    full)
        grim "$OUT"
        DESC="Full-screen screenshot"
        ;;
    *)
        echo "Usage: $0 [region|capture <geom>|last|window|full]" >&2
        exit 2
        ;;
esac

if command -v wl-copy >/dev/null 2>&1; then
    wl-copy < "$OUT"
fi

if command -v notify-send >/dev/null 2>&1; then
    notify-send "Athenian Silicon" "$DESC copied & saved to $(basename "$OUT")"
fi
