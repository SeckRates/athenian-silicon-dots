#!/usr/bin/env bash
set -euo pipefail

# Allow NVIDIA monitor modeset to settle before binding layer-shell surfaces
sleep 0.5

LOG_FILE="/tmp/athenian-quickshell.log"

# Launches Quickshell default config (~/.config/quickshell/shell.qml).
# If Quickshell is missing or exits non-zero, falls through automatically to Waybar.
if command -v quickshell >/dev/null 2>&1; then
    pkill -x waybar 2>/dev/null || true
    pkill -x swaync 2>/dev/null || true
    quickshell >"$LOG_FILE" 2>&1 && exit 0
elif command -v qs >/dev/null 2>&1; then
    pkill -x waybar 2>/dev/null || true
    pkill -x swaync 2>/dev/null || true
    qs >"$LOG_FILE" 2>&1 && exit 0
fi

if command -v waybar >/dev/null 2>&1; then
    exec waybar -c "$HOME/.config/waybar/config.jsonc" -s "$HOME/.config/waybar/style.css"
fi
