-- ╔══════════════════════════════════════════════════════════════════════════╗
-- ║  Athenian Silicon — Hyprland 0.57+ Lua Configuration                     ║
-- ║  Host: SeckRates-ArchLinux (i5-13600K • RTX 3070 8GB • 32GB RAM)         ║
-- ║  Monitors: DP-1 (24" 240Hz XB253Q) + HDMI-A-1 (32" 1080p LG Right)       ║
-- ╚══════════════════════════════════════════════════════════════════════════╝

-- ── Monitors ────────────────────────────────────────────────────────────────
hl.monitor({ output = "DP-1",     mode = "1920x1080@240", position = "0x0",    scale = 1 })
hl.monitor({ output = "HDMI-A-1", mode = "1920x1080@60",  position = "1920x0", scale = 1 })
hl.monitor({ output = "",         mode = "preferred",     position = "auto",   scale = 1 })

-- ── Pinned Workspaces ───────────────────────────────────────────────────────
-- Primary (24" 240Hz Acer Predator XB253Q)
hl.workspace_rule({ workspace = "1", monitor = "DP-1", default = true, persistent = true, default_name = "01:DEV" })
hl.workspace_rule({ workspace = "2", monitor = "DP-1", persistent = true, default_name = "02:SEO" })
hl.workspace_rule({ workspace = "3", monitor = "DP-1", persistent = true, default_name = "03:LAB" })
hl.workspace_rule({ workspace = "4", monitor = "DP-1", persistent = true, default_name = "04:GFX" })
hl.workspace_rule({ workspace = "5", monitor = "DP-1", persistent = true, default_name = "05:PLAY" })
hl.workspace_rule({ workspace = "11", monitor = "DP-1", persistent = true, default_name = "06:FFA" })

-- Secondary (32" 1080p LG Monitor)
hl.workspace_rule({ workspace = "6",  monitor = "HDMI-A-1", default = true, persistent = true, default_name = "06:COMM" })
hl.workspace_rule({ workspace = "7",  monitor = "HDMI-A-1", persistent = true, default_name = "07:NVR" })
hl.workspace_rule({ workspace = "8",  monitor = "HDMI-A-1", persistent = true, default_name = "08:FLEET" })
hl.workspace_rule({ workspace = "9",  monitor = "HDMI-A-1", persistent = true, default_name = "09:GFX-2" })
hl.workspace_rule({ workspace = "10", monitor = "HDMI-A-1", persistent = true, default_name = "10:PLAY-2" })
hl.workspace_rule({ workspace = "12", monitor = "HDMI-A-1", persistent = true, default_name = "06:FFA-2" })

-- Smart full-width on both monitors when only 1 tiled/maximized window is open
hl.workspace_rule({
    workspace = "w[tv1]",
    gaps_out = 0,
    gaps_in = 0,
    no_border = true,
    no_rounding = true,
})
hl.workspace_rule({
    workspace = "f[1]",
    gaps_out = 0,
    gaps_in = 0,
    no_border = true,
    no_rounding = true,
})

-- ── NVIDIA & Wayland Environment ────────────────────────────────────────────
hl.env("LIBVA_DRIVER_NAME", "nvidia")
hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
hl.env("NVD_BACKEND", "direct")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("EDITOR", "vim")

-- ── Autostart ───────────────────────────────────────────────────────────────
hl.on("hyprland.start", function()
    hl.exec_cmd("~/.config/hypr/scripts/init_portals.sh")
    hl.exec_cmd("/usr/lib/hyprpolkitagent/hyprpolkitagent")
    hl.exec_cmd("hyprpaper")
    hl.exec_cmd("hypridle")
    hl.exec_cmd("~/.config/hypr/scripts/launch_shell.sh")
end)

-- ── Core Configuration & Aesthetics ─────────────────────────────────────────
hl.config({
    input = {
        kb_layout = "us",
        follow_mouse = 1,
        sensitivity = 0,
        accel_profile = "flat",
        touchpad = {
            natural_scroll = false,
        },
    },

    cursor = {
        no_hardware_cursors = 1,
    },

    general = {
        gaps_in = 6,
        gaps_out = { top = 26, right = 18, bottom = 18, left = 18 },
        border_size = 1,
        col = {
            active_border = "rgba(4FB3C4ff)",
            inactive_border = "rgba(232A36ff)",
        },
        layout = "dwindle",
        resize_on_border = true,
        extend_border_grab_area = 15,
        allow_tearing = false,
        snap = {
            enabled = true,
            window_gap = 10,
            monitor_gap = 10,
        },
    },

    render = {
        direct_scanout = 0,
        cm_auto_hdr = 0,
        send_content_type = false,
    },

    decoration = {
        rounding = 5,
        rounding_power = 2,
        active_opacity = 1.0,
        inactive_opacity = 0.96,

        blur = {
            enabled = true,
            size = 6,
            passes = 2,
            new_optimizations = true,
            vibrancy = 0.15,
            noise = 0.015,
        },

        shadow = {
            enabled = true,
            range = 14,
            render_power = 3,
            color = "rgba(05070999)",
        },
    },

    animations = {
        enabled = true,
    },

    dwindle = {
        preserve_split = true,
    },

    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        background_color = "rgb(0D1014)",
        vrr = 0,
        render_unfocused_fps = 60,
    },
})

-- ── Animations ──────────────────────────────────────────────────────────────
hl.curve("athenian", { type = "bezier", points = { {0.22, 1.0}, {0.36, 1.0} } })
hl.curve("crisp",    { type = "bezier", points = { {0.05, 0.9}, {0.1,  1.0} } })

hl.animation({ leaf = "global",     enabled = true, speed = 3, bezier = "athenian" })
hl.animation({ leaf = "windows",    enabled = true, speed = 3, bezier = "athenian", style = "popin 92%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2, bezier = "crisp",    style = "popin 94%" })
hl.animation({ leaf = "border",     enabled = true, speed = 4, bezier = "athenian" })
hl.animation({ leaf = "fade",       enabled = true, speed = 3, bezier = "athenian" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3, bezier = "athenian", style = "slide" })

-- ── Window Rules ────────────────────────────────────────────────────────────
hl.window_rule({
    name = "kitty-obsidian-opacity",
    match = { class = "^(kitty)$" },
    opacity = "0.92 override 0.88 override",
})

hl.window_rule({
    name = "yazi-file-viewer",
    match = { title = "^(kitty: yazi)$" },
    opacity = "0.95 override 0.92 override",
})

hl.window_rule({
    name = "ytmusic-athenian",
    match = { class = "^(youtube-music|athenian-music|chrome-music\\.youtube\\.com.*)$" },
    opacity = "0.97 override 0.94 override",
})

hl.window_rule({
    name = "nautilus-athenian",
    match = { class = "^(org\\.gnome\\.Nautilus)$" },
    opacity = "0.96 override 0.92 override",
})

-- 04: GFX (Creative Suite)
hl.window_rule({
    name = "gfx-apps",
    match = { class = "^(blender|aseprite|Aseprite|gimp.*|com\\.obsproject\\.Studio|obs)$" },
    workspace = "4",
})

-- 05: PLAY (Composited Fullscreen for Albion Online & Steam Games)
hl.window_rule({
    name = "play-albion-steam",
    match = { class = "^([Aa]lbion.*|steam_app_.*)$" },
    workspace = "5",
    fullscreen = true,
})

-- 06: COMM (Secondary 32" LG — Vesktop & mpv)
hl.window_rule({
    name = "comm-vesktop",
    match = { class = "^(vesktop|discord|Discord)$" },
    workspace = "6",
})

hl.window_rule({
    name = "comm-mpv",
    match = { class = "^(mpv)$" },
    workspace = "6",
})

-- 07: NVR (Secondary 32" LG — Frigate NVR)
hl.window_rule({
    name = "nvr-frigate",
    match = { title = "^(.*[Ff]rigate.*)$" },
    workspace = "7",
})

-- 08: FLEET (Secondary 32" LG — 7-client Gamescope Puzzle Pirates grid)
hl.window_rule({
    name = "fleet-gamescope",
    match = { class = "^(gamescope)$" },
    workspace = "8",
    float = true,
})

-- 06: FFA (Freeform floating & resizable workspace on both monitors)
hl.window_rule({
    name = "ffa-freeform-dp1",
    match = { workspace = "11" },
    float = true,
})
hl.window_rule({
    name = "ffa-freeform-hdmi",
    match = { workspace = "12" },
    float = true,
})

-- Floating windows get a distinct 2px Aged Brass border
hl.window_rule({
    name = "floating-brass-border",
    match = { float = true },
    border_size = 2,
    border_color = "rgba(C8A464ff) rgba(7B8494aa)",
})

-- Utility dialogs & calculator
hl.window_rule({
    name = "float-dialogs",
    match = { title = "^(Open File|Save File|Confirm|Volume Control|Picture-in-Picture)$" },
    float = true,
})

hl.window_rule({
    name = "float-calculator",
    match = { class = "^(org\\.gnome\\.Calculator)$" },
    float = true,
})

-- ── Layer Rules ─────────────────────────────────────────────────────────────
hl.layer_rule({
    name = "blur-rofi",
    match = { namespace = "rofi" },
    blur = true,
    ignore_alpha = 0.2,
})

hl.layer_rule({
    name = "blur-quickshell",
    match = { namespace = "quickshell" },
    blur = true,
    ignore_alpha = 0.15,
})

-- ── Keybindings ─────────────────────────────────────────────────────────────
local mainMod = "SUPER"

-- Core Athenian Silicon Chrome
hl.bind("SUPER + Super_L",         hl.dsp.exec_cmd("~/.config/hypr/scripts/toggle_dashboard.sh"), { release = true })
hl.bind(mainMod .. " + Space",     hl.dsp.exec_cmd("~/.config/hypr/scripts/toggle_dashboard.sh"))
hl.bind(mainMod .. " + D",         hl.dsp.exec_cmd("~/.config/hypr/scripts/toggle_launcher.sh"))
hl.bind(mainMod .. " + ALT + D",   hl.dsp.exec_cmd("rofi -show drun -theme ~/.config/rofi/athenian.rasi"))
hl.bind(mainMod .. " + B",         hl.dsp.exec_cmd("~/.config/hypr/scripts/toggle_dock.sh"))
hl.bind(mainMod .. " + SHIFT + T", hl.dsp.exec_cmd("~/.config/hypr/scripts/toggle_theme.sh toggle"))
hl.bind(mainMod .. " + N",         hl.dsp.exec_cmd("~/.config/hypr/scripts/sample_notifications.sh"))
hl.bind(mainMod .. " + Return",    hl.dsp.exec_cmd("kitty"))
hl.bind(mainMod .. " + E",         hl.dsp.exec_cmd("nautilus"))
hl.bind(mainMod .. " + L",         hl.dsp.exec_cmd("hyprlock"))
hl.bind(mainMod .. " + SHIFT + G", hl.dsp.exec_cmd("~/.config/hypr/scripts/ypp_grid.sh"))

-- Migrated GNOME Shortcuts
hl.bind(mainMod .. " + R",         hl.dsp.exec_cmd("/home/SeckRates/.local/bin/yt-float"))
hl.bind(mainMod .. " + C",         hl.dsp.exec_cmd("gnome-calculator"))
hl.bind("ALT + R",                 hl.dsp.exec_cmd("obs"))
hl.bind("ALT + Tab",                 hl.dsp.exec_cmd("~/.config/hypr/scripts/window_switcher.sh next"))
hl.bind("ALT + SHIFT + Tab",         hl.dsp.exec_cmd("~/.config/hypr/scripts/window_switcher.sh prev"))
hl.bind("CTRL + ALT + Delete",     hl.dsp.exec_cmd("~/.config/hypr/scripts/toggle_dashboard.sh"))

-- Window Management
hl.bind("CTRL + Q",                hl.dsp.window.close())
hl.bind(mainMod .. " + Q",         hl.dsp.window.close())
hl.bind(mainMod .. " + V",         hl.dsp.exec_cmd("~/.config/hypr/scripts/toggle_float.sh"))
hl.bind(mainMod .. " + M",         hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))
hl.bind(mainMod .. " + F",         hl.dsp.window.fullscreen())
hl.bind(mainMod .. " + P",         hl.dsp.window.pseudo())
hl.bind(mainMod .. " + J",         hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + SHIFT + M", hl.dsp.exit())

-- Screenshots (matching your GNOME shortcuts: Super+Shift+D region w/ remembered box, Super+Shift+R instant repeat, Super+Shift+S window)
hl.bind(mainMod .. " + SHIFT + D", hl.dsp.exec_cmd("~/.config/hypr/scripts/screenshot.sh region"))
hl.bind(mainMod .. " + SHIFT + R", hl.dsp.exec_cmd("~/.config/hypr/scripts/screenshot.sh last"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd("~/.config/hypr/scripts/screenshot.sh window"))
hl.bind("Print",                   hl.dsp.exec_cmd("~/.config/hypr/scripts/screenshot.sh full"))

-- Focus Movement
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }))
hl.bind(mainMod .. " + H",     hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + K",     hl.dsp.focus({ direction = "up" }))

-- Move Window Across Tiles / Monitors
hl.bind(mainMod .. " + SHIFT + left",  hl.dsp.window.move({ direction = "left" }))
hl.bind(mainMod .. " + SHIFT + right", hl.dsp.window.move({ direction = "right" }))
hl.bind(mainMod .. " + SHIFT + up",    hl.dsp.window.move({ direction = "up" }))
hl.bind(mainMod .. " + SHIFT + down",  hl.dsp.window.move({ direction = "down" }))

-- Workspaces 01–08 (01–06 switch & move across paired DP-1 / HDMI-A-1 scenes)
for i = 1, 8 do
    if i <= 6 then
        hl.bind(mainMod .. " + " .. i,         hl.dsp.exec_cmd("~/.config/hypr/scripts/switch_workspace.sh " .. i))
        hl.bind(mainMod .. " + SHIFT + " .. i, hl.dsp.exec_cmd("~/.config/hypr/scripts/move_to_workspace.sh " .. i))
    else
        hl.bind(mainMod .. " + " .. i,         hl.dsp.focus({ workspace = i }))
        hl.bind(mainMod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
    end
end

-- Mouse Bindings (Super or Alt + Drag works on both tiled & floating windows)
hl.bind(mainMod .. " + mouse:272",  hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273",  hl.dsp.window.resize(), { mouse = true })
hl.bind("ALT + mouse:272",          hl.dsp.window.drag(),   { mouse = true })
hl.bind("ALT + mouse:273",          hl.dsp.window.resize(), { mouse = true })
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Media & Audio Controls
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1.5 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),        { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),       { locked = true, repeating = true })
hl.bind("XF86AudioPlay",        hl.dsp.exec_cmd("playerctl play-pause"),                             { locked = true })
hl.bind("XF86AudioPause",       hl.dsp.exec_cmd("playerctl play-pause"),                             { locked = true })
hl.bind("XF86AudioNext",        hl.dsp.exec_cmd("playerctl next"),                                   { locked = true })
hl.bind("XF86AudioPrev",        hl.dsp.exec_cmd("playerctl previous"),                               { locked = true })
