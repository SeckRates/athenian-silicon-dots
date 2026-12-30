import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: dock
    property bool dockVisible: true
    property bool elevateOverDashboard: false
    signal toggleDashboard()
    signal toggleLauncher()

    visible: dockVisible
    anchors {
        left: true
        top: true
        bottom: true
    }

    implicitWidth: Theme.dockWidth + 56
    color: "transparent"
    WlrLayershell.layer: dock.elevateOverDashboard ? WlrLayer.Overlay : WlrLayer.Top
    WlrLayershell.namespace: "quickshell"
    exclusiveZone: dockVisible ? Theme.dockWidth : 0
    mask: Region {
        item: dockRail
    }

    property bool popActive: false
    property real popCenterY: 0
    property real popSize: 58

    property string timeStr: Qt.formatDateTime(new Date(), "HH:mm")
    property string dateStr: Qt.formatDateTime(new Date(), "ddd dd").toUpperCase()
    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: {
            const now = new Date()
            dock.timeStr = Qt.formatDateTime(now, "HH:mm")
            dock.dateStr = Qt.formatDateTime(now, "ddd dd").toUpperCase()
        }
    }

    // Circular backing disc at z: 0 (behind dockRail) so only the rounded right protrusion shows in the gap
    Rectangle {
        z: 0
        width: dock.popSize + 12
        height: width
        radius: width / 2
        x: (Theme.dockWidth - width) / 2 + (dock.popActive ? 24 : 0)
        y: dock.popCenterY - height / 2
        scale: dock.popActive ? 1.24 : 1.0
        color: Theme.isLight ? "#F5EFEADE" : "#F5151A22"
        border.color: Theme.accentBrass
        border.width: 1.5
        opacity: dock.popActive ? 1.0 : 0.0

        Behavior on x {
            NumberAnimation { duration: 280; easing.type: Easing.OutQuint }
        }
        Behavior on y {
            NumberAnimation { duration: 220; easing.type: Easing.OutQuint }
        }
        Behavior on scale {
            NumberAnimation { duration: 280; easing.type: Easing.OutQuint }
        }
        Behavior on opacity {
            NumberAnimation { duration: 220; easing.type: Easing.OutQuint }
        }
    }

    Rectangle {
        id: dockRail
        z: 1
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: Theme.dockWidth
        color: Theme.bgCanvas
        border.width: 0
        clip: false

        // Clipped carved dark-stone classical pillar frame + glowing cyan PCB bundles
        Item {
            anchors.fill: parent
            clip: true

            Image {
                source: Theme.dockPillarSvg
                anchors.fill: parent
                fillMode: Image.Stretch
                smooth: true
            }
        }

        // ── Region 1: Top Clock Arch Niche (14..132 / 1042) ───────────────
        Item {
            y: parent.height * (14 / 1042)
            height: parent.height * (118 / 1042)
            width: parent.width

            Column {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: 8
                width: 56
                spacing: 3
                Image {
                    anchors.horizontalCenter: parent.horizontalCenter
                    source: Theme.iconsDir + "sundial.png"
                    width: 36
                    height: 36
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    mipmap: true
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: dock.timeStr
                    color: Theme.accentCyan
                    font.family: Theme.fontDisplay
                    font.pixelSize: 18
                    font.bold: true
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 14
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: dock.dateStr
                    color: Theme.accentBrass
                    font.family: Theme.fontDisplay
                    font.pixelSize: 10
                }
            }
        }

        // ── Region 2: Center Pillar Shaft (148..904 / 1042) ──────────────
        Item {
            y: parent.height * (148 / 1042)
            height: parent.height * (756 / 1042)
            width: parent.width

            Column {
                anchors.centerIn: parent
                spacing: 12

                // ── Classical Circular Medallion Buttons ─────────────────
                Repeater {
                    model: [
                        { icon: "󰋜", tip: "Triptych Dashboard", action: "dashboard", img: Theme.archLogoPng },
                        { icon: "", tip: "Terminal (kitty)", action: "terminal", img: Theme.iconsDir + "kitty.png" },
                        { icon: "󰆼", tip: "System & Docker", action: "btop", img: Theme.iconsDir + "docker.png" },
                        { icon: "󰍉", tip: "App Launcher", action: "launcher", img: Theme.iconsDir + "search.png" },
                        { icon: "󰉋", tip: "Nautilus", action: "files", img: Theme.iconsDir + "nautilus.png" },
                        { icon: "", tip: "Spotify", action: "spotify", img: Theme.iconsDir + "spotify.png" },
                        { icon: "󰝚", tip: "YouTube Music (MPV)", action: "ytmusic", img: Theme.iconsDir + "ytmusic.png" }
                    ]
                    delegate: Item {
                        id: slotItem
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 58
                        height: 58
                        z: btnArea.containsMouse ? 10 : 1

                        Item {
                            id: popVisual
                            anchors.fill: parent
                            scale: btnArea.containsMouse ? 1.24 : 1.0

                            transform: Translate {
                                x: btnArea.containsMouse ? 24 : 0
                                Behavior on x {
                                    NumberAnimation { duration: 280; easing.type: Easing.OutQuint }
                                }
                            }

                            Behavior on scale {
                                NumberAnimation { duration: 280; easing.type: Easing.OutQuint }
                            }

                            CircuitPulseRing {
                                anchors.fill: parent
                                anchors.margins: -5
                                active: btnArea.containsMouse
                            }

                            Image {
                                source: Theme.dockRingSvg
                                anchors.fill: parent
                                opacity: btnArea.containsMouse ? 1.0 : 0.85
                                rotation: btnArea.containsMouse ? 18 : 0

                                Behavior on rotation {
                                    NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
                                }
                                Behavior on opacity {
                                    NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
                                }
                            }

                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: 7
                                radius: 24
                                color: "transparent"
                                border.color: btnArea.containsMouse ? Theme.accentCyanDim : "transparent"
                                border.width: 1
                                Behavior on border.color {
                                    ColorAnimation { duration: 220 }
                                }
                            }

                            Image {
                                visible: modelData.img !== ""
                                source: modelData.img
                                anchors.centerIn: parent
                                width: 36
                                height: 36
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                                mipmap: true
                            }

                            Text {
                                visible: modelData.img === ""
                                anchors.centerIn: parent
                                text: modelData.icon
                                color: btnArea.containsMouse ? Theme.accentCyan : Theme.accentBrass
                                font.family: Theme.fontIcons
                                font.pixelSize: 18
                            }
                        }

                        // Stationary MouseArea prevents hover-flicker while popVisual slides right
                        MouseArea {
                            id: btnArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: {
                                dock.popCenterY = slotItem.mapToItem(dockRail, 0, 0).y + slotItem.height / 2
                                dock.popSize = slotItem.width
                                dock.popActive = true
                            }
                            onExited: dock.popActive = false
                            onClicked: {
                                if (modelData.action === "dashboard") dock.toggleDashboard()
                                else if (modelData.action === "launcher") dock.toggleLauncher()
                                else if (modelData.action === "terminal") Quickshell.execDetached(["kitty"])
                                else if (modelData.action === "btop") Quickshell.execDetached(["kitty", "btop"])
                                else if (modelData.action === "files") Quickshell.execDetached(["nautilus"])
                                else if (modelData.action === "spotify") Quickshell.execDetached(["flatpak", "run", "com.spotify.Client"])
                                else if (modelData.action === "ytmusic") Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/athenian-music"])
                            }
                        }
                    }
                }
            }
        }

        // ── Region 3: Bottom Stone Pedestal (920..1026 / 1042) ───────────
        Item {
            y: parent.height * (920 / 1042)
            height: parent.height * (106 / 1042)
            width: parent.width

            Column {
                anchors.centerIn: parent
                spacing: 3

                Item {
                    id: srSlotItem
                    width: 56
                    height: 56
                    anchors.horizontalCenter: parent.horizontalCenter
                    z: srArea.containsMouse ? 10 : 1

                    Item {
                        anchors.fill: parent
                        scale: srArea.containsMouse ? 1.24 : 1.0

                        transform: Translate {
                            x: srArea.containsMouse ? 24 : 0
                            Behavior on x {
                                NumberAnimation { duration: 280; easing.type: Easing.OutQuint }
                            }
                        }

                        Behavior on scale {
                            NumberAnimation { duration: 280; easing.type: Easing.OutQuint }
                        }

                        CircuitPulseRing {
                            anchors.fill: parent
                            anchors.margins: -5
                            active: srArea.containsMouse
                        }

                        Image {
                            id: medImg
                            source: Theme.medallionPng
                            anchors.fill: parent
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            mipmap: true
                        }

                        // Graceful fallback if PNG missing
                        Rectangle {
                            visible: medImg.status !== Image.Ready
                            anchors.fill: parent
                            radius: 25
                            color: Theme.bgElevated
                            border.color: Theme.accentBrass
                            border.width: 2
                            Text {
                                anchors.centerIn: parent
                                text: "SeckRates"
                                color: Theme.fgPrimary
                                font.family: Theme.fontDisplay
                                font.pixelSize: 8
                            }
                        }
                    }

                    MouseArea {
                        id: srArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: {
                            dock.popCenterY = srSlotItem.mapToItem(dockRail, 0, 0).y + srSlotItem.height / 2
                            dock.popSize = srSlotItem.width
                            dock.popActive = true
                        }
                        onExited: dock.popActive = false
                        onClicked: dock.toggleDashboard()
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: dockRail.width - 8
                    horizontalAlignment: Text.AlignHCenter
                    text: "SeckRates"
                    color: Theme.accentBrass
                    font.family: Theme.fontDisplay
                    font.pixelSize: 10
                    font.letterSpacing: 0.6
                    fontSizeMode: Text.HorizontalFit
                    minimumPixelSize: 8
                }
            }
        }
    }
}
