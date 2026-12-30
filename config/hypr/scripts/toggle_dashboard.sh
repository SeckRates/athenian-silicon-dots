#!/usr/bin/env bash
set -euo pipefail

if command -v qs >/dev/null 2>&1 && pgrep -x quickshell >/dev/null 2>&1; then
    exec qs ipc call athenian toggleDashboard
fi
exec rofi -show drun -theme "$HOME/.config/rofi/athenian.rasi"
