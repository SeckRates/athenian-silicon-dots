import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import ".."

// Athenian Silicon — Multi-Monitor Right-to-Left Dawn / Dusk Wipe Transition
// Captures a frozen GPU frame of the outgoing theme via ScreencopyView, flips
// Theme.isLight underneath, then sweeps the horizon beam from right to left.
Scope {
    id: root
    property bool active: false
    property bool revealReady: false
    property bool toLight: true
    property real progress: 1.0

    readonly property real totalMinX: {
        const mons = Hyprland.monitors ? Hyprland.monitors.values : []
        if (!mons || mons.length === 0) return 0
        let minV = Infinity
        for (let i = 0; i < mons.length; i++) {
            const m = mons[i]
            if (!m) continue
            const mx = (typeof m.x === "number") ? m.x : ((m.lastIpcObject && typeof m.lastIpcObject.x === "number") ? m.lastIpcObject.x : 0)
            if (mx < minV) minV = mx
        }
        return minV === Infinity ? 0 : minV
    }

    readonly property real totalMaxX: {
        const mons = Hyprland.monitors ? Hyprland.monitors.values : []
        if (!mons || mons.length === 0) return 1920
        let maxV = -Infinity
        for (let i = 0; i < mons.length; i++) {
            const m = mons[i]
            if (!m) continue
            const mx = (typeof m.x === "number") ? m.x : ((m.lastIpcObject && typeof m.lastIpcObject.x === "number") ? m.lastIpcObject.x : 0)
            const mw = (typeof m.width === "number") ? m.width : ((m.lastIpcObject && typeof m.lastIpcObject.width === "number") ? m.lastIpcObject.width : 1920)
            const right = mx + mw
            if (right > maxV) maxV = right
        }
        return maxV === -Infinity ? 1920 : maxV
    }

    readonly property real waveX: (root.totalMinX - 160) + root.progress * ((root.totalMaxX - root.totalMinX) + 320)

    function start(mode) {
        const wantLight = (String(mode).trim() === "light")
        if (wantLight === Theme.isLight && !root.active) return

        armTimer.stop()
        flipTimer.stop()
        wipeAnim.stop()

        root.toLight = wantLight
        root.progress = 1.0
        root.revealReady = false
        root.active = true
        armTimer.restart()
    }

    Timer {
        id: armTimer
        interval: 40
        repeat: false
        onTriggered: {
            root.revealReady = true
            flipTimer.restart()
        }
    }

    Timer {
        id: flipTimer
        interval: 16
        repeat: false
        onTriggered: {
            Theme.isLight = root.toLight
            wipeAnim.restart()
        }
    }

    NumberAnimation {
        id: wipeAnim
        target: root
        property: "progress"
        from: 1.0
        to: 0.0
        duration: 760
        easing.type: Easing.InOutCubic
        onFinished: {
            root.active = false
            root.revealReady = false
        }
    }

    Variants {
        model: Quickshell.screens

        delegate: PanelWindow {
            id: overlayWin
            required property var modelData
            screen: modelData
            visible: root.active

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            exclusionMode: ExclusionMode.Ignore
            mask: Region {}
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell-transition"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            readonly property real monX: {
                const mons = Hyprland.monitors ? Hyprland.monitors.values : []
                for (let i = 0; i < mons.length; i++) {
                    const m = mons[i]
                    if (m && m.name === overlayWin.modelData.name) {
                        if (typeof m.x === "number") return m.x
                        if (m.lastIpcObject && typeof m.lastIpcObject.x === "number") return m.lastIpcObject.x
                    }
                }
                return 0
            }

            readonly property real localWaveX: Math.max(0, Math.min(overlayWin.width, root.waveX - overlayWin.monX))

            // Frozen outgoing theme frame clipped from the left up to the sweeping horizon wave
            Item {
                x: 0
                y: 0
                width: root.revealReady ? overlayWin.localWaveX : overlayWin.width
                height: overlayWin.height
                clip: true
                opacity: root.revealReady ? 1.0 : 0.001

                ScreencopyView {
                    width: overlayWin.width
                    height: overlayWin.height
                    captureSource: root.active ? overlayWin.modelData : null
                    live: false
                    paintCursor: false
                }
            }

            // Glowing Dawn (Morning Sunrise) / Dusk (Twilight Silicon) Horizon Beam
            Item {
                visible: root.revealReady && (root.waveX > overlayWin.monX - 160) && (root.waveX < overlayWin.monX + overlayWin.width + 160)
                anchors.fill: parent

                Rectangle {
                    x: overlayWin.localWaveX - 90
                    y: 0
                    width: 180
                    height: parent.height

                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.00; color: "transparent" }
                        GradientStop {
                            position: 0.30
                            color: root.toLight ? Qt.rgba(255/255, 206/255, 115/255, 0.42) : Qt.rgba(18/255, 28/255, 42/255, 0.48)
                        }
                        GradientStop {
                            position: 0.50
                            color: root.toLight ? Qt.rgba(255/255, 244/255, 214/255, 0.72) : Qt.rgba(143/255, 240/255, 255/255, 0.62)
                        }
                        GradientStop {
                            position: 0.72
                            color: root.toLight ? Qt.rgba(243/255, 239/255, 230/255, 0.25) : Qt.rgba(13/255, 16/255, 20/255, 0.30)
                        }
                        GradientStop { position: 1.00; color: "transparent" }
                    }
                }

                // Crisp leading horizon edge hairline
                Rectangle {
                    x: overlayWin.localWaveX - 1
                    y: 0
                    width: 2
                    height: parent.height
                    color: root.toLight ? "#FFE4A0" : "#8FF0FF"
                    opacity: 0.88
                }
            }
        }
    }
}
