pragma Singleton
import QtQuick
import Quickshell

QtObject {
    // ── Live Theme Mode Toggle (dark / light) ────────────────────────────────
    property bool isLight: false

    // ── Athenian Silicon Color Tokens ────────────────────────────────────────
    readonly property color bgCanvas: isLight ? "#F3EFE6" : "#0D1014"
    readonly property color bgSurface: isLight ? "#E7E0D2" : "#151A22"
    readonly property color bgSurfaceAlpha: isLight ? Qt.rgba(243/255, 239/255, 230/255, 0.92) : Qt.rgba(21/255, 26/255, 34/255, 0.90)
    readonly property color bgSurfaceHeavy: isLight ? Qt.rgba(245/255, 241/255, 233/255, 0.96) : Qt.rgba(21/255, 26/255, 34/255, 0.95)
    readonly property color bgElevated: isLight ? "#DCD3C1" : "#1C232E"
    readonly property color borderDim: isLight ? "#C9BEA8" : "#232A36"
    readonly property color fgPrimary: isLight ? "#1B222C" : "#E8E6E1"
    readonly property color fgMuted: isLight ? "#5A6472" : "#7B8494"
    readonly property color accentCyan: isLight ? "#1B7F91" : "#4FB3C4"
    readonly property color accentCyanDim: isLight ? Qt.rgba(27/255, 127/255, 145/255, 0.32) : Qt.rgba(79/255, 179/255, 196/255, 0.35)
    readonly property color accentBrass: isLight ? "#9A7432" : "#C8A464"
    readonly property color accentBrassDim: isLight ? Qt.rgba(154/255, 116/255, 50/255, 0.48) : Qt.rgba(200/255, 164/255, 100/255, 0.45)
    readonly property color statusOk: isLight ? "#2D8653" : "#7EC699"
    readonly property color statusErr: isLight ? "#B84242" : "#D16969"

    // ── Verified System Fontconfig Families ──────────────────────────────────
    readonly property string fontMono: "JetBrainsMono Nerd Font"
    readonly property string fontMonoStrict: "JetBrainsMono Nerd Font Mono"
    readonly property string fontIcons: "JetBrainsMono Nerd Font Propo"
    readonly property string fontDisplay: "Cinzel"
    readonly property string fontMonogram: "Cinzel Decorative"
    readonly property string fontSerif: "EB Garamond"

    // ── Asset Paths (absolute file:// URL so Quickshell qs:/ root never breaks relative paths) ─
    readonly property string assetsDir: "file://" + Quickshell.env("HOME") + "/.config/athenian/assets/"
    readonly property string iconsDir: assetsDir + "icons/"
    readonly property string philosopherPng: assetsDir + "philosopher_seated.png"
    readonly property string medallionPng: assetsDir + "sr_medallion.png"
    readonly property string srLogoMedallionPng: assetsDir + (isLight ? "sr_logo_dark.png" : "sr_medallion.png")
    readonly property string nowPlayingPng: assetsDir + "now_playing_icon.png"
    readonly property string notifEmblemPng: assetsDir + (isLight ? "notif_emblem_light.png" : "notif_emblem_dark.png")
    readonly property string notifFrameSvg: svgDir + (isLight ? "notif_frame_light.svg" : "notif_frame_dark.svg")
    readonly property string socratesPng: assetsDir + (isLight ? "socrates_arch_light.png" : "socrates_arch.png")
    readonly property string marbleGrainPng: assetsDir + (isLight ? "marble_grain_light.jpg" : "marble_grain.png")
    readonly property string wallpaperPng: assetsDir + (isLight ? "colonnade_wallpaper_light.jpg" : "colonnade_wallpaper.png")
    readonly property string archLogoPng: assetsDir + "arch_silicon_logo.png"
    readonly property string templeArchPng: assetsDir + "temple_arch_frame.png"
    readonly property string pedimentFramePng: assetsDir + "pediment_modal_frame.png"

    readonly property string svgDir: assetsDir + "svg/"
    readonly property string meanderSvg: svgDir + "meander_tile.svg"
    readonly property string astrolabeSvg: svgDir + "astrolabe_watermark.svg"
    readonly property string armillarySvg: svgDir + "armillary_crest.svg"
    readonly property string archOwlSvg: svgDir + "arch_owl_crest.svg"
    readonly property string pcbTracesSvg: svgDir + "pcb_column_traces.svg"
    readonly property string cornerBracketSvg: svgDir + "pcb_corner_bracket.svg"
    readonly property string dockRingSvg: svgDir + "dock_ring.svg"
    readonly property string dockPillarSvg: svgDir + (isLight ? "dock_pillar_frame_light.svg" : "dock_pillar_frame.svg")
    readonly property string triptychSideArchSvg: svgDir + (isLight ? "triptych_side_arch_light.svg" : "triptych_side_arch.svg")
    readonly property string circuitCurrentSvg: svgDir + "circuit_current_ring.svg"

    // ── Layout Metrics ───────────────────────────────────────────────────────
    readonly property int topBarHeight: 38
    readonly property int dockWidth: 82
    readonly property int cornerRadius: 5

    // ── Pinned Workspace Metadata ────────────────────────────────────────────
    readonly property var workspaces: [
        { id: 1, label: "01: DEV", monitor: "DP-1" },
        { id: 2, label: "02: SEO", monitor: "DP-1" },
        { id: 3, label: "03: LAB", monitor: "DP-1" },
        { id: 4, label: "04: GFX", monitor: "DP-1" },
        { id: 5, label: "05: PLAY", monitor: "DP-1" },
        { id: 11, label: "06: FFA", monitor: "DP-1" },
        { id: 6, label: "06: COMM", monitor: "HDMI-A-1" },
        { id: 7, label: "07: NVR", monitor: "HDMI-A-1" },
        { id: 8, label: "08: FLEET", monitor: "HDMI-A-1" }
    ]

    function vramColor(state) {
        if (state === "crit") return statusErr
        if (state === "warn") return accentBrass
        return accentCyan
    }

    function healthColor(state) {
        if (state === "ok") return statusOk
        if (state === "warn") return accentBrass
        return statusErr
    }
}
