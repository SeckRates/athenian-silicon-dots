#!/usr/bin/env bash
set -euo pipefail

# Installs the Athenian Silicon SDDM theme package without disturbing GDM
# until you explicitly choose to switch display managers.
if (( EUID != 0 )); then
    echo "Run with sudo: sudo $0 [--switch-dm]"
    exit 1
fi

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
THEME_SRC="$SRC_DIR/sddm-theme-athenian"
ASSET_SRC="$SRC_DIR/assets"
DEST="/usr/share/sddm/themes/athenian"

echo "[*] Installing Athenian Silicon SDDM theme to $DEST ..."
rm -rf "$DEST"
mkdir -p "$DEST/assets/svg"
cp -r "$THEME_SRC"/* "$DEST/"
cp "$ASSET_SRC/colonnade_wallpaper.png" "$DEST/assets/"
cp "$ASSET_SRC/sr_medallion.png" "$DEST/assets/"
cp "$ASSET_SRC/arch_silicon_logo.png" "$DEST/assets/"
cp "$ASSET_SRC/temple_arch_frame.png" "$DEST/assets/"
cp "$ASSET_SRC/svg"/*.svg "$DEST/assets/svg/"

mkdir -p /etc/sddm.conf.d
cat > /etc/sddm.conf.d/athenian.conf <<EOF
[Theme]
Current=athenian
CursorTheme=default
EOF

echo "[+] Installed SDDM theme and set Current=athenian in /etc/sddm.conf.d/athenian.conf."
if [[ "${1:-}" == "--switch-dm" ]]; then
    echo "[*] Switching display-manager.service from gdm to sddm..."
    systemctl disable gdm.service
    systemctl enable sddm.service
    echo "[+] Switched to SDDM. Reboot to see the Temple Archway greeter."
else
    echo "[i] GDM remains active. To switch later, run:"
    echo "    sudo systemctl disable gdm && sudo systemctl enable sddm"
    echo "[i] Or test safely inside a window first:"
    echo "    sddm-greeter-qt6 --test-mode --theme $DEST"
fi
