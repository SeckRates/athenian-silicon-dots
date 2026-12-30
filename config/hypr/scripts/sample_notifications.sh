#!/usr/bin/env bash
set -euo pipefail

# Trigger 3 sample Athenian Silicon notifications (Normal, Low/Info, Critical/Alert)
(notify-send -u normal -a "VESKTOP" -A "reply=Reply" "NEW MESSAGE" "SeckRates: Build verified on main." >/dev/null 2>&1 &)
sleep 0.30
(notify-send -u low -a "ATHENIAN SYSTEM" -A "details=Details" "SYNC COMPLETE" "Dark & Light assets synced to origin/main." >/dev/null 2>&1 &)
sleep 0.30
(notify-send -u critical -a "VRAM GUARD" -A "inspect=Inspect" "CRITICAL ALERT" "RTX 3070 VRAM reached 7.6 / 8.0 GiB (78°C)." >/dev/null 2>&1 &)
