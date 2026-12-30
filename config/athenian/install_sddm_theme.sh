#!/usr/bin/env bash
set -euo pipefail

# Installs the Athenian Silicon SDDM theme package, repairs empty PAM configs,
# configures SDDM to run on Wayland (avoiding Xorg modesetting crashes on NVIDIA),
# and clears conflicting legacy drop-ins without disturbing GDM unless --switch-dm
# is explicitly passed.
if (( EUID != 0 )); then
    echo "Run with sudo: sudo $0 [--switch-dm]"
    exit 1
fi

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
THEME_SRC="$SRC_DIR/sddm-theme-athenian"
ASSET_SRC="$SRC_DIR/assets"
DEST="/usr/share/sddm/themes/athenian"

# 1. Repair empty (0-byte) SDDM PAM files from .pacnew backups if present
echo "[*] Checking /etc/pam.d/sddm* PAM configs..."
for pam_file in sddm sddm-greeter sddm-autologin; do
    target="/etc/pam.d/$pam_file"
    pacnew="${target}.pacnew"
    if [[ ! -s "$target" && -s "$pacnew" ]]; then
        echo "  [fix] Restoring empty $target from $pacnew"
        mv -f "$pacnew" "$target"
        chmod 644 "$target"
    fi
    if [[ ! -s "$target" ]]; then
        echo "[!] ERROR: $target is missing or empty (and no valid .pacnew found)." >&2
        echo "    Reinstall sddm or restore /etc/pam.d/$pam_file before enabling SDDM." >&2
        exit 1
    fi
done

# 2. Install latest theme & assets
echo "[*] Installing Athenian Silicon SDDM theme to $DEST ..."
rm -rf "$DEST"
mkdir -p "$DEST/assets/svg"
cp -r "$THEME_SRC"/* "$DEST/"
cp "$ASSET_SRC/colonnade_wallpaper.png" "$DEST/assets/"
cp "$ASSET_SRC/colonnade_wallpaper_light.jpg" "$DEST/assets/"
cp "$ASSET_SRC/sr_medallion.png" "$DEST/assets/"
cp "$ASSET_SRC/sr_medallion_light.png" "$DEST/assets/"
cp "$ASSET_SRC/sr_logo_dark.png" "$DEST/assets/"
cp "$ASSET_SRC/arch_silicon_logo.png" "$DEST/assets/"
cp "$ASSET_SRC/arch_silicon_logo_light.png" "$DEST/assets/"
cp "$ASSET_SRC/temple_arch_frame.png" "$DEST/assets/"
cp "$ASSET_SRC/svg"/*.svg "$DEST/assets/svg/"

# Sync initial Mode=dark|light from the invoking user's theme_mode file
THEME_MODE="dark"
USER_HOME="$(getent passwd "${SUDO_USER:-$USER}" | cut -d: -f6)"
if [[ -n "$USER_HOME" && -f "$USER_HOME/.config/athenian/theme_mode" ]]; then
    RAW_MODE="$(tr -d '[:space:]' < "$USER_HOME/.config/athenian/theme_mode")"
    if [[ "$RAW_MODE" == "light" ]]; then
        THEME_MODE="light"
    fi
fi
sed -i "s/^Mode=.*/Mode=$THEME_MODE/" "$DEST/theme.conf"

# 3. Clean up conflicting legacy drop-ins (e.g. theme.conf overriding Current=athenian with breeze)
mkdir -p /etc/sddm.conf.d
rm -f /etc/sddm.conf.d/athenian.conf \
      /etc/sddm.conf.d/theme.conf \
      /etc/sddm.conf.d/10-wayland.conf

# 4. Select Wayland compositor for SDDM (avoids Xorg AddScreen/ScreenInit failure on RTX 3070)
if command -v kwin_wayland >/dev/null 2>&1; then
    WAYLAND_CMD="kwin_wayland --drm --no-lockscreen --no-global-shortcuts --locale1"
elif command -v weston >/dev/null 2>&1; then
    WAYLAND_CMD="weston --shell=kiosk"
else
    echo "[!] ERROR: Neither kwin_wayland nor weston found for SDDM Wayland mode." >&2
    exit 1
fi

cat > /etc/sddm.conf.d/99-athenian.conf <<EOF
[General]
DisplayServer=wayland

[Wayland]
CompositorCommand=$WAYLAND_CMD

[Theme]
Current=athenian
CursorTheme=default
EOF

echo "[+] Wrote /etc/sddm.conf.d/99-athenian.conf (using: $WAYLAND_CMD)"

# 5. Optionally switch display manager
if [[ "${1:-}" == "--switch-dm" ]]; then
    echo "[*] Switching display-manager.service from gdm to sddm..."
    systemctl disable gdm.service
    systemctl enable sddm.service
    echo "[+] Switched to SDDM."
else
    echo "[i] Current display manager unchanged. To switch later, run:"
    echo "    sudo $0 --switch-dm"
fi

echo ""
echo "=== Pre-reboot Verification ==="
ls -l /etc/pam.d/sddm*
echo "--- /etc/sddm.conf.d/99-athenian.conf ---"
cat /etc/sddm.conf.d/99-athenian.conf
echo "-----------------------------------------"
echo "Test greeter safely first:"
echo "    sddm-greeter-qt6 --test-mode --theme $DEST"
