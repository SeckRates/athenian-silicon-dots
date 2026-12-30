#!/usr/bin/env bash
set -euo pipefail

# Smart Switch to GNOME:
# If an inactive graphical GNOME session is already running on another VT,
# switch straight to it without logging out of Hyprland.
# Otherwise, exit Hyprland cleanly to SDDM so you can select GNOME there.
while read -r sid _rest; do
    [[ -z "$sid" ]] && continue
    props="$(loginctl show-session "$sid" -p Desktop -p Type -p Active -p State 2>/dev/null || true)"
    desktop="$(printf '%s\n' "$props" | sed -n 's/^Desktop=//p' | tr '[:upper:]' '[:lower:]')"
    stype="$(printf '%s\n' "$props" | sed -n 's/^Type=//p' | tr '[:upper:]' '[:lower:]')"
    active="$(printf '%s\n' "$props" | sed -n 's/^Active=//p' | tr '[:upper:]' '[:lower:]')"
    state="$(printf '%s\n' "$props" | sed -n 's/^State=//p' | tr '[:upper:]' '[:lower:]')"

    if [[ "$desktop" == *gnome* ]] && [[ "$stype" == "wayland" || "$stype" == "x11" ]] && [[ "$active" == "no" ]] && [[ "$state" != "closing" ]]; then
        loginctl activate "$sid"
        exit 0
    fi
done < <(loginctl list-sessions --no-legend 2>/dev/null || true)

# No existing GNOME session found — return cleanly to SDDM
exec hyprctl dispatch 'hl.dsp.exit()'
