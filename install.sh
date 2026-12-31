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

# Install GNOME Shell / GTK3 / GTK4 themes into ~/.themes/
if [[ -d "${REPO_DIR}/themes" ]]; then
    mkdir -p "${HOME}/.themes"
    for theme_dir in "${REPO_DIR}/themes"/Athenian-Silicon-*; do
        [[ -d "${theme_dir}" ]] || continue
        tname="$(basename "${theme_dir}")"
        if [[ -e "${HOME}/.themes/${tname}" ]]; then
            mkdir -p "${BACKUP_DIR}/themes"
            cp -a "${HOME}/.themes/${tname}" "${BACKUP_DIR}/themes/${tname}"
            echo "  [backup] ${HOME}/.themes/${tname} -> ${BACKUP_DIR}/themes/${tname}"
            rm -rf "${HOME}/.themes/${tname}"
        fi
        cp -a "${theme_dir}" "${HOME}/.themes/${tname}"
        echo "  [theme] Installed ${tname} -> ${HOME}/.themes/${tname}"
    done
fi

# Install Athenian-Silicon custom icon theme into ~/.local/share/icons/
if [[ -d "${REPO_DIR}/icons/Athenian-Silicon" ]]; then
    mkdir -p "${HOME}/.local/share/icons"
    rm -rf "${HOME}/.local/share/icons/Athenian-Silicon"
    cp -a "${REPO_DIR}/icons/Athenian-Silicon" "${HOME}/.local/share/icons/Athenian-Silicon"
    if command -v gtk-update-icon-cache >/dev/null 2>&1; then
        gtk-update-icon-cache -f -t "${HOME}/.local/share/icons/Athenian-Silicon" 2>/dev/null || true
    fi
    echo "  [icons] Installed Athenian-Silicon -> ${HOME}/.local/share/icons/Athenian-Silicon"
fi

# Install GNOME Shell extensions into ~/.local/share/gnome-shell/extensions/
if [[ -d "${REPO_DIR}/gnome-extensions" ]]; then
    mkdir -p "${HOME}/.local/share/gnome-shell/extensions"
    for ext_dir in "${REPO_DIR}/gnome-extensions"/*; do
        [[ -d "${ext_dir}" ]] || continue
        ename="$(basename "${ext_dir}")"
        rm -rf "${HOME}/.local/share/gnome-shell/extensions/${ename}"
        cp -a "${ext_dir}" "${HOME}/.local/share/gnome-shell/extensions/${ename}"
        echo "  [ext] Installed ${ename} -> ${HOME}/.local/share/gnome-shell/extensions/${ename}"
    done
fi

# Ensure scripts are executable
chmod +x "${CONFIG_DST}/hypr/scripts/"*.sh 2>/dev/null || true
chmod +x "${CONFIG_DST}/athenian/install_sddm_theme.sh" 2>/dev/null || true
chmod +x "${CONFIG_DST}/scripts/telemetry/"*.sh 2>/dev/null || true
chmod +x "${CONFIG_DST}/athenian/mpv-music/athenian_music.py" "${CONFIG_DST}/athenian/mpv-music/athenian-music" 2>/dev/null || true

# Install Athenian MPV Music launcher wrapper into ~/.local/bin
if [[ -f "${CONFIG_DST}/athenian/mpv-music/athenian-music" ]]; then
    mkdir -p "${HOME}/.local/bin"
    cp -f "${CONFIG_DST}/athenian/mpv-music/athenian-music" "${HOME}/.local/bin/athenian-music"
    chmod +x "${HOME}/.local/bin/athenian-music"
fi

# Symlink gtk-dark.css -> gtk.css for GTK4 / Nautilus dark mode
if [[ -f "${CONFIG_DST}/gtk-4.0/gtk.css" ]]; then
    ln -sf "${CONFIG_DST}/gtk-4.0/gtk.css" "${CONFIG_DST}/gtk-4.0/gtk-dark.css"
fi

# Initialize theme mode, Kitty palette, and active YouTube Music icon if missing
if [[ ! -f "${CONFIG_DST}/athenian/theme_mode" ]]; then
    echo "dark" > "${CONFIG_DST}/athenian/theme_mode"
fi
if [[ -f "${CONFIG_DST}/kitty/theme-dark.conf" && ! -f "${CONFIG_DST}/kitty/current-theme.conf" ]]; then
    cp -f "${CONFIG_DST}/kitty/theme-dark.conf" "${CONFIG_DST}/kitty/current-theme.conf"
fi
if [[ -f "${CONFIG_DST}/btop/themes/athenian-dark.theme" && ! -f "${CONFIG_DST}/btop/themes/athenian.theme" ]]; then
    cp -f "${CONFIG_DST}/btop/themes/athenian-dark.theme" "${CONFIG_DST}/btop/themes/athenian.theme"
fi
if [[ -f "${CONFIG_DST}/athenian/assets/icons/ytmusic.png" && ! -f "${CONFIG_DST}/athenian/assets/ytmusic_active.png" ]]; then
    cp -f "${CONFIG_DST}/athenian/assets/icons/ytmusic.png" "${CONFIG_DST}/athenian/assets/ytmusic_active.png"
fi

# Install YouTube Music desktop entry if present
if [[ -f "${CONFIG_DST}/athenian/youtube-music.desktop" ]]; then
    mkdir -p "${HOME}/.local/share/applications"
    cp -f "${CONFIG_DST}/athenian/youtube-music.desktop" "${HOME}/.local/share/applications/youtube-music.desktop"
    if command -v update-desktop-database >/dev/null 2>&1; then
        update-desktop-database "${HOME}/.local/share/applications" 2>/dev/null || true
    fi
fi

echo ""
echo "==> Done! Next steps:"
echo "  1. Reload Hyprland & Quickshell: hyprctl reload && pkill -x quickshell && ~/.config/hypr/scripts/launch_shell.sh &"
echo "  2. Launch Athenian MPV Music: ~/.local/bin/athenian-music (or click YouTube Music in your Dock / app menu)."
echo "  3. (Optional) Install SDDM greeter theme: sudo ~/.config/athenian/install_sddm_theme.sh"
echo "     Add --switch-dm to switch your active display manager to SDDM."
echo "  4. (Optional) Load the YouTube Music Chrome extension:"
echo "     Open chrome://extensions -> Developer mode -> Load unpacked -> ~/.config/athenian/ytmusic-theme"
echo "  5. (Optional) Load the Athenian Web Overrides Chrome extension (YouTube, Salesforce, Docs, Sheets, Gmail, Facebook):"
echo "     Open chrome://extensions -> Developer mode -> Load unpacked -> ~/.config/athenian/athenian-silicon-web"
echo "  6. (Optional) GNOME Shell & GTK3/4 themes installed in ~/.themes/ (Athenian-Silicon-Dark & Athenian-Silicon-Light)."
echo "     Enable User Themes + athenian-shell@SeckRates.local (Top Bar, Light/Dark button, Pillar Dock, 3-Arch Triptych)."
echo "     Shortcuts: Super+Shift+T toggles Dark/Light, Super+Space toggles the Triptych Dashboard."
echo "  7. Adjust monitor names/resolutions in ~/.config/hypr/hyprland.lua if your displays differ from DP-1 / HDMI-A-1."
