# Athenian Silicon

A classical Greco-Silicon **Arch Linux + Hyprland + Quickshell** desktop rice pairing dark basalt stone, aged brass Greek-key meanders, marble textures, and glowing cyan PCB traces.

Inspired by [Dsaquel/dots](https://github.com/Dsaquel/dots).

## Previews

### Triptych Dashboard (`Super`)
![Athenian Silicon Triptych Dashboard](previews/triptych-dashboard.png)

### Desktop Colonnade & Vitrail Frame
![Colonnade Desktop & Vitrail Frame](previews/desktop-colonnade.jpg)

### Carved Stone Pillar Dock & Custom Medallion Icons (Dark & Light)
| Pillar Dock | Dark App Icons | Light App Icons |
| :---: | :---: | :---: |
| <img src="previews/pillar-dock.png" alt="Carved Stone Pillar Dock" height="360" /> | <img src="previews/custom-icons.png" alt="13 Custom Dark Greco-Silicon Medallion Icons" height="360" /> | <img src="previews/custom-icons-light.png" alt="13 Custom Light Greco-Silicon Medallion Icons" height="360" /> |

## What's Included

| Component | Path | Description |
|---|---|---|
| **Hyprland (Lua)** | `config/hypr/hyprland.lua` | Dual-monitor (`DP-1` + `HDMI-A-1`) config with 12 paired workspaces (`01:DEV`–`06:FFA`), smart gaps, floating aged-brass borders, fullscreen blanking fixes, and helper scripts. |
| **Quickshell (`0.3.2`)** | `config/quickshell/` | Full custom Wayland shell: |
| ↳ `TopBar.qml` | | Aligned `SeckRates` badge, paired scene tabs (`[ 01: DEV ]`–`[ 06: FFA ]`), and live telemetry. |
| ↳ `Dock.qml` | | Carved dark-stone classical pillar left dock with sundial clock arch, centered cyan-ring medallions, slide-out hover animations, and `SeckRates` pedestal. |
| ↳ `VitrailFrame.qml` | | Click-through Greek-key meander border frame with PCB corner brackets hugging the pillar dock. |
| ↳ `TriptychDashboard.qml` | | Three-arch Super overlay framed cleanly inside the TopBar & Dock, with instant app search, live waveform pulse, and Colonnade backdrop on secondary monitors. |
| ↳ `Launcher.qml` | | Pediment dual-pane app launcher (`Super + D`). |
| ↳ `WindowSwitcher.qml` | | Windows-style live DMA-BUF preview `Alt + Tab` switcher. |
| ↳ `ScenePreview.qml` | | `500ms` hover `192×108` live scene thumbnail previews on TopBar tabs. |
| ↳ `ScreenshotOverlay.qml` | | Multi-monitor interactive region selector (`Super + Shift + D`) that remembers the last box, waits for `Enter`, and preserves active overlays. |
| **SDDM Theme** | `config/athenian/sddm-theme-athenian/` | Custom Qt6 greeter with built-in QWERTY On-Screen Keyboard and Hyprland session default (`install_sddm_theme.sh`). |
| **GTK4 / Nautilus** | `config/gtk-4.0/` | Dark basalt + cyan PCB CSS theme for GNOME Files (`nautilus`). |
| **YouTube Music Theme** | `config/athenian/ytmusic-theme/` | Chrome unpacked extension styling YouTube Music with PCB traces, brass meanders, and astrolabe watermarks. |
| **Terminal & CLI** | `config/kitty/`, `config/yazi/`, `config/fastfetch/`, `config/starship.toml`, `config/rofi/`, `config/waybar/` | Matching Athenian Silicon styling across terminal, file manager, prompt, and fallbacks. |
| **XDG Portals** | `config/xdg-desktop-portal/` | `hyprland-portals.conf` routing `ScreenCast`, `Screenshot`, and `GlobalShortcuts` to `xdg-desktop-portal-hyprland`. |
| **Assets & Icons** | `config/athenian/assets/` | Custom wallpaper, marble grain, classical arches, SVGs (`dock_pillar_frame.svg`, `circuit_current_ring.svg`, etc.), and 13 `256×256` RGBA app icons. |

## Keybindings

| Binding | Action |
|---|---|
| `Super` (tap) / `Super + Space` / `Ctrl + Alt + Delete` | Toggle Triptych Dashboard |
| `Super + D` / `Super + Alt + D` | Pediment Launcher / Rofi fallback |
| `Super + B` | Toggle Pillar Dock & Vitrail Frame |
| `Super + Shift + T` | Toggle Dark ↔ Light Mode live (Quickshell, wallpaper, Hyprlock, GTK4, Kitty) |
| `Super + Return` / `Super + E` | Kitty terminal / Nautilus (Files) |
| `Super + 1..6` | Switch paired scenes on both monitors |
| `Super + Shift + 1..6` | Move window to paired scene (auto-floats on `06: FFA`) |
| `Super + V` | Pop window into centered floating box with brass border |
| `Super + M` / `Super + F` | Toggle maximize / fullscreen |
| `Super` or `Alt` + Left/Right Drag | Move / resize window |
| `Alt + Tab` / `Alt + Shift + Tab` | Live preview window switcher |
| `Super + Shift + D` | Interactive region screenshot (remembers last box, `Enter` to confirm) |
| `Super + Shift + R` / `Super + Shift + S` / `Print` | Repeat last region / window / full screenshot |
| `Ctrl + Q` / `Super + Q` | Close active window |
| `Super + L` | Lock screen (`hyprlock`) |

## Dependencies

Core packages on Arch Linux:
- `hyprland` (Lua config, `0.57+`), `hyprpaper`, `hyprlock`
- `quickshell` (`0.3.2+`), `qt6-svg`, `qt6-5compat`
- `xdg-desktop-portal`, `xdg-desktop-portal-hyprland`, `xdg-desktop-portal-gtk`
- `grim`, `slurp`, `wl-clipboard`
- `kitty`, `nautilus`, `rofi`, `yazi`, `fastfetch`, `starship`
- Optional: `sddm`, `btop`, `playerctl`, `JetBrainsMono` Nerd Font

## Install

```bash
git clone https://github.com/SeckRates/athenian-silicon-dots.git
cd athenian-silicon-dots
chmod +x install.sh
./install.sh
```

Existing directories in `~/.config/` are automatically backed up to `~/.config/athenian/backups/pre-install-<timestamp>/`.

### Post-install (Optional)
- **SDDM greeter theme:** `sudo ~/.config/athenian/install_sddm_theme.sh` (add `--switch-dm` to enable SDDM).
- **YouTube Music extension:** Load `~/.config/athenian/ytmusic-theme` unpacked via `chrome://extensions` (Developer mode).
- **Monitors:** Update monitor outputs and coordinates in `~/.config/hypr/hyprland.lua` to match your setup.
