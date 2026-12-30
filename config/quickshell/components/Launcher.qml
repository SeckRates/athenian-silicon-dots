import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."

// Athenian Silicon — Pediment Dual-Pane App Launcher (Super + D)
// Framed with the sculpted carved-marble pediment_modal_frame.png cutout.
PanelWindow {
    id: launcher
    property bool shown: false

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
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    property string query: ""
    property int selectedIndex: 0

    readonly property var catalog: [
        { name: "Chrome", sub: "WEB BROWSER", exec: "google-chrome-stable", ws: "02: SEO", gpu: "VA-API Ready", icon: "󰖟", iconPng: Theme.iconsDir + "chrome.png" },
        { name: "Kitty", sub: "TERMINAL EMULATOR", exec: "kitty", ws: "Active", gpu: "OpenGL / Wayland", icon: "", iconPng: Theme.iconsDir + "kitty.png" },
        { name: "OBS Studio", sub: "STREAMING", exec: "obs", ws: "04: GFX", gpu: "NVENC Ready", icon: "󰕧", iconPng: Theme.iconsDir + "obs.png" },
        { name: "VS Code", sub: "CODE EDITOR", exec: "code", ws: "01: DEV (240Hz)", gpu: "Wayland Ready", icon: "󰨞", iconPng: Theme.iconsDir + "vscode.png" },
        { name: "Files", sub: "FILE MANAGER", exec: "nautilus", ws: "Active", gpu: "GTK4 / Wayland", icon: "󰉋", iconPng: Theme.iconsDir + "yazi.png" },
        { name: "Vesktop", sub: "COMMUNICATION (DISCORD)", exec: "vesktop", ws: "06: COMM (LG 32\")", gpu: "Wayland Ready", icon: "󰙯", iconPng: Theme.iconsDir + "vesktop.png" },
        { name: "Docker Mgr", sub: "CONTAINERS", exec: "kitty sh -c 'docker ps -a; exec zsh'", ws: "03: LAB", gpu: "Docker Engine", icon: "", iconPng: Theme.iconsDir + "docker.png" },
        { name: "Hubstaff", sub: "TIME TRACKER", exec: "cd \"$HOME/.local/bin/hubstaff\" && ./HubstaffClient.bin.x86_64", ws: "06: COMM (LG 32\")", gpu: "Desktop Client", icon: "󱑆", iconPng: Theme.iconsDir + "hubstaff.png" },
        { name: "Slack", sub: "TEAM COMMUNICATION", exec: "flatpak run com.slack.Slack", ws: "06: COMM (LG 32\")", gpu: "Flatpak / Wayland", icon: "󰒱", iconPng: Theme.iconsDir + "slack.png" },
        { name: "Spotify", sub: "MUSIC STREAMING", exec: "flatpak run com.spotify.Client", ws: "06: COMM (LG 32\")", gpu: "Flatpak / MPRIS", icon: "", iconPng: Theme.iconsDir + "spotify.png" },
        { name: "YouTube Music", sub: "MUSIC STREAMING", exec: "google-chrome-stable --app=https://music.youtube.com/playlist?list=PLfUxJtuBlb0o", ws: "06: COMM (LG 32\")", gpu: "Chrome App / MPRIS", icon: "󰝚", iconPng: Theme.iconsDir + "ytmusic.png" },
        { name: "Antigravity IDE", sub: "DEVELOPMENT • PIN 01:DEV", exec: "antigravity", ws: "01: DEV (240Hz)", gpu: "RTX 3070 Ready", icon: "󰅩", iconPng: "" },
        { name: "Aseprite", sub: "PIXEL ART • PIN 04:GFX", exec: "aseprite", ws: "04: GFX", gpu: "RTX 3070 Ready", icon: "󰏘", iconPng: "" },
        { name: "Blender", sub: "3D MODELING • PIN 04:GFX", exec: "blender", ws: "04: GFX", gpu: "CUDA / OptiX", icon: "󰂫", iconPng: "" },
        { name: "btop++", sub: "SYSTEM MONITOR", exec: "kitty btop", ws: "03: LAB", gpu: "CUDA Probe", icon: "󰍛", iconPng: "" },
        { name: "Albion Online", sub: "GAMING • DIRECT SCANOUT", exec: "albion-online", ws: "05: PLAY (Tearing)", gpu: "RTX 3070 240Hz", icon: "󰊗", iconPng: "" },
        { name: "Yazi (Terminal)", sub: "CLI FILE MANAGER", exec: "kitty --title \"kitty: yazi\" yazi", ws: "Active", gpu: "Kitty Graphics", icon: "󰉋", iconPng: "" }
    ]

    function results() {
        const q = query.trim()
        if (q.startsWith(">")) {
            const cmd = q.slice(1).trim()
            return [{ name: cmd === "" ? "Run shell command..." : cmd, sub: "SHELL EXECUTION", exec: cmd, ws: "Background / kitty", gpu: "POSIX", icon: "❯" }]
        }
        if (q.startsWith("@")) {
            const prompt = q.slice(1).trim()
            return [{ name: prompt === "" ? "Open agy prompt..." : "agy: " + prompt, sub: "ANTIGRAVITY AGENT", exec: "kitty -e agy", ws: "01: DEV", gpu: "RTX 3070 Ready", icon: "󰚩" }]
        }
        if (q.startsWith("d:")) {
            const svc = q.slice(2).trim()
            return [{ name: svc === "" ? "Docker Stack Overview" : "Docker: " + svc, sub: "CONTAINER FILTER", exec: "kitty -e sh -c 'docker ps | grep -i \"" + svc + "\" || docker ps; read'", ws: "03: LAB", gpu: "Docker Engine", icon: "" }]
        }
        const ql = q.toLowerCase()
        if (ql === "") return catalog
        return catalog.filter(item =>
            item.name.toLowerCase().includes(ql) ||
            item.sub.toLowerCase().includes(ql) ||
            item.exec.toLowerCase().includes(ql)
        )
    }

    function launchSelected(inTerminal) {
        const list = results()
        if (list.length === 0) return
        const idx = Math.max(0, Math.min(selectedIndex, list.length - 1))
        const item = list[idx]
        if (!item.exec) return
        if (inTerminal) {
            Quickshell.execDetached(["kitty", "-e", "sh", "-c", item.exec])
        } else {
            Quickshell.execDetached(["sh", "-c", item.exec])
        }
        launcher.shown = false
        searchInput.text = ""
    }

    onShownChanged: {
        if (shown) {
            selectedIndex = 0
            searchInput.text = ""
            searchInput.forceActiveFocus()
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(8/255, 10/255, 14/255, 0.72)

        MouseArea {
            anchors.fill: parent
            onClicked: launcher.shown = false
        }

        // ── 4:3 Carved Marble Pediment Modal Container ──────────────────────
        Item {
            id: modal
            width: 840
            height: 630
            anchors.centerIn: parent

            MouseArea { anchors.fill: parent }

            // Layer 1: Dark basalt interior backing tucked behind marble frame
            Rectangle {
                x: modal.width * 0.125
                y: modal.height * 0.195
                width: modal.width * 0.750
                height: modal.height * 0.700
                color: Theme.bgSurfaceHeavy
                border.color: pedimentImg.status === Image.Ready ? "transparent" : Theme.accentBrass
                border.width: pedimentImg.status === Image.Ready ? 0 : 2
                z: 1

                Image {
                    source: Theme.marbleGrainPng
                    anchors.fill: parent
                    fillMode: Image.Tile
                    opacity: 0.28
                }
            }

            // Layer 2: Carved Marble Ionic Pediment Frame Cutout
            Image {
                id: pedimentImg
                source: Theme.pedimentFramePng
                anchors.fill: parent
                fillMode: Image.PreserveAspectFit
                smooth: true
                z: 2
            }

            // Layer 3: Engraved Titles on Marble Scroll & Plinths + Interior UI
            Text {
                x: 0
                y: modal.height * 0.192
                width: modal.width
                horizontalAlignment: Text.AlignHCenter
                text: "ATHENIAN ARCH  •  APPLICATIONS"
                color: "#3A2C16"
                font.family: Theme.fontDisplay
                font.pixelSize: 11
                font.bold: true
                font.letterSpacing: 1.5
                z: 4
            }

            Text {
                x: modal.width * 0.068
                y: modal.height * 0.903
                text: "APPLICATIONS"
                color: "#3A2C16"
                font.family: Theme.fontDisplay
                font.pixelSize: 9
                font.bold: true
                font.letterSpacing: 0.8
                z: 4
            }

            Text {
                x: modal.width * 0.806
                y: modal.height * 0.903
                text: "CORE SYSTEM"
                color: "#3A2C16"
                font.family: Theme.fontDisplay
                font.pixelSize: 9
                font.bold: true
                font.letterSpacing: 0.8
                z: 4
            }

            // Interior Dual-Pane Content Area (fits cleanly inside marble columns)
            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: modal.width * 0.158
                anchors.rightMargin: modal.width * 0.158
                anchors.topMargin: modal.height * 0.262
                anchors.bottomMargin: modal.height * 0.145
                spacing: 12
                z: 3

                // Search Bar
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    radius: 5
                    color: Theme.bgCanvas
                    border.color: Theme.accentCyan
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 8

                        Text {
                            text: "󰍉"
                            color: Theme.accentCyan
                            font.family: Theme.fontIcons
                            font.pixelSize: 14
                        }

                        TextInput {
                            id: searchInput
                            Layout.fillWidth: true
                            color: Theme.fgPrimary
                            font.family: Theme.fontMono
                            font.pixelSize: 12
                            clip: true
                            focus: true
                            onTextChanged: {
                                launcher.query = text
                                launcher.selectedIndex = 0
                            }
                            Keys.onEscapePressed: launcher.shown = false
                            Keys.onReturnPressed: launcher.launchSelected(false)
                            Keys.onEnterPressed: launcher.launchSelected(false)
                            Keys.onTabPressed: launcher.launchSelected(true)
                            Keys.onDownPressed: {
                                const n = launcher.results().length
                                if (n > 0) launcher.selectedIndex = (launcher.selectedIndex + 1) % n
                            }
                            Keys.onUpPressed: {
                                const n = launcher.results().length
                                if (n > 0) launcher.selectedIndex = (launcher.selectedIndex - 1 + n) % n
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: parent.text === ""
                                text: "Search apps, > shell, @ agy, d: docker..."
                                color: Theme.fgMuted
                                font.family: Theme.fontMono
                                font.pixelSize: 11
                            }
                        }

                        Text {
                            text: "[ " + launcher.results().length + " / " + launcher.catalog.length + " ]"
                            color: Theme.fgMuted
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                        }
                    }
                }

                // Dual-Pane Body
                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 14

                    // Left Pane: Results List
                    ListView {
                        Layout.preferredWidth: 300
                        Layout.fillHeight: true
                        clip: true
                        spacing: 4
                        model: launcher.results()
                        currentIndex: launcher.selectedIndex

                        delegate: Rectangle {
                            property bool isSel: index === launcher.selectedIndex
                            width: ListView.view.width
                            height: 52
                            radius: 5
                            color: isSel ? Theme.fgPrimary : (itemHover.containsMouse ? Theme.bgElevated : "transparent")
                            border.color: isSel ? Theme.accentBrass : "transparent"
                            border.width: 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 12

                                Rectangle {
                                    readonly property bool hasPng: Boolean(modelData.iconPng)
                                    Layout.preferredWidth: 36
                                    Layout.preferredHeight: 36
                                    radius: 4
                                    color: hasPng ? "transparent" : (isSel ? Theme.bgCanvas : Theme.bgElevated)
                                    scale: (isSel || itemHover.containsMouse) ? 1.16 : 1.0
                                    z: (isSel || itemHover.containsMouse) ? 2 : 1

                                    Behavior on scale {
                                        NumberAnimation { duration: 150; easing.type: Easing.OutBack }
                                    }

                                    CircuitPulseRing {
                                        anchors.fill: parent
                                        anchors.margins: -4
                                        active: isSel || itemHover.containsMouse
                                    }

                                    Image {
                                        visible: parent.hasPng
                                        source: modelData.iconPng || ""
                                        anchors.fill: parent
                                        fillMode: Image.PreserveAspectFit
                                        smooth: true
                                        mipmap: true
                                    }
                                    Text {
                                        visible: !parent.hasPng
                                        anchors.centerIn: parent
                                        text: modelData.icon
                                        color: isSel ? Theme.accentCyan : Theme.accentBrass
                                        font.family: Theme.fontIcons
                                        font.pixelSize: 13
                                    }
                                }

                                Column {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text {
                                        text: modelData.name
                                        color: isSel ? Theme.bgCanvas : Theme.fgPrimary
                                        font.family: Theme.fontMono
                                        font.pixelSize: 11
                                        font.bold: isSel
                                        elide: Text.ElideRight
                                        width: parent.width
                                    }
                                    Text {
                                        text: modelData.sub
                                        color: isSel ? Theme.borderDim : Theme.fgMuted
                                        font.family: Theme.fontMono
                                        font.pixelSize: 9
                                        elide: Text.ElideRight
                                        width: parent.width
                                    }
                                }

                                Text {
                                    visible: isSel
                                    text: "↵"
                                    color: Theme.bgCanvas
                                    font.pixelSize: 12
                                    font.bold: true
                                }
                            }

                            MouseArea {
                                id: itemHover
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: launcher.selectedIndex = index
                                onClicked: launcher.launchSelected(false)
                            }
                        }
                    }

                    // Right Pane: Preview Card
                    Rectangle {
                        id: previewCard
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 6
                        color: Theme.bgCanvas
                        border.color: Theme.accentBrassDim
                        border.width: 1
                        clip: true

                        readonly property var activeItem: {
                            const list = launcher.results()
                            if (list.length === 0) return null
                            return list[Math.max(0, Math.min(launcher.selectedIndex, list.length - 1))]
                        }

                        // Slowly rotating astrolabe watermark
                        Image {
                            id: astroSpin
                            source: Theme.astrolabeSvg
                            width: 196
                            height: 196
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            anchors.rightMargin: -42
                            anchors.bottomMargin: -34
                            opacity: 0.14

                            RotationAnimation on rotation {
                                from: 0
                                to: 360
                                duration: 60000
                                loops: Animation.Infinite
                                running: launcher.shown
                            }
                        }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 16
                            spacing: 10
                            visible: previewCard.activeItem !== null

                            Image {
                                source: (previewCard.activeItem && previewCard.activeItem.iconPng) ? previewCard.activeItem.iconPng : Theme.medallionPng
                                Layout.alignment: Qt.AlignHCenter
                                Layout.preferredWidth: 84
                                Layout.preferredHeight: 84
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                                mipmap: true
                            }

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: previewCard.activeItem ? previewCard.activeItem.name : ""
                                color: Theme.fgPrimary
                                font.family: Theme.fontDisplay
                                font.pixelSize: 16
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 1
                                color: Theme.borderDim
                            }

                            GridLayout {
                                Layout.fillWidth: true
                                columns: 2
                                rowSpacing: 5
                                columnSpacing: 10

                                Text { text: "exec:"; color: Theme.fgMuted; font.family: Theme.fontMono; font.pixelSize: 10 }
                                Text { text: previewCard.activeItem ? previewCard.activeItem.exec : ""; color: Theme.fgPrimary; font.family: Theme.fontMono; font.pixelSize: 10; elide: Text.ElideRight; Layout.fillWidth: true }

                                Text { text: "workspace:"; color: Theme.fgMuted; font.family: Theme.fontMono; font.pixelSize: 10 }
                                Text { text: previewCard.activeItem ? previewCard.activeItem.ws : ""; color: Theme.accentCyan; font.family: Theme.fontMono; font.pixelSize: 10 }

                                Text { text: "gpu:"; color: Theme.fgMuted; font.family: Theme.fontMono; font.pixelSize: 10 }
                                Text { text: previewCard.activeItem ? previewCard.activeItem.gpu : ""; color: Theme.statusOk; font.family: Theme.fontMono; font.pixelSize: 10 }
                            }

                            Item { Layout.fillHeight: true }

                            RowLayout {
                                Layout.alignment: Qt.AlignHCenter
                                spacing: 6
                                Repeater {
                                    model: ["↵ Launch", "Tab Term", "Esc Close"]
                                    delegate: Rectangle {
                                        Layout.preferredHeight: 22
                                        Layout.preferredWidth: chipTxt.implicitWidth + 12
                                        radius: 3
                                        color: Theme.bgElevated
                                        border.color: Theme.borderDim
                                        border.width: 1
                                        Text {
                                            id: chipTxt
                                            anchors.centerIn: parent
                                            text: modelData
                                            color: Theme.fgMuted
                                            font.family: Theme.fontMono
                                            font.pixelSize: 9
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
