import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import ".."

PanelWindow {
    id: bar
    required property var telemetry
    signal toggleDashboard()
    signal toggleLauncher()
    signal previewScene(int wsId, string wsLabel, real centerX)
    signal hideScenePreview()

    property int pendingWsId: 1
    property string pendingWsLabel: ""
    property real pendingCenterX: 120

    Timer {
        id: previewTimer
        interval: 500
        repeat: false
        onTriggered: bar.previewScene(bar.pendingWsId, bar.pendingWsLabel, bar.pendingCenterX)
    }

    anchors {
        top: true
        left: true
        right: true
    }

    implicitHeight: Theme.topBarHeight
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "quickshell"
    exclusiveZone: Theme.topBarHeight

    property string clockStr: Qt.formatDateTime(new Date(), "HH:mm")
    readonly property int dp1WorkspaceId: {
        const mons = Hyprland.monitors ? Hyprland.monitors.values : []
        for (let i = 0; i < mons.length; i++) {
            const m = mons[i]
            if (m && m.name === "DP-1" && m.activeWorkspace) {
                return m.activeWorkspace.id
            }
        }
        return Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
    }
    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: bar.clockStr = Qt.formatDateTime(new Date(), "HH:mm")
    }

    Rectangle {
        id: barContent
        anchors.fill: parent
        color: Theme.bgSurfaceHeavy
        border.color: Theme.borderDim
        border.width: 1

        // Subtle bottom cyan hairline glow
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 1
            color: Theme.borderDim
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 0
            anchors.rightMargin: 14
            spacing: 10

            // ── Left: SeckRates badge aligned 1:1 with the 82px pillar dock ──
            Item {
                Layout.preferredWidth: Theme.dockWidth
                Layout.preferredHeight: Theme.topBarHeight

                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width - 8
                    height: 26
                    radius: 4
                    color: srMouse.containsMouse ? Theme.bgElevated : Theme.bgCanvas
                    border.color: srMouse.containsMouse ? Theme.accentCyan : Theme.accentBrassDim
                    border.width: 1

                    Text {
                        id: srLabel
                        anchors.centerIn: parent
                        width: parent.width - 8
                        horizontalAlignment: Text.AlignHCenter
                        text: "SeckRates"
                        color: Theme.accentBrass
                        font.family: Theme.fontDisplay
                        font.pixelSize: 11
                        font.bold: true
                        fontSizeMode: Text.HorizontalFit
                        minimumPixelSize: 8
                    }

                    MouseArea {
                        id: srMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: bar.toggleDashboard()
                    }
                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 1
                    height: 18
                    color: Theme.borderDim
                }
            }

            RowLayout {
                spacing: 4
                Repeater {
                    model: Theme.workspaces.slice(0, 6)
                    delegate: Item {
                        id: wsTab
                        property bool isFocused: (Hyprland.focusedWorkspace !== null && Hyprland.focusedWorkspace.id === modelData.id) || bar.dp1WorkspaceId === modelData.id
                        Layout.preferredWidth: wsText.implicitWidth + 20
                        Layout.preferredHeight: Theme.topBarHeight - 2

                        Rectangle {
                            anchors.fill: parent
                            anchors.topMargin: 4
                            anchors.bottomMargin: 4
                            radius: 3
                            color: wsMouse.containsMouse ? Theme.bgElevated : "transparent"
                        }

                        Text {
                            id: wsText
                            anchors.centerIn: parent
                            text: "[ " + modelData.label + " ]"
                            color: parent.isFocused ? Theme.fgPrimary : Theme.fgMuted
                            font.family: Theme.fontMono
                            font.pixelSize: 11
                            font.bold: parent.isFocused
                        }

                        // 2px #4FB3C4 underline on active workspace
                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: 2
                            color: parent.isFocused ? Theme.accentCyan : "transparent"
                        }

                        MouseArea {
                            id: wsMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            cursorShape: Qt.PointingHandCursor
                            onEntered: {
                                bar.pendingWsId = modelData.id
                                bar.pendingWsLabel = modelData.label
                                bar.pendingCenterX = wsTab.mapToItem(barContent, 0, 0).x + wsTab.width / 2
                                previewTimer.restart()
                            }
                            onExited: {
                                previewTimer.stop()
                                bar.hideScenePreview()
                            }
                            onClicked: function(mouse) {
                                previewTimer.stop()
                                bar.hideScenePreview()
                                const home = Quickshell.env("HOME")
                                if (mouse.button === Qt.RightButton) {
                                    Quickshell.execDetached([home + "/.config/hypr/scripts/move_to_workspace.sh", String(modelData.id), "--silent"])
                                } else if (mouse.button === Qt.MiddleButton || (mouse.modifiers & Qt.ShiftModifier)) {
                                    Quickshell.execDetached([home + "/.config/hypr/scripts/move_to_workspace.sh", String(modelData.id)])
                                } else {
                                    Quickshell.execDetached([home + "/.config/hypr/scripts/switch_workspace.sh", String(modelData.id)])
                                }
                            }
                        }
                    }
                }
            }

            Item { Layout.fillWidth: true }

            // ── Right: Silicon Observability Telemetry ───────────────────────
            // CPU %
            Text {
                text: "CPU " + bar.telemetry.cpuPct + "%"
                color: Theme.fgMuted
                font.family: Theme.fontMono
                font.pixelSize: 11
            }

            // RTX 3070 VRAM Guard (switches to Aged Brass #C8A464 > 6500 MiB)
            Rectangle {
                Layout.preferredHeight: 24
                Layout.preferredWidth: vramText.implicitWidth + 16
                radius: 4
                color: bar.telemetry.vramState === "warn" ? Qt.rgba(200/255, 164/255, 100/255, 0.14)
                     : bar.telemetry.vramState === "crit" ? Qt.rgba(209/255, 105/255, 105/255, 0.16)
                     : Theme.bgCanvas
                border.color: Theme.vramColor(bar.telemetry.vramState)
                border.width: 1

                Text {
                    id: vramText
                    anchors.centerIn: parent
                    text: (bar.telemetry.vramState !== "ok" ? "⚠ " : "󰢮 ") +
                          bar.telemetry.vramUsedGb.toFixed(1) + "G " +
                          bar.telemetry.gpuTemp + "°C"
                    color: bar.telemetry.vramState === "ok" ? Theme.fgPrimary : Theme.vramColor(bar.telemetry.vramState)
                    font.family: Theme.fontIcons
                    font.pixelSize: 10
                    font.bold: bar.telemetry.vramState !== "ok"
                }
            }

            // Docker Health Dot
            RowLayout {
                spacing: 5
                Rectangle {
                    Layout.preferredWidth: 7
                    Layout.preferredHeight: 7
                    radius: 4
                    color: Theme.healthColor(bar.telemetry.dockerState)
                }
                Text {
                    text: bar.telemetry.dockerLabel
                    color: Theme.fgMuted
                    font.family: Theme.fontMono
                    font.pixelSize: 10
                }
            }

            // Cloudflare Tunnel Dot
            RowLayout {
                spacing: 5
                Rectangle {
                    Layout.preferredWidth: 7
                    Layout.preferredHeight: 7
                    radius: 4
                    color: Theme.healthColor(bar.telemetry.tunnelState)
                }
                Text {
                    text: bar.telemetry.tunnelStatus
                    color: Theme.fgMuted
                    font.family: Theme.fontMono
                    font.pixelSize: 10
                }
            }

            // 240Hz Badge
            Rectangle {
                Layout.preferredHeight: 22
                Layout.preferredWidth: hzText.implicitWidth + 12
                radius: 3
                color: Theme.bgCanvas
                border.color: Theme.borderDim
                border.width: 1
                Text {
                    id: hzText
                    anchors.centerIn: parent
                    text: bar.telemetry.hz
                    color: Theme.accentCyan
                    font.family: Theme.fontMono
                    font.pixelSize: 10
                }
            }

            // Light / Dark Mode Toggle
            Rectangle {
                Layout.preferredHeight: 22
                Layout.preferredWidth: 24
                radius: 3
                color: themeBtnMouse.containsMouse ? Theme.bgElevated : Theme.bgCanvas
                border.color: themeBtnMouse.containsMouse ? Theme.accentCyan : Theme.borderDim
                border.width: 1

                Text {
                    anchors.centerIn: parent
                    text: Theme.isLight ? "󰖙" : "󰖔"
                    color: Theme.accentBrass
                    font.family: Theme.fontIcons
                    font.pixelSize: 12
                }

                MouseArea {
                    id: themeBtnMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Quickshell.execDetached([Quickshell.env("HOME") + "/.config/hypr/scripts/toggle_theme.sh", "toggle"])
                }
            }

            // Clock
            Text {
                text: bar.clockStr
                color: Theme.fgPrimary
                font.family: Theme.fontDisplay
                font.pixelSize: 13
                font.bold: true
            }
        }

        // ── True-Centered Active Window / Media Pill on barContent ───────────
        Rectangle {
            anchors.centerIn: parent
            height: 26
            width: Math.min(400, Math.max(200, winText.implicitWidth + 32))
            radius: 4
            color: Theme.bgCanvas
            border.color: Theme.borderDim
            border.width: 1

            Text {
                id: winText
                anchors.centerIn: parent
                width: parent.width - 20
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideMiddle
                text: {
                    if (Hyprland.activeToplevel && Hyprland.activeToplevel.title) {
                        return Hyprland.activeToplevel.title
                    }
                    if (bar.telemetry.mediaStatus === "Playing") {
                        return "♪ " + bar.telemetry.mediaTitle
                    }
                    return "~/src/seckrates • hyprland"
                }
                color: Theme.fgMuted
                font.family: Theme.fontMono
                font.pixelSize: 11
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Quickshell.execDetached(["playerctl", "play-pause"])
            }
        }
    }
}
