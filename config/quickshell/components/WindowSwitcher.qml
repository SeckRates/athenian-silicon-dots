import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import ".."

// Athenian Silicon — Windows-Style Live Window Preview Switcher (Alt + Tab)
// Uses Quickshell.Wayland.ScreencopyView for live GPU-accelerated thumbnails.
PanelWindow {
    id: switcher
    property bool shown: false
    property int selectedIndex: 0
    property var windows: []

    visible: shown
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Component.onCompleted: Hyprland.refreshToplevels()

    function refreshWindows() {
        const raw = Hyprland.toplevels ? Hyprland.toplevels.values : []
        const list = []
        for (let i = 0; i < raw.length; i++) {
            const t = raw[i]
            if (!t) continue
            const ipc = t.lastIpcObject || {}
            if (ipc.mapped === false) continue
            list.push({
                address: String(t.address || ipc.address || ""),
                title: String(t.title || ipc.title || "Untitled"),
                cls: String(ipc.class || (t.wayland ? t.wayland.appId : "") || "app"),
                wsName: (t.workspace && t.workspace.name) ? String(t.workspace.name)
                      : (ipc.workspace && ipc.workspace.name ? String(ipc.workspace.name) : "—"),
                focusId: (typeof ipc.focusHistoryID === "number") ? ipc.focusHistoryID : 9999,
                wayland: t.wayland || null
            })
        }
        list.sort(function(a, b) { return a.focusId - b.focusId })
        switcher.windows = list
    }

    function cycle(step) {
        if (!switcher.shown) {
            refreshWindows()
            if (switcher.windows.length === 0) return
            switcher.shown = true
            if (switcher.windows.length === 1) {
                switcher.selectedIndex = 0
            } else if (step >= 0) {
                switcher.selectedIndex = 1
            } else {
                switcher.selectedIndex = switcher.windows.length - 1
            }
            keyCatcher.forceActiveFocus()
            return
        }
        const n = switcher.windows.length
        if (n === 0) {
            switcher.shown = false
            return
        }
        switcher.selectedIndex = (switcher.selectedIndex + step + n) % n
        keyCatcher.forceActiveFocus()
    }

    function commitSelection() {
        const list = switcher.windows
        if (list.length === 0) {
            switcher.shown = false
            return
        }
        const idx = Math.max(0, Math.min(switcher.selectedIndex, list.length - 1))
        const target = list[idx]
        switcher.shown = false
        if (!target || !target.address) return
        const fullAddr = target.address.startsWith("0x") ? target.address : ("0x" + target.address)
        Hyprland.dispatch("hl.dsp.focus({ window = \"address:" + fullAddr + "\" })")
    }

    function cancel() {
        switcher.shown = false
    }

    Rectangle {
        id: keyCatcher
        anchors.fill: parent
        color: Qt.rgba(8/255, 10/255, 14/255, 0.72)
        focus: switcher.shown

        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_Escape) {
                switcher.cancel()
                event.accepted = true
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                switcher.commitSelection()
                event.accepted = true
            } else if (event.key === Qt.Key_Right || event.key === Qt.Key_Tab) {
                switcher.cycle(1)
                event.accepted = true
            } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Backtab) {
                switcher.cycle(-1)
                event.accepted = true
            } else if (event.key === Qt.Key_Down) {
                const cols = Math.max(1, Math.min(4, switcher.windows.length))
                switcher.cycle(cols)
                event.accepted = true
            } else if (event.key === Qt.Key_Up) {
                const cols = Math.max(1, Math.min(4, switcher.windows.length))
                switcher.cycle(-cols)
                event.accepted = true
            }
        }

        Keys.onReleased: function(event) {
            if (event.key === Qt.Key_Alt || event.key === Qt.Key_AltGr) {
                switcher.commitSelection()
                event.accepted = true
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: switcher.cancel()
        }

        // Centered Athenian Silicon Preview Panel
        Rectangle {
            id: panel
            readonly property int cols: Math.max(1, Math.min(4, switcher.windows.length))
            readonly property int rows: Math.max(1, Math.ceil(switcher.windows.length / cols))
            readonly property int tileW: 276
            readonly property int tileH: 206
            readonly property int gridGap: 14
            readonly property int gridW: cols * tileW + Math.max(0, cols - 1) * gridGap
            readonly property int gridH: rows * tileH + Math.max(0, rows - 1) * gridGap
            readonly property int maxGridH: Math.max(tileH, keyCatcher.height - 220)
            readonly property int visibleGridH: Math.min(maxGridH, gridH)

            width: Math.min(keyCatcher.width - 80, gridW + 48)
            height: Math.min(keyCatcher.height - 100, visibleGridH + 116)
            anchors.centerIn: parent
            radius: 10
            color: Theme.bgSurfaceHeavy
            border.color: Theme.accentBrass
            border.width: 2
            clip: true

            MouseArea { anchors.fill: parent }

            // Subtle corner brackets
            Image {
                source: Theme.cornerBracketSvg
                width: 24; height: 24
                anchors.top: parent.top; anchors.left: parent.left
                anchors.margins: 4
                opacity: 0.72
            }
            Image {
                source: Theme.cornerBracketSvg
                width: 24; height: 24
                anchors.top: parent.top; anchors.right: parent.right
                anchors.margins: 4
                mirror: true
                opacity: 0.72
            }

            ColumnLayout {
                id: contentCol
                anchors.fill: parent
                anchors.margins: 22
                spacing: 12

                // Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10
                    Text {
                        text: "ATHENIAN ARCH  •  ACTIVE WINDOWS"
                        color: Theme.accentBrass
                        font.family: Theme.fontDisplay
                        font.pixelSize: 12
                        font.letterSpacing: 1.8
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: "[ " + (switcher.selectedIndex + 1) + " / " + switcher.windows.length + " ]"
                        color: Theme.fgMuted
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                    }
                }

                Image {
                    source: Theme.meanderSvg
                    Layout.fillWidth: true
                    Layout.preferredHeight: 10
                    fillMode: Image.TileHorizontally
                    opacity: 0.55
                }

                // Live Preview Grid
                Flickable {
                    Layout.fillWidth: true
                    Layout.preferredHeight: panel.visibleGridH
                    contentWidth: width
                    contentHeight: panel.gridH
                    clip: true
                    interactive: contentHeight > height

                    Grid {
                        id: previewGrid
                        width: panel.gridW
                        height: panel.gridH
                        columns: panel.cols
                        spacing: panel.gridGap
                        anchors.horizontalCenter: parent.horizontalCenter

                        Repeater {
                            model: switcher.windows
                            delegate: Rectangle {
                                readonly property bool isSel: index === switcher.selectedIndex
                                width: panel.tileW
                                height: panel.tileH
                                radius: 7
                                color: isSel ? Theme.bgElevated : Theme.bgCanvas
                                border.color: isSel ? Theme.accentCyan : Theme.borderDim
                                border.width: isSel ? 2 : 1

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 8
                                    spacing: 8

                                    // Live Window Thumbnail Container
                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 146
                                        radius: 4
                                        color: Theme.bgCanvas
                                        border.color: isSel ? Theme.accentBrassDim : Theme.borderDim
                                        border.width: 1
                                        clip: true

                                        ScreencopyView {
                                            id: thumb
                                            anchors.fill: parent
                                            captureSource: modelData.wayland
                                            live: switcher.shown && modelData.wayland !== null
                                            paintCursor: false
                                            constraintSize: Qt.size(260, 146)
                                        }

                                        // Clean fallback while frame initializes or if handle unavailable
                                        Column {
                                            visible: !thumb.hasContent
                                            anchors.centerIn: parent
                                            spacing: 4
                                            Text {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                text: "󰖯"
                                                color: Theme.accentBrass
                                                font.family: Theme.fontIcons
                                                font.pixelSize: 28
                                            }
                                            Text {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                text: modelData.cls
                                                color: Theme.fgMuted
                                                font.family: Theme.fontMono
                                                font.pixelSize: 10
                                            }
                                        }

                                        // Workspace Badge Overlay (top-left)
                                        Rectangle {
                                            anchors.top: parent.top
                                            anchors.left: parent.left
                                            anchors.margins: 6
                                            height: 18
                                            width: wsLbl.implicitWidth + 10
                                            radius: 3
                                            color: Qt.rgba(13/255, 16/255, 20/255, 0.86)
                                            border.color: isSel ? Theme.accentCyan : Theme.accentBrassDim
                                            border.width: 1
                                            Text {
                                                id: wsLbl
                                                anchors.centerIn: parent
                                                text: modelData.wsName
                                                color: Theme.accentCyan
                                                font.family: Theme.fontMono
                                                font.pixelSize: 9
                                                font.bold: true
                                            }
                                        }
                                    }

                                    // App Class + Elided Title
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 6
                                        Text {
                                            text: modelData.cls
                                            color: isSel ? Theme.accentBrass : Theme.fgMuted
                                            font.family: Theme.fontMono
                                            font.pixelSize: 10
                                            font.bold: true
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                            text: modelData.title
                                            color: isSel ? Theme.fgPrimary : Theme.fgMuted
                                            font.family: Theme.fontMono
                                            font.pixelSize: 10
                                        }
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: switcher.selectedIndex = index
                                    onClicked: {
                                        switcher.selectedIndex = index
                                        switcher.commitSelection()
                                    }
                                }
                            }
                        }
                    }
                }

                // Footer Key Hint
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Alt+Tab Next   •   Alt+Shift+Tab Prev   •   Release Alt / ↵ / Click Switch   •   Esc Cancel"
                    color: Theme.fgMuted
                    font.family: Theme.fontMono
                    font.pixelSize: 9
                }
            }
        }
    }
}
