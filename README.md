# Athenian Silicon

A classical Greco-Silicon **Arch Linux + Hyprland + Quickshell** desktop rice featuring live-togglable **Dark Mode** (obsidian basalt stone, aged brass Greek-key meanders, and glowing cyan PCB traces) and **Light Mode** (Parian alabaster, travertine stone, burnished bronze, and deep Aegean teal) connected by a right-to-left dawn/dusk horizon transition.

Inspired by [Dsaquel/dots](https://github.com/Dsaquel/dots).

## Previews

### Triptych Dashboard (`Super`)
![Athenian Silicon Triptych Dashboard](previews/triptych-dashboard.png)

### Triptych Dashboard — Light Mode (`Super + Shift + T`)
![Athenian Silicon Triptych Dashboard Light Mode](previews/triptych-dashboard-light.png)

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
| **Quickshell (`0.3.2`)** | `config/quickshell/` | Full custom Wayland shell supporting live Dark ↔ Light switching: |
| ↳ `TopBar.qml` | | Aligned `SeckRates` badge, paired scene tabs (`[ 01: DEV ]`–`[ 06: FFA ]`), live telemetry, and Sun/Moon mode toggle. |
| ↳ `Dock.qml` | | Carved stone classical pillar left dock with sundial clock arch, centered cyan-ring medallions, slide-out hover animations, and `SeckRates` pedestal. |
| ↳ `VitrailFrame.qml` | | Click-through Greek-key meander border frame with PCB corner brackets hugging the pillar dock. |
| ↳ `TriptychDashboard.qml` | | Three-arch Super overlay framed inside the TopBar & Dock, with instant app search, localhost services monitor, quick actions (including GNOME switch & theme toggle), and Colonnade backdrop on secondary monitors. |
| ↳ `Launcher.qml` | | Pediment dual-pane app launcher (`Super + D`). |
| ↳ `WindowSwitcher.qml` | | Windows-style live DMA-BUF preview `Alt + Tab` switcher. |
| ↳ `ScenePreview.qml` | | `500ms` hover `192×108` live scene thumbnail previews on TopBar tabs. |
| ↳ `ScreenshotOverlay.qml` | | Multi-monitor interactive region selector (`Super + Shift + D`) that remembers the last box, waits for `Enter`, and preserves active overlays. |
| ↳ `ThemeTransition.qml` | | Multi-monitor frozen-frame right-to-left morning/dusk horizon wipe triggered on Dark ↔ Light toggles. |
| ↳ `NotificationCenter.qml` | | Native Dark & Light marble notification toasts (`Quickshell.Services.Notifications`) with Greek-key meander frames, cloud+scroll emblems, and urgency accents. |
| **Athenian MPV Music** | `config/athenian/mpv-music/` | Standalone Qt6/QML (`PySide6`) player driving headless `mpv` + `yt-dlp`, with album art + ambient glow, animated visualizer, `lrclib.net` + YouTube captions time-synced scrolling lyrics, interactive "Up Next" queue, MPRIS2 D-Bus integration, and live Dark/Light theme sync. |
| **SDDM Theme** | `config/athenian/sddm-theme-athenian/` | Custom Qt6 greeter (Dark & Light) with built-in QWERTY On-Screen Keyboard and Hyprland session default (`install_sddm_theme.sh`). |
| **GTK4 / Nautilus** | `config/gtk-4.0/` | Mode-matched Dark basalt / Light alabaster PCB CSS themes for GNOME Files (`nautilus`). |
| **GNOME Shell & GTK3 Theme** | `themes/Athenian-Silicon-{Dark,Light}/`, `icons/Athenian-Silicon/`, `gnome-extensions/athenian-shell@SeckRates.local/` | Full GNOME Shell 51+ shell extension (`SECKRATES` Top Bar, `[ 01 : DEV ]`–`[ 06 : FFA ]` tabs, live telemetry, `☀ LIGHT`/`☾ DARK` toggle button, Left Carved Stone Pillar Dock, 3-Arch Triptych Dashboard), GTK3, bundled GTK4, custom `Athenian-Silicon` icon theme, matching wallpapers, and `toggle_theme.sh` sync (`Super + Shift + T` / `Super + Space`). |
| **YouTube Music Theme** | `config/athenian/ytmusic-theme/` | Optional Chrome unpacked extension (`v1.1.1`) styling `music.youtube.com` with PCB traces, brass meanders, astrolabe watermarks, and dynamic titlebar/favicon colors. |
| **Athenian Web Overrides** | `config/athenian/athenian-silicon-web/` | Optional Chrome MV3 unpacked extension (`v1.1.0`) styling YouTube, Salesforce, Google Docs, Google Sheets, Gmail, and Facebook with inline PCB circuit board traces, brass meanders, and live Dark/Light tokens. |
| **Terminal & CLI** | `config/kitty/`, `config/btop/`, `config/yazi/`, `config/fastfetch/`, `config/starship.toml`, `config/rofi/`, `config/waybar/` | Matching Athenian Silicon styling (with live `kitty/theme-{dark,light}.conf` & `btop/themes/athenian-{dark,light}.theme` reload). |
| **XDG Portals** | `config/xdg-desktop-portal/` | `hyprland-portals.conf` routing `ScreenCast`, `Screenshot`, `GlobalShortcuts`, and `Settings` portals cleanly. |
| **Assets & Icons** | `config/athenian/assets/` | Dark & Light wallpapers, marble grain, classical arches, SVGs (`dock_pillar_frame*.svg`, `triptych_side_arch*.svg`, `circuit_current_ring.svg`, etc.), and 13 `256×256` RGBA app icons per mode. |

## Keybindings

| Binding | Action |
|---|---|
| `Super` (tap) / `Super + Space` / `Ctrl + Alt + Delete` | Toggle Triptych Dashboard |
| `Super + D` / `Super + Alt + D` | Pediment Launcher / Rofi fallback |
| `Super + B` | Toggle Pillar Dock & Vitrail Frame |
| `Super + Shift + T` | Toggle Dark ↔ Light Mode live (Quickshell, wallpaper, Hyprlock, GNOME Shell, GTK3/4, Kitty, btop, MPV Music) |
| `Super + N` | Trigger 3 sample notifications (Normal message, Low info, Critical alert) |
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
- `mpv`, `yt-dlp`, `pyside6`, `python-gobject` (for the standalone Athenian MPV Music player & MPRIS2)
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
- **YouTube Music Chrome extension (optional browser styling):** Load `~/.config/athenian/ytmusic-theme` unpacked via `chrome://extensions` (Developer mode).
- **Athenian Web Overrides Chrome extension (optional 6-app styling):** Load `~/.config/athenian/athenian-silicon-web` unpacked via `chrome://extensions` (Developer mode) to theme YouTube, Salesforce, Google Docs, Google Sheets, Gmail, and Facebook live with your system color scheme.
- **Monitors:** Update monitor outputs and coordinates in `~/.config/hypr/hyprland.lua` to match your setup.

## Updating the MPV Music Player Playlist

The **Athenian Music** MPV player (`~/.local/bin/athenian-music`) ships configured with the default **Hype** playlist (`PLfUxJtuBlb0o`). You can swap it to your own YouTube / YouTube Music playlist in any of three ways:

### 1. In-App / Persistent (`state.json`)
- Open **Athenian Music** (via the **YouTube Music** Dock/Dashboard icon or `~/.local/bin/athenian-music`).
- Paste any YouTube Music or YouTube playlist URL into the top search bar (for example: `https://music.youtube.com/playlist?list=YOUR_LIST_ID`) and press `Enter`.
- You can also type plain keywords to run a live `ytsearch20:` query.
- Playlist URLs are automatically saved as `"last_playlist"` in `~/.config/athenian/mpv-music/state.json` and reloaded on future launches (you can edit that JSON file directly too).

### 2. Change the Permanent Default & `↺ HYPE` Preset Button
1. Open `~/.config/athenian/mpv-music/athenian_music.py` (or `config/athenian/mpv-music/athenian_music.py` in the repo) and replace `DEFAULT_PLAYLIST_URL`:
   ```python
   DEFAULT_PLAYLIST_URL = "https://music.youtube.com/playlist?list=YOUR_PLAYLIST_ID"
   ```
2. *(Optional)* Change the preset button label (`text: "HYPE"`) inside `~/.config/athenian/mpv-music/Main.qml`.
3. Remove `~/.config/athenian/mpv-music/state.json` (or click the preset button in the player) so the new default loads immediately.

### 3. CLI / Custom Keybind Launch
Pass any playlist URL, single video URL, or search query directly as an argument:

```bash
~/.local/bin/athenian-music "https://music.youtube.com/playlist?list=YOUR_PLAYLIST_ID"
```

If **Athenian Music** is already running, the URL is forwarded to the active window over its single-instance IPC socket instead of spawning duplicate audio.

> **Keyboard shortcuts inside Athenian Music:** `Space` play/pause · `←`/`→` seek ±5s · `N`/`P` next/prev · `↑`/`↓` volume ±5% · `M` mute · `S` shuffle · `R` repeat · `Esc` unfocus search/filter.

## Customizing Assets (Dark & Light Mode)

All desktop imagery, icons, and vector accents live inside **`~/.config/athenian/assets/`** (`config/athenian/assets/` in this repo). To personalize the rice, replace any file below using the **same filename**, matching dimensions, and format:

| Category | File(s) inside `~/.config/athenian/assets/` | Recommended Format / Size | Where Used |
|---|---|---|---|
| **Wallpapers** | `colonnade_wallpaper.png` (Dark), `colonnade_wallpaper_light.jpg` (Light) | `1920×1080`+ (`16:9`) | `hyprpaper`, `Super` backdrop on secondary monitor, `hyprlock` & SDDM background |
| **Center Portrait & Arches** | `philosopher_seated.png`, `temple_arch_frame.png`, `pediment_modal_frame.png` | Transparent RGBA PNG | Center portrait inside `Super`, center arch frame cutout, `Super + D` launcher pediment |
| **Side Arch Frames** | `svg/triptych_side_arch.svg`, `svg/triptych_side_arch_light.svg` | Vector SVG | Left & right carved arches of the `Super` Triptych Dashboard |
| **Personal Monograms & Crests** | `sr_medallion.png` (Dark), `sr_medallion_light.png` (Light), `sr_logo_dark.png` (dark crest for Light login/lock cards) | `256×256`+ transparent RGBA PNG | Dock bottom pedestal, `hyprlock`, and SDDM greeter card |
| **Arch / Top-Dock Logo** | `arch_silicon_logo.png`, `arch_silicon_logo_light.png` | `256×256`+ transparent RGBA PNG | Top Dock medallion & left `Super` arch header |
| **Marble Grain Textures** | `marble_grain.png` (Dark), `marble_grain_light.jpg` (Light) | Seamless tileable image | Subtle surface grain overlay across Quickshell & Athenian MPV Music |
| **Pillar & Accent SVGs** | `svg/dock_pillar_frame.svg`, `svg/dock_pillar_frame_light.svg`, `svg/meander_tile.svg`, `svg/pcb_column_traces.svg`, `svg/pcb_corner_bracket.svg`, `svg/astrolabe_watermark.svg` | Vector SVG | Left pillar dock, Greek-key friezes, flanking PCB traces, corner brackets, and watermarks |
| **App Medallion Icons** | `icons/<name>.png` (Dark) & `icons-light/<name>.png` (Light) | `256×256` transparent RGBA PNG | Dock, `Super` app list, `Super + D` launcher, and Athenian MPV Music icon |

### The 13 App Icon Filenames
Place matching Dark and Light `256×256` transparent PNGs in `icons/` and `icons-light/` using these filenames:

`chrome.png` · `kitty.png` · `obs.png` · `vscode.png` · `nautilus.png` · `vesktop.png` · `docker.png` · `hubstaff.png` · `slack.png` · `spotify.png` · `ytmusic.png` · `search.png` · `sundial.png`

To change pinned apps, labels, or launch commands, edit:
- `~/.config/quickshell/components/Dock.qml`
- `~/.config/quickshell/components/TriptychDashboard.qml`
- `~/.config/quickshell/components/Launcher.qml`

### Changing the Display Name / Plinth Label
If you fork this rice, replace `"SeckRates"` in these three files to put your own handle on the TopBar badge, Dock pedestal, and center arch plaque:
- `~/.config/quickshell/components/TopBar.qml`
- `~/.config/quickshell/components/Dock.qml`
- `~/.config/quickshell/components/TriptychDashboard.qml`

### Applying Asset Updates Live

```bash
# 1. Refresh wallpaper, GTK4, Kitty & active desktop icon for your current mode (dark or light)
~/.config/hypr/scripts/toggle_theme.sh dark

# 2. Restart Quickshell to reload cached QML images/SVGs
pkill -x quickshell && ~/.config/hypr/scripts/launch_shell.sh &

# 3. (Optional) Sync updated wallpapers/medallions into the SDDM login theme
sudo ~/.config/athenian/install_sddm_theme.sh
```
