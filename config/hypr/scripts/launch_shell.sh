#!/usr/bin/env bash
set -euo pipefail

# Launches Quickshell default config (~/.config/quickshell/shell.qml).
# If Quickshell is missing or exits non-zero, falls through automatically to Waybar.
# Note: In Quickshell 0.3+, do NOT pass `-c "$HOME/.config/quickshell"` because
# `-c` expects a named config subdirectory rather than the default root path.
if command -v quickshell >/dev/null 2>&1; then
    pkill -x waybar 2>/dev/null || true
    quickshell && exit 0
elif command -v qs >/dev/null 2>&1; then
    pkill -x waybar 2>/dev/null || true
    qs && exit 0
fi

if command -v waybar >/dev/null 2>&1; then
    exec waybar -c "$HOME/.config/waybar/config.jsonc" -s "$HOME/.config/waybar/style.css"
fi
