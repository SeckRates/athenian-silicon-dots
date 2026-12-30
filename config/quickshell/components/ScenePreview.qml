import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import ".."

// Athenian Silicon — 1s Hover Scene Preview Popup (192x108 Live Thumbnails)
PanelWindow {
    id: previewWin
    property bool shown: false
    property int wsId: 1
    property string wsLabel: ""
    property real anchorX: 120
    property var items: []

    readonly property int thumbW: 192
    readonly property int thumbH: 108
    readonly property int cardGap: 10
    readonly property int cardCount: Math.max(1, Math.min(4, items.length))
    readonly property int totalCardW: cardCount * thumbW + (cardCount - 1) * cardGap

    visible: shown
    implicitWidth: totalCardW + 24
    implicitHeight: (items.length > 0 ? (thumbH + 22) : thumbH) + 46

    anchors {
        top: true
        left: true
    }
    margins {
        top: Theme.topBarHeight + 6
        left: Math.max(12, Math.min((previewWin.screen ? previewWin.screen.width : 1920) - previewWin.implicitWidth - 12, Math.round(previewWin.anchorX - previewWin.implicitWidth / 2)))
    }

    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}

    function showForScene(id, label, centerX) {
        const secId = (id === 11) ? 12 : (id + 5)
        const raw = Hyprland.toplevels ? Hyprland.toplevels.values : []
        const list = []
        for (let i = 0; i < raw.length; i++) {
            const t = raw[i]
            if (!t) continue
            const ipc = t.lastIpcObject || {}
            if (ipc.mapped === false) continue
            const wid = (t.workspace && typeof t.workspace.id === "number") ? t.workspace.id
                      : (ipc.workspace && typeof ipc.workspace.id === "number" ? ipc.workspace.id : -1)
            if (wid !== id && wid !== secId) continue
            list.push({
                title: String(t.title || ipc.title || "Untitled"),
                cls: String(ipc.class || (t.wayland ? t.wayland.appId : "") || "app"),
                wsName: (t.workspace && t.workspace.name) ? String(t.workspace.name)
                      : (ipc.workspace && ipc.workspace.name ? String(ipc.workspace.name) : String(wid)),
                focusId: (typeof ipc.focusHistoryID === "number") ? ipc.focusHistoryID : 9999,
                wayland: t.wayland || null
            })
        }
        list.sort(function(a, b) { return a.focusId - b.focusId })
        previewWin.wsId = id
        previewWin.wsLabel = label
        previewWin.anchorX = centerX
        previewWin.items = list.slice(0, 4)
        previewWin.shown = true
    }

    function hide() {
        previewWin.shown = false
        previewWin.items = []
    }

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: Theme.bgSurfaceHeavy
        border.color: Theme.accentBrass
        border.width: 1
        clip: true

        opacity: previewWin.shown ? 1.0 : 0.0
        Behavior on opacity {
            NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
        }

        Column {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 8

            // Header Row
            RowLayout {
                width: previewWin.totalCardW
                height: 16

                Text {
                    text: "[ " + previewWin.wsLabel + " ]"
                    color: Theme.accentBrass
                    font.family: Theme.fontDisplay
                    font.pixelSize: 10
                    font.bold: true
                    font.letterSpacing: 1.2
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: "[ " + previewWin.items.length + " ]"
                    color: Theme.fgMuted
                    font.family: Theme.fontMono
                    font.pixelSize: 9
                }
            }

            // Live 192x108 Window Thumbnails
            Row {
                visible: previewWin.items.length > 0
                spacing: previewWin.cardGap

                Repeater {
                    model: previewWin.items
                    delegate: Column {
                        width: previewWin.thumbW
                        spacing: 4

                        Rectangle {
                            width: previewWin.thumbW
                            height: previewWin.thumbH
                            radius: 5
                            color: Theme.bgCanvas
                            border.color: Theme.accentCyanDim
                            border.width: 1
                            clip: true

                            ScreencopyView {
                                id: scThumb
                                anchors.fill: parent
                                captureSource: modelData.wayland
                                live: previewWin.shown && modelData.wayland !== null
                                paintCursor: false
                                constraintSize: Qt.size(previewWin.thumbW, previewWin.thumbH)
                            }

                            Column {
                                visible: !scThumb.hasContent
                                anchors.centerIn: parent
                                spacing: 2
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "󰖯"
                                    color: Theme.accentBrass
                                    font.family: Theme.fontIcons
                                    font.pixelSize: 22
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: modelData.cls
                                    color: Theme.fgMuted
                                    font.family: Theme.fontMono
                                    font.pixelSize: 9
                                }
                            }

                            Rectangle {
                                anchors.top: parent.top
                                anchors.left: parent.left
                                anchors.margins: 4
                                height: 15
                                width: badgeTxt.implicitWidth + 8
                                radius: 3
                                color: Qt.rgba(13/255, 16/255, 20/255, 0.88)
                                border.color: Theme.accentBrassDim
                                border.width: 1
                                Text {
                                    id: badgeTxt
                                    anchors.centerIn: parent
                                    text: modelData.wsName
                                    color: Theme.accentCyan
                                    font.family: Theme.fontMono
                                    font.pixelSize: 8
                                    font.bold: true
                                }
                            }
                        }

                        Text {
                            width: previewWin.thumbW
                            elide: Text.ElideRight
                            text: modelData.cls + " • " + modelData.title
                            color: Theme.fgPrimary
                            font.family: Theme.fontMono
                            font.pixelSize: 9
                        }
                    }
                }
            }

            // Empty Scene 192x108 Card
            Rectangle {
                visible: previewWin.items.length === 0
                width: previewWin.thumbW
                height: previewWin.thumbH
                radius: 5
                color: Theme.bgCanvas
                border.color: Theme.borderDim
                border.width: 1
                clip: true

                Image {
                    source: Theme.wallpaperPng
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    opacity: 0.35
                    mipmap: true
                }

                Text {
                    anchors.centerIn: parent
                    text: "Empty Scene"
                    color: Theme.fgMuted
                    font.family: Theme.fontDisplay
                    font.pixelSize: 11
                    font.letterSpacing: 1.2
                }
            }
        }
    }
}
