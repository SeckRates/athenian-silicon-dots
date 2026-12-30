#!/usr/bin/env bash
set -euo pipefail

# Athenian Silicon — Ensure XDG Desktop Portals bind to Hyprland (not GNOME)
export XDG_CURRENT_DESKTOP=Hyprland
export XDG_SESSION_DESKTOP=Hyprland
export XDG_SESSION_TYPE=wayland

if command -v dbus-update-activation-environment >/dev/null 2>&1; then
    dbus-update-activation-environment --systemd \
        WAYLAND_DISPLAY \
        XDG_CURRENT_DESKTOP \
        XDG_SESSION_DESKTOP \
        XDG_SESSION_TYPE \
        HYPRLAND_INSTANCE_SIGNATURE || true
fi

if command -v systemctl >/dev/null 2>&1; then
    systemctl --user import-environment \
        WAYLAND_DISPLAY \
        XDG_CURRENT_DESKTOP \
        XDG_SESSION_DESKTOP \
        XDG_SESSION_TYPE \
        HYPRLAND_INSTANCE_SIGNATURE || true

    # Stop stale GNOME portal backend if inherited from GDM/previous session
    systemctl --user stop xdg-desktop-portal-gnome.service 2>/dev/null || true

    # Restart Hyprland portal backend and main portal router cleanly
    systemctl --user restart xdg-desktop-portal-hyprland.service
    systemctl --user restart xdg-desktop-portal.service
fi
