#!/usr/bin/env bash
set -euo pipefail

if command -v qs >/dev/null 2>&1 && pgrep -x quickshell >/dev/null 2>&1; then
    exec qs ipc call athenian toggleDock
fi
if command -v notify-send >/dev/null 2>&1; then
    notify-send "Athenian Silicon" "Left Vertical Dock requires Quickshell (yay -S quickshell-git)."
fi
