#!/usr/bin/env bash
set -euo pipefail

# Master Dark / Light Theme Switcher for Athenian Silicon
# Usage: toggle_theme.sh [dark|light|toggle]
ACTION="${1:-toggle}"
MODE_FILE="$HOME/.config/athenian/theme_mode"
ASSETS_DIR="$HOME/.config/athenian/assets"

CURRENT="dark"
if [[ -f "$MODE_FILE" ]]; then
    RAW="$(tr -d '[:space:]' < "$MODE_FILE")"
    [[ "$RAW" == "light" ]] && CURRENT="light"
fi

case "$ACTION" in
    dark)   TARGET="dark" ;;
    light)  TARGET="light" ;;
    toggle) TARGET="$([[ "$CURRENT" == "light" ]] && echo "dark" || echo "light")" ;;
    *)
        echo "Usage: $0 [dark|light|toggle]" >&2
        exit 1
        ;;
esac

mkdir -p "$HOME/.config/athenian"
printf '%s\n' "$TARGET" > "$MODE_FILE"

# 1. Hyprpaper wallpaper config
if [[ "$TARGET" == "light" ]]; then
    WP="$ASSETS_DIR/colonnade_wallpaper_light.jpg"
else
    WP="$ASSETS_DIR/colonnade_wallpaper.png"
fi
cat > "$HOME/.config/hypr/hyprpaper.conf" <<EOF
# Athenian Silicon ($TARGET) — Hyprpaper 0.8.5 Configuration
splash = false

wallpaper {
    monitor = DP-1
    path = $WP
    fit_mode = cover
}

wallpaper {
    monitor = HDMI-A-1
    path = $WP
    fit_mode = cover
}

wallpaper {
    monitor =
    path = $WP
    fit_mode = cover
}
EOF

# 2. Hyprlock config
if [[ -f "$HOME/.config/hypr/hyprlock-${TARGET}.conf" ]]; then
    cp -f "$HOME/.config/hypr/hyprlock-${TARGET}.conf" "$HOME/.config/hypr/hyprlock.conf"
fi

# 3. GTK4 / Nautilus theme & GNOME color-scheme preference
if [[ -f "$HOME/.config/gtk-4.0/gtk-${TARGET}-theme.css" ]]; then
    cp -f "$HOME/.config/gtk-4.0/gtk-${TARGET}-theme.css" "$HOME/.config/gtk-4.0/gtk.css"
    ln -sf "$HOME/.config/gtk-4.0/gtk.css" "$HOME/.config/gtk-4.0/gtk-dark.css"
fi
if command -v gsettings >/dev/null 2>&1; then
    if [[ "$TARGET" == "light" ]]; then
        gsettings set org.gnome.desktop.interface color-scheme 'prefer-light' 2>/dev/null || true
    else
        gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' 2>/dev/null || true
    fi
fi

# 4. Kitty terminal palette (live reload via SIGUSR1)
if [[ -f "$HOME/.config/kitty/theme-${TARGET}.conf" ]]; then
    cp -f "$HOME/.config/kitty/theme-${TARGET}.conf" "$HOME/.config/kitty/current-theme.conf"
    pkill -USR1 -x kitty 2>/dev/null || true
fi

# 5. Quickshell live IPC flip (instant, zero flicker)
if command -v quickshell >/dev/null 2>&1 && pgrep -x quickshell >/dev/null 2>&1; then
    quickshell ipc call athenian setTheme "$TARGET" >/dev/null 2>&1 || true
fi

# 6. Hyprpaper live restart (only when inside Hyprland)
if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]] && command -v hyprctl >/dev/null 2>&1; then
    if pgrep -x hyprpaper >/dev/null 2>&1; then
        pkill -x hyprpaper 2>/dev/null || true
        sleep 0.2
        hyprctl dispatch 'hl.dsp.exec_cmd("hyprpaper")' >/dev/null 2>&1 || true
    fi
fi

echo "Athenian Silicon theme set to: $TARGET"
