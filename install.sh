#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_SRC="${REPO_DIR}/config"
CONFIG_DST="${HOME}/.config"
BACKUP_DIR="${CONFIG_DST}/athenian/backups/pre-install-$(date +%Y%m%d-%H%M%S)"

echo "==> Installing Athenian Silicon dotfiles to ${CONFIG_DST}"

mkdir -p "${CONFIG_DST}"

# Back up any existing target entries before copying
for entry in "${CONFIG_SRC}"/*; do
    name="$(basename "${entry}")"
    target="${CONFIG_DST}/${name}"
    if [[ -e "${target}" || -L "${target}" ]]; then
        mkdir -p "${BACKUP_DIR}"
        cp -a "${target}" "${BACKUP_DIR}/${name}"
        echo "  [backup] ${target} -> ${BACKUP_DIR}/${name}"
    fi
done

# Copy config files into ~/.config/
cp -a "${CONFIG_SRC}/." "${CONFIG_DST}/"

# Ensure scripts are executable
chmod +x "${CONFIG_DST}/hypr/scripts/"*.sh 2>/dev/null || true
chmod +x "${CONFIG_DST}/athenian/install_sddm_theme.sh" 2>/dev/null || true
chmod +x "${CONFIG_DST}/scripts/telemetry/"*.sh 2>/dev/null || true

# Symlink gtk-dark.css -> gtk.css for GTK4 / Nautilus dark mode
if [[ -f "${CONFIG_DST}/gtk-4.0/gtk.css" ]]; then
    ln -sf "${CONFIG_DST}/gtk-4.0/gtk.css" "${CONFIG_DST}/gtk-4.0/gtk-dark.css"
fi

# Initialize theme mode and Kitty palette if missing
if [[ ! -f "${CONFIG_DST}/athenian/theme_mode" ]]; then
    echo "dark" > "${CONFIG_DST}/athenian/theme_mode"
fi
if [[ -f "${CONFIG_DST}/kitty/theme-dark.conf" && ! -f "${CONFIG_DST}/kitty/current-theme.conf" ]]; then
    cp -f "${CONFIG_DST}/kitty/theme-dark.conf" "${CONFIG_DST}/kitty/current-theme.conf"
fi

# Install YouTube Music desktop entry if present
if [[ -f "${CONFIG_DST}/athenian/youtube-music.desktop" ]]; then
    mkdir -p "${HOME}/.local/share/applications"
    cp -f "${CONFIG_DST}/athenian/youtube-music.desktop" "${HOME}/.local/share/applications/youtube-music.desktop"
fi

echo ""
echo "==> Done! Next steps:"
echo "  1. Reload Hyprland & Quickshell: hyprctl reload && pkill -x quickshell && ~/.config/hypr/scripts/launch_shell.sh &"
echo "  2. (Optional) Install SDDM greeter theme: sudo ~/.config/athenian/install_sddm_theme.sh"
echo "     Add --switch-dm to switch your active display manager to SDDM."
echo "  3. (Optional) Load the YouTube Music theme extension in Chrome:"
echo "     Open chrome://extensions -> Developer mode -> Load unpacked -> ~/.config/athenian/ytmusic-theme"
echo "  4. Adjust monitor names/resolutions in ~/.config/hypr/hyprland.lua if your displays differ from DP-1 / HDMI-A-1."
