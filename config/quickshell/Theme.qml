pragma Singleton
import QtQuick
import Quickshell

QtObject {
    // ── Athenian Silicon Color Tokens ────────────────────────────────────────
    readonly property color bgCanvas: "#0D1014"
    readonly property color bgSurface: "#151A22"
    readonly property color bgSurfaceAlpha: Qt.rgba(21/255, 26/255, 34/255, 0.90)
    readonly property color bgSurfaceHeavy: Qt.rgba(21/255, 26/255, 34/255, 0.95)
    readonly property color bgElevated: "#1C232E"
    readonly property color borderDim: "#232A36"
    readonly property color fgPrimary: "#E8E6E1"
    readonly property color fgMuted: "#7B8494"
    readonly property color accentCyan: "#4FB3C4"
    readonly property color accentCyanDim: Qt.rgba(79/255, 179/255, 196/255, 0.35)
    readonly property color accentBrass: "#C8A464"
    readonly property color accentBrassDim: Qt.rgba(200/255, 164/255, 100/255, 0.45)
    readonly property color statusOk: "#7EC699"
    readonly property color statusErr: "#D16969"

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
    readonly property string socratesPng: assetsDir + "socrates_arch.png"
    readonly property string marbleGrainPng: assetsDir + "marble_grain.png"
    readonly property string wallpaperPng: assetsDir + "colonnade_wallpaper.png"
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
    readonly property string dockPillarSvg: svgDir + "dock_pillar_frame.svg"
    readonly property string triptychSideArchSvg: svgDir + "triptych_side_arch.svg"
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
