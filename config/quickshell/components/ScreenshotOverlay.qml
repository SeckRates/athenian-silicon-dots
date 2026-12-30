import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import ".."

// Athenian Silicon — Interactive Region Screenshot Overlay (Super + Shift + D)
// Pre-selects the remembered region, supports draw / move / corner-resize / arrow-nudge,
// and waits for Enter (or clicking "Capture ↵") before hiding and capturing via grim.
Scope {
    id: root
    property bool shown: false
    property bool hasSelection: false
    property real selX: 0
    property real selY: 0
    property real selW: 0
    property real selH: 0
    property string pendingGeom: ""

    function parseGeom(g) {
        if (!g) return false
        const m = String(g).trim().match(/^(-?\d+),(-?\d+)\s+(\d+)x(\d+)$/)
        if (!m) return false
        const x = parseInt(m[1], 10)
        const y = parseInt(m[2], 10)
        const w = parseInt(m[3], 10)
        const h = parseInt(m[4], 10)
        if (w < 4 || h < 4) return false
        root.selX = x
        root.selY = y
        root.selW = w
        root.selH = h
        root.hasSelection = true
        return true
    }

    function open(prevGeom) {
        root.pendingGeom = ""
        if (!parseGeom(prevGeom)) {
            root.hasSelection = false
            root.selX = 0
            root.selY = 0
            root.selW = 0
            root.selH = 0
        }
        root.shown = true
    }

    function confirm() {
        if (!root.hasSelection || root.selW < 4 || root.selH < 4) return
        const x = Math.round(root.selX)
        const y = Math.round(root.selY)
        const w = Math.round(root.selW)
        const h = Math.round(root.selH)
        root.pendingGeom = x + "," + y + " " + w + "x" + h
        root.shown = false
        captureTimer.restart()
    }

    function cancel() {
        root.pendingGeom = ""
        root.shown = false
    }

    Timer {
        id: captureTimer
        interval: 90
        repeat: false
        onTriggered: {
            if (root.pendingGeom !== "") {
                Quickshell.execDetached([
                    Quickshell.env("HOME") + "/.config/hypr/scripts/screenshot.sh",
                    "capture",
                    root.pendingGeom
                ])
                root.pendingGeom = ""
            }
        }
    }

    Variants {
        model: Quickshell.screens

        delegate: PanelWindow {
            id: overlayWin
            required property var modelData
            screen: modelData
            visible: root.shown

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell-screenshot"
            WlrLayershell.keyboardFocus: root.shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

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

            readonly property real monY: {
                const mons = Hyprland.monitors ? Hyprland.monitors.values : []
                for (let i = 0; i < mons.length; i++) {
                    const m = mons[i]
                    if (m && m.name === overlayWin.modelData.name) {
                        if (typeof m.y === "number") return m.y
                        if (m.lastIpcObject && typeof m.lastIpcObject.y === "number") return m.lastIpcObject.y
                    }
                }
                return 0
            }

            // Local selection box clipped to this monitor
            readonly property real localX: root.selX - monX
            readonly property real localY: root.selY - monY
            readonly property real localR: localX + root.selW
            readonly property real localB: localY + root.selH
            readonly property bool intersects: root.hasSelection &&
                localR > 0 && localB > 0 && localX < width && localY < height

            readonly property real clipL: Math.max(0, Math.min(width, localX))
            readonly property real clipT: Math.max(0, Math.min(height, localY))
            readonly property real clipR: Math.max(0, Math.min(width, localR))
            readonly property real clipB: Math.max(0, Math.min(height, localB))

            Item {
                id: canvas
                anchors.fill: parent
                focus: root.shown

                Keys.onPressed: function(event) {
                    const step = (event.modifiers & Qt.ShiftModifier) ? 10 : 1
                    if (event.key === Qt.Key_Escape) {
                        root.cancel()
                        event.accepted = true
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                        root.confirm()
                        event.accepted = true
                    } else if (root.hasSelection && event.key === Qt.Key_Left) {
                        root.selX -= step
                        event.accepted = true
                    } else if (root.hasSelection && event.key === Qt.Key_Right) {
                        root.selX += step
                        event.accepted = true
                    } else if (root.hasSelection && event.key === Qt.Key_Up) {
                        root.selY -= step
                        event.accepted = true
                    } else if (root.hasSelection && event.key === Qt.Key_Down) {
                        root.selY += step
                        event.accepted = true
                    }
                }

                // ── Scrim Cutout (keeps selected region bright) ─────────────
                Rectangle {
                    visible: !overlayWin.intersects
                    anchors.fill: parent
                    color: Qt.rgba(13/255, 16/255, 20/255, 0.56)
                }

                // Top scrim
                Rectangle {
                    visible: overlayWin.intersects && overlayWin.clipT > 0
                    x: 0; y: 0
                    width: parent.width
                    height: overlayWin.clipT
                    color: Qt.rgba(13/255, 16/255, 20/255, 0.56)
                }
                // Bottom scrim
                Rectangle {
                    visible: overlayWin.intersects && overlayWin.clipB < parent.height
                    x: 0; y: overlayWin.clipB
                    width: parent.width
                    height: parent.height - overlayWin.clipB
                    color: Qt.rgba(13/255, 16/255, 20/255, 0.56)
                }
                // Left scrim
                Rectangle {
                    visible: overlayWin.intersects && overlayWin.clipL > 0
                    x: 0; y: overlayWin.clipT
                    width: overlayWin.clipL
                    height: overlayWin.clipB - overlayWin.clipT
                    color: Qt.rgba(13/255, 16/255, 20/255, 0.56)
                }
                // Right scrim
                Rectangle {
                    visible: overlayWin.intersects && overlayWin.clipR < parent.width
                    x: overlayWin.clipR; y: overlayWin.clipT
                    width: parent.width - overlayWin.clipR
                    height: overlayWin.clipB - overlayWin.clipT
                    color: Qt.rgba(13/255, 16/255, 20/255, 0.56)
                }

                // ── Top-Center Instruction Pill ─────────────────────────────
                Rectangle {
                    anchors.top: parent.top
                    anchors.topMargin: 18
                    anchors.horizontalCenter: parent.horizontalCenter
                    height: 30
                    width: hintTxt.implicitWidth + 28
                    radius: 6
                    color: Theme.bgSurfaceHeavy
                    border.color: Theme.accentBrassDim
                    border.width: 1
                    z: 4

                    Text {
                        id: hintTxt
                        anchors.centerIn: parent
                        text: root.hasSelection
                              ? "Drag to redraw  •  Move/Resize box  •  Enter to capture  •  Esc to cancel"
                              : "Drag to select region  •  Enter to capture  •  Esc to cancel"
                        color: Theme.fgPrimary
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                    }
                }

                // ── Cyan Selection Frame + Aged Brass Corner Handles ────────
                Rectangle {
                    visible: overlayWin.intersects
                    x: overlayWin.localX
                    y: overlayWin.localY
                    width: root.selW
                    height: root.selH
                    color: "transparent"
                    border.color: Theme.accentCyan
                    border.width: 2
                    z: 2

                    Rectangle { width: 10; height: 10; radius: 2; color: Theme.accentBrass; border.color: Theme.bgCanvas; border.width: 1; x: -5; y: -5 }
                    Rectangle { width: 10; height: 10; radius: 2; color: Theme.accentBrass; border.color: Theme.bgCanvas; border.width: 1; x: parent.width - 5; y: -5 }
                    Rectangle { width: 10; height: 10; radius: 2; color: Theme.accentBrass; border.color: Theme.bgCanvas; border.width: 1; x: -5; y: parent.height - 5 }
                    Rectangle { width: 10; height: 10; radius: 2; color: Theme.accentBrass; border.color: Theme.bgCanvas; border.width: 1; x: parent.width - 5; y: parent.height - 5 }
                }

                // ── Mouse Interaction Layer (Draw / Move / Resize) ──────────
                MouseArea {
                    id: dragArea
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    z: 3

                    property string mode: ""
                    property real startGX: 0
                    property real startGY: 0
                    property real origX: 0
                    property real origY: 0
                    property real origW: 0
                    property real origH: 0

                    function hitMode(lx, ly) {
                        if (!root.hasSelection) return "new"
                        const r = overlayWin.localR
                        const b = overlayWin.localB
                        const l = overlayWin.localX
                        const t = overlayWin.localY
                        const pad = 14
                        if (Math.abs(lx - l) <= pad && Math.abs(ly - t) <= pad) return "tl"
                        if (Math.abs(lx - r) <= pad && Math.abs(ly - t) <= pad) return "tr"
                        if (Math.abs(lx - l) <= pad && Math.abs(ly - b) <= pad) return "bl"
                        if (Math.abs(lx - r) <= pad && Math.abs(ly - b) <= pad) return "br"
                        if (lx >= l && lx <= r && ly >= t && ly <= b) return "move"
                        return "new"
                    }

                    cursorShape: {
                        const m = mode !== "" ? mode : hitMode(mouseX, mouseY)
                        if (m === "tl" || m === "br") return Qt.SizeFDiagCursor
                        if (m === "tr" || m === "bl") return Qt.SizeBDiagCursor
                        if (m === "move") return Qt.SizeAllCursor
                        return Qt.CrossCursor
                    }

                    onPressed: function(mouse) {
                        canvas.forceActiveFocus()
                        if (mouse.button === Qt.RightButton) {
                            root.cancel()
                            return
                        }
                        const gx = overlayWin.monX + mouse.x
                        const gy = overlayWin.monY + mouse.y
                        mode = hitMode(mouse.x, mouse.y)
                        startGX = gx
                        startGY = gy
                        origX = root.selX
                        origY = root.selY
                        origW = root.selW
                        origH = root.selH
                        if (mode === "new") {
                            root.selX = gx
                            root.selY = gy
                            root.selW = 0
                            root.selH = 0
                            root.hasSelection = true
                        }
                    }

                    onPositionChanged: function(mouse) {
                        if (mode === "") return
                        const gx = overlayWin.monX + mouse.x
                        const gy = overlayWin.monY + mouse.y
                        const dx = gx - startGX
                        const dy = gy - startGY

                        if (mode === "move") {
                            root.selX = origX + dx
                            root.selY = origY + dy
                        } else if (mode === "new") {
                            root.selX = Math.min(startGX, gx)
                            root.selY = Math.min(startGY, gy)
                            root.selW = Math.abs(dx)
                            root.selH = Math.abs(dy)
                        } else if (mode === "tl") {
                            const nx = Math.min(origX + origW - 4, origX + dx)
                            const ny = Math.min(origY + origH - 4, origY + dy)
                            root.selW = (origX + origW) - nx
                            root.selH = (origY + origH) - ny
                            root.selX = nx
                            root.selY = ny
                        } else if (mode === "tr") {
                            const ny = Math.min(origY + origH - 4, origY + dy)
                            root.selW = Math.max(4, origW + dx)
                            root.selH = (origY + origH) - ny
                            root.selY = ny
                        } else if (mode === "bl") {
                            const nx = Math.min(origX + origW - 4, origX + dx)
                            root.selW = (origX + origW) - nx
                            root.selH = Math.max(4, origH + dy)
                            root.selX = nx
                        } else if (mode === "br") {
                            root.selW = Math.max(4, origW + dx)
                            root.selH = Math.max(4, origH + dy)
                        }
                    }

                    onReleased: function() {
                        if (mode === "new" && (root.selW < 4 || root.selH < 4)) {
                            root.hasSelection = false
                            root.selW = 0
                            root.selH = 0
                        }
                        mode = ""
                    }
                }

                // ── Selection HUD Pill (Dimensions + Capture ↵ + Esc) ───────
                Rectangle {
                    visible: overlayWin.intersects && root.selW >= 4 && root.selH >= 4
                    readonly property real desiredX: overlayWin.clipL
                    readonly property real desiredY: (overlayWin.localB + 42 <= parent.height) ? (overlayWin.localB + 8) : Math.max(54, overlayWin.localY - 40)
                    x: Math.max(8, Math.min(parent.width - width - 8, desiredX))
                    y: Math.max(8, Math.min(parent.height - height - 8, desiredY))
                    height: 32
                    width: hudRow.implicitWidth + 16
                    radius: 6
                    color: Theme.bgSurfaceHeavy
                    border.color: Theme.accentBrass
                    border.width: 1
                    z: 5

                    RowLayout {
                        id: hudRow
                        anchors.centerIn: parent
                        spacing: 10

                        Text {
                            text: Math.round(root.selW) + " × " + Math.round(root.selH)
                            color: Theme.fgPrimary
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            font.bold: true
                        }

                        Rectangle {
                            Layout.preferredHeight: 22
                            Layout.preferredWidth: capTxt.implicitWidth + 14
                            radius: 4
                            color: capMouse.containsMouse ? Theme.accentCyan : (Theme.isLight ? "#D5E8EC" : "#143038")
                            border.color: Theme.accentCyan
                            border.width: 1

                            Text {
                                id: capTxt
                                anchors.centerIn: parent
                                text: "Capture ↵"
                                color: capMouse.containsMouse ? Theme.bgCanvas : Theme.accentCyan
                                font.family: Theme.fontMono
                                font.pixelSize: 10
                                font.bold: true
                            }

                            MouseArea {
                                id: capMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.confirm()
                            }
                        }

                        Text {
                            text: "Esc"
                            color: Theme.fgMuted
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                        }
                    }
                }
            }
        }
    }
}
