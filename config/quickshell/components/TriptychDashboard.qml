import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: dash
    required property var telemetry
    property bool shown: false
    property bool dockOpen: true

    visible: shown
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    margins {
        top: Theme.topBarHeight
        left: dash.dockOpen ? Theme.dockWidth : 0
    }

    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.keyboardFocus: shown ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    property string appFilter: ""
    property int selectedAppIndex: 0
    property string dayNum: Qt.formatDateTime(new Date(), "dd")
    property string monthName: Qt.formatDateTime(new Date(), "MMMM").toUpperCase()
    property string dayLine: Qt.formatDateTime(new Date(), "dddd • HH:mm")

    Timer {
        interval: 10000
        running: dash.shown
        repeat: true
        onTriggered: {
            const now = new Date()
            dash.dayNum = Qt.formatDateTime(now, "dd")
            dash.monthName = Qt.formatDateTime(now, "MMMM").toUpperCase()
            dash.dayLine = Qt.formatDateTime(now, "dddd • HH:mm")
        }
    }

    readonly property var pinnedApps: [
        { name: "Chrome", sub: "WEB BROWSER", cmd: ["google-chrome-stable"], iconFile: "chrome.png" },
        { name: "Kitty", sub: "TERMINAL EMULATOR", cmd: ["kitty"], iconFile: "kitty.png" },
        { name: "OBS Studio", sub: "STREAMING", cmd: ["obs"], iconFile: "obs.png" },
        { name: "VS Code", sub: "CODE EDITOR", cmd: ["code"], iconFile: "vscode.png" },
        { name: "Nautilus", sub: "FILE MANAGER", cmd: ["nautilus"], iconFile: "nautilus.png" },
        { name: "Vesktop", sub: "COMMUNICATION (DISCORD)", cmd: ["vesktop"], iconFile: "vesktop.png" },
        { name: "Docker Mgr", sub: "CONTAINERS", cmd: ["kitty", "sh", "-c", "docker ps -a; exec zsh"], iconFile: "docker.png" },
        { name: "Hubstaff", sub: "TIME TRACKER", cmd: ["sh", "-c", "cd \"$HOME/.local/bin/hubstaff\" && ./HubstaffClient.bin.x86_64"], iconFile: "hubstaff.png" },
        { name: "Slack", sub: "TEAM COMMUNICATION", cmd: ["flatpak", "run", "com.slack.Slack"], iconFile: "slack.png" },
        { name: "Spotify", sub: "MUSIC STREAMING", cmd: ["flatpak", "run", "com.spotify.Client"], icon: "", iconFile: "spotify.png" },
        { name: "YouTube Music", sub: "MUSIC STREAMING", cmd: ["google-chrome-stable", "--app=https://music.youtube.com/playlist?list=PLfUxJtuBlb0o"], icon: "󰝚", iconFile: "ytmusic.png" }
    ]

    function filteredApps() {
        const q = appFilter.trim().toLowerCase()
        if (q === "") return pinnedApps
        const res = pinnedApps.filter(a => a.name.toLowerCase().includes(q) || a.sub.toLowerCase().includes(q))
        return res
    }

    function launchSelectedApp() {
        const list = filteredApps()
        if (list.length === 0) return
        const idx = Math.max(0, Math.min(selectedAppIndex, list.length - 1))
        Quickshell.execDetached(list[idx].cmd)
        appSearch.text = ""
        dash.shown = false
    }

    onShownChanged: {
        if (shown) {
            selectedAppIndex = 0
            appSearch.text = ""
            appSearch.forceActiveFocus()
        }
    }

    // Backdrop dismiss layer with full Colonnade Pillars wallpaper
    Rectangle {
        anchors.fill: parent
        color: Theme.bgCanvas
        Keys.onEscapePressed: dash.shown = false

        Image {
            source: Theme.wallpaperPng
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            smooth: true
            mipmap: true
        }

        // Light obsidian vignette so Triptych cards pop while pillars stay clearly visible
        Rectangle {
            anchors.fill: parent
            color: Theme.isLight ? Qt.rgba(245/255, 240/255, 230/255, 0.22) : Qt.rgba(8/255, 10/255, 14/255, 0.28)
        }

        // Subtle seamless marble texture overlay
        Image {
            source: Theme.marbleGrainPng
            anchors.fill: parent
            fillMode: Image.Tile
            opacity: 0.10
        }

        MouseArea {
            anchors.fill: parent
            onClicked: dash.shown = false
        }

        // ── Triptych Three-Arch Layout ───────────────────────────────────────
        Item {
            anchors.centerIn: parent
            width: Math.min(parent.width - 64, 1340)
            height: Math.min(parent.height - 96, 720)

            // Catch clicks inside triptych so backdrop doesn't dismiss
            MouseArea { anchors.fill: parent }

            RowLayout {
                anchors.fill: parent
                spacing: 22

            // ════════════════════════════════════════════════════════════════
            // LEFT ARCH — APPLICATIONS (Carved Marble Arch + Applications)
            // ════════════════════════════════════════════════════════════════
            Item {
                Layout.preferredWidth: 350
                Layout.fillHeight: true

                Image {
                    source: Theme.triptychSideArchSvg
                    anchors.fill: parent
                    fillMode: Image.Stretch
                    smooth: true
                    z: 0
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 40
                    anchors.rightMargin: 40
                    anchors.topMargin: 52
                    anchors.bottomMargin: 76
                    spacing: 10
                    z: 2

                    Image {
                        source: Theme.archLogoPng
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: 64
                        Layout.preferredHeight: 64
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        mipmap: true
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "ATHENIAN ARCH"
                        color: Theme.accentBrass
                        font.family: Theme.fontDisplay
                        font.pixelSize: 10
                        font.letterSpacing: 1.2
                    }

                    Image {
                        source: Theme.meanderSvg
                        Layout.fillWidth: true
                        Layout.preferredHeight: 12
                        fillMode: Image.TileHorizontally
                        opacity: 0.6
                    }

                    // Search box
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 36
                        radius: 4
                        color: Theme.bgCanvas
                        border.color: Theme.accentCyan
                        border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 8
                            Text {
                                text: "󰍉"
                                color: Theme.accentCyan
                                font.family: Theme.fontIcons
                                font.pixelSize: 13
                            }
                            TextInput {
                                id: appSearch
                                Layout.fillWidth: true
                                color: Theme.fgPrimary
                                font.family: Theme.fontMono
                                font.pixelSize: 12
                                clip: true
                                focus: true
                                onTextChanged: {
                                    dash.appFilter = text
                                    dash.selectedAppIndex = 0
                                }
                                Keys.onEscapePressed: dash.shown = false
                                Keys.onReturnPressed: dash.launchSelectedApp()
                                Keys.onEnterPressed: dash.launchSelectedApp()
                                Keys.onDownPressed: {
                                    const n = dash.filteredApps().length
                                    if (n > 0) dash.selectedAppIndex = (dash.selectedAppIndex + 1) % n
                                }
                                Keys.onUpPressed: {
                                    const n = dash.filteredApps().length
                                    if (n > 0) dash.selectedAppIndex = (dash.selectedAppIndex - 1 + n) % n
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: parent.text === ""
                                    text: "Applications"
                                    color: Theme.fgMuted
                                    font.family: Theme.fontMono
                                    font.pixelSize: 12
                                }
                            }
                            Text {
                                text: "[ " + dash.filteredApps().length + " ]"
                                color: Theme.fgMuted
                                font.family: Theme.fontMono
                                font.pixelSize: 10
                            }
                        }
                    }

                    // App list
                    ListView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 4
                        model: dash.filteredApps()

                        delegate: Rectangle {
                            id: appRow
                            readonly property bool isActive: rowHover.containsMouse || index === dash.selectedAppIndex
                            width: ListView.view.width
                            height: 52
                            radius: 4
                            color: isActive ? Theme.bgElevated : "transparent"
                            border.color: isActive ? Theme.accentCyanDim : "transparent"
                            border.width: 1

                            Behavior on color {
                                ColorAnimation { duration: 120 }
                            }

                            Rectangle {
                                visible: parent.isActive
                                anchors.left: parent.left
                                anchors.top: parent.top
                                anchors.bottom: parent.bottom
                                width: 2
                                color: Theme.accentCyan
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 12

                                Item {
                                    readonly property bool hasPng: Boolean(modelData.iconFile)
                                    Layout.preferredWidth: 36
                                    Layout.preferredHeight: 36
                                    scale: appRow.isActive ? 1.18 : 1.0
                                    z: appRow.isActive ? 2 : 1

                                    Behavior on scale {
                                        NumberAnimation { duration: 150; easing.type: Easing.OutBack }
                                    }

                                    CircuitPulseRing {
                                        anchors.fill: parent
                                        anchors.margins: -4
                                        active: appRow.isActive
                                    }

                                    Image {
                                        visible: parent.hasPng
                                        source: modelData.iconFile ? (Theme.iconsDir + modelData.iconFile) : ""
                                        anchors.fill: parent
                                        fillMode: Image.PreserveAspectFit
                                        smooth: true
                                        mipmap: true
                                    }
                                    Text {
                                        visible: !parent.hasPng
                                        anchors.centerIn: parent
                                        text: modelData.icon || "󰣆"
                                        color: Theme.accentBrass
                                        font.family: Theme.fontIcons
                                        font.pixelSize: 16
                                    }
                                }

                                Column {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text {
                                        text: modelData.name
                                        color: Theme.fgPrimary
                                        font.family: Theme.fontMono
                                        font.pixelSize: 12
                                        font.bold: isActive
                                        elide: Text.ElideRight
                                        width: parent.width
                                    }
                                    Text {
                                        text: modelData.sub
                                        color: Theme.fgMuted
                                        font.family: Theme.fontMono
                                        font.pixelSize: 9
                                        elide: Text.ElideRight
                                        width: parent.width
                                    }
                                }
                            }

                            MouseArea {
                                id: rowHover
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: dash.selectedAppIndex = index
                                onClicked: {
                                    Quickshell.execDetached(modelData.cmd)
                                    appSearch.text = ""
                                    dash.shown = false
                                }
                            }
                        }
                    }
                }

                // Engraved APPLICATIONS label inside marble pedestal plaque
                Item {
                    z: 3
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height * (666 / 720)
                    width: parent.width * (202 / 350)
                    height: parent.height * (44 / 720)

                    Text {
                        anchors.centerIn: parent
                        text: "APPLICATIONS"
                        color: "#3A2C16"
                        font.family: Theme.fontDisplay
                        font.pixelSize: 13
                        font.bold: true
                        font.letterSpacing: 2.2
                    }
                }
            }

            // ════════════════════════════════════════════════════════════════
            // CENTER ARCH — ATHENIAN ARCH (Carved Marble Arch)
            // ════════════════════════════════════════════════════════════════
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                Item {
                    id: archBox
                    anchors.fill: parent

                    // Soft breathing cyan glow behind the carved marble arch
                    Rectangle {
                        anchors.centerIn: parent
                        width: Math.min(parent.width * 0.70, parent.height * 0.56)
                        height: parent.height * 0.74
                        radius: width / 2
                        color: Theme.accentCyan
                        opacity: 0.10

                        SequentialAnimation on opacity {
                            running: dash.shown
                            loops: Animation.Infinite
                            NumberAnimation { from: 0.07; to: 0.14; duration: 2600; easing.type: Easing.InOutSine }
                            NumberAnimation { from: 0.14; to: 0.07; duration: 2600; easing.type: Easing.InOutSine }
                        }
                    }

                    // Aspect-locked 768:1024 container keeps Socrates, arch frame, plinth label, and quick actions aligned
                    Item {
                        id: archContainer
                        readonly property real fitH: Math.min(archBox.height, archBox.width * (1024 / 768))
                        width: fitH * (768 / 1024)
                        height: fitH
                        anchors.centerIn: parent

                        // Socrates portrait tucked strictly inside the marble archway opening
                        Rectangle {
                            x: archContainer.width * 0.195
                            y: archContainer.height * 0.215
                            width: archContainer.width * 0.61
                            height: archContainer.height * 0.645
                            radius: width * 0.32
                            color: Theme.bgCanvas
                            clip: true
                            z: 1

                            Image {
                                id: socImg
                                source: Theme.socratesPng
                                anchors.fill: parent
                                fillMode: Image.PreserveAspectCrop
                                smooth: true
                                mipmap: true
                            }

                            Image {
                                visible: socImg.status !== Image.Ready
                                source: Theme.astrolabeSvg
                                width: 220
                                height: 220
                                anchors.centerIn: parent
                                opacity: 0.45
                            }
                        }

                        // Carved Marble Ionic Temple Archway Cutout
                        Image {
                            id: archFrameImg
                            source: Theme.templeArchPng
                            anchors.fill: parent
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            mipmap: true
                            z: 2
                        }

                        // Engraved SeckRates label locked inside exact marble base plaque (y=0.895..0.938)
                        Item {
                            x: archContainer.width * 0.36
                            y: archContainer.height * 0.895
                            width: archContainer.width * 0.28
                            height: archContainer.height * 0.043
                            z: 4

                            Text {
                                anchors.centerIn: parent
                                width: parent.width - 8
                                horizontalAlignment: Text.AlignHCenter
                                text: "SeckRates"
                                color: "#3A2C16"
                                font.family: Theme.fontDisplay
                                font.pixelSize: 12
                                font.bold: true
                                font.letterSpacing: 1.0
                                fontSizeMode: Text.HorizontalFit
                                minimumPixelSize: 8
                            }
                        }

                        // Embedded icon-only Quick Action Capsule tucked at bottom of arch frame
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 6
                            height: 34
                            width: quickRow.implicitWidth + 16
                            radius: 6
                            color: Theme.bgCanvas
                            border.color: Theme.accentBrassDim
                            border.width: 1
                            z: 5

                            Row {
                                id: quickRow
                                anchors.centerIn: parent
                                spacing: 6

                                Repeater {
                                    model: [
                                        { icon: "󰌾", tip: "Lock", cmd: ["hyprlock"] },
                                        { icon: "", tip: "Term", cmd: ["kitty"] },
                                        { icon: "󰒓", tip: "Sys", cmd: ["kitty", "btop"] },
                                        { icon: "󰖟", tip: "Web", cmd: ["google-chrome-stable"] },
                                        { icon: Theme.isLight ? "󰖙" : "󰖔", tip: "Theme", keepOpen: true, cmd: [Quickshell.env("HOME") + "/.config/hypr/scripts/toggle_theme.sh", "toggle"] },
                                        { icon: "", tip: "GNOME", cmd: [Quickshell.env("HOME") + "/.config/hypr/scripts/switch_to_gnome.sh"] },
                                        { icon: "󰍃", tip: "Logout", cmd: ["hyprctl", "dispatch", "hl.dsp.exit()"] },
                                        { icon: "⏻", tip: "Pwr", cmd: ["systemctl", "poweroff"], danger: true }
                                    ]
                                    delegate: Rectangle {
                                        width: 34
                                        height: 26
                                        radius: 4
                                        color: actMouse.containsMouse ? Theme.bgElevated : "transparent"
                                        border.color: actMouse.containsMouse ? (modelData.danger ? Theme.statusErr : Theme.accentCyan) : "transparent"
                                        border.width: 1
                                        scale: actMouse.containsMouse ? 1.12 : 1.0

                                        Behavior on scale {
                                            NumberAnimation { duration: 150; easing.type: Easing.OutBack }
                                        }

                                        Text {
                                            anchors.centerIn: parent
                                            text: modelData.icon
                                            color: modelData.danger ? Theme.statusErr : (actMouse.containsMouse ? Theme.accentCyan : Theme.fgPrimary)
                                            font.family: Theme.fontIcons
                                            font.pixelSize: 13
                                        }

                                        MouseArea {
                                            id: actMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                Quickshell.execDetached(modelData.cmd)
                                                if (!modelData.keepOpen) dash.shown = false
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ════════════════════════════════════════════════════════════════
            // RIGHT ARCH — CORE SYSTEM (Carved Marble Arch + Telemetry)
            // ════════════════════════════════════════════════════════════════
            Item {
                Layout.preferredWidth: 350
                Layout.fillHeight: true

                Image {
                    source: Theme.triptychSideArchSvg
                    anchors.fill: parent
                    fillMode: Image.Stretch
                    smooth: true
                    z: 0
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 40
                    anchors.rightMargin: 40
                    anchors.topMargin: 52
                    anchors.bottomMargin: 76
                    spacing: 10
                    z: 2

                    // Date Header
                    Column {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 2
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: dash.dayNum
                            color: Theme.accentBrass
                            font.family: Theme.fontDisplay
                            font.pixelSize: 34
                            font.bold: true
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: dash.monthName
                            color: Theme.fgPrimary
                            font.family: Theme.fontDisplay
                            font.pixelSize: 13
                            font.letterSpacing: 3
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: dash.dayLine + " • Pagadian UTC+8"
                            color: Theme.fgMuted
                            font.family: Theme.fontSerif
                            font.italic: true
                            font.pixelSize: 12
                        }
                    }

                    Image {
                        source: Theme.meanderSvg
                        Layout.fillWidth: true
                        Layout.preferredHeight: 12
                        fillMode: Image.TileHorizontally
                        opacity: 0.6
                    }

                    // Silicon Observability Card
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 208
                        radius: 8
                        color: Theme.bgCanvas
                        border.color: Theme.borderDim
                        border.width: 1

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 14
                            spacing: 10

                            // CPU Bar
                            Column {
                                Layout.fillWidth: true
                                spacing: 4
                                RowLayout {
                                    width: parent.width
                                    Text { text: "CPU: " + dash.telemetry.cpuName; color: Theme.fgPrimary; font.family: Theme.fontMono; font.pixelSize: 10; elide: Text.ElideRight; Layout.fillWidth: true }
                                    Item { Layout.fillWidth: true }
                                    Text { text: "[ " + dash.telemetry.cpuPct + "% ]"; color: Theme.accentCyan; font.family: Theme.fontMono; font.pixelSize: 10 }
                                }
                                Rectangle {
                                    width: parent.width; height: 6; radius: 3; color: Theme.bgElevated
                                    Rectangle {
                                        width: parent.width * Math.min(1, dash.telemetry.cpuPct / 100)
                                        height: parent.height; radius: 3; color: Theme.accentCyan
                                    }
                                }
                            }

                            // GPU + VRAM Guard Bar
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.preferredHeight: 48
                                radius: 5
                                color: dash.telemetry.vramState !== "ok" ? Qt.rgba(200/255, 164/255, 100/255, 0.14) : "transparent"
                                border.color: dash.telemetry.vramState !== "ok" ? Theme.vramColor(dash.telemetry.vramState) : "transparent"
                                border.width: 1

                                Column {
                                    anchors.fill: parent
                                    anchors.margins: 6
                                    spacing: 4
                                    RowLayout {
                                        width: parent.width
                                        Text {
                                            text: (dash.telemetry.vramState !== "ok" ? "⚠ " : "") + "VRAM: " + dash.telemetry.vramUsedGb.toFixed(1) + "G / " + dash.telemetry.vramTotalGb.toFixed(1) + "G"
                                            color: Theme.vramColor(dash.telemetry.vramState)
                                            font.family: Theme.fontMono
                                            font.pixelSize: 10
                                            font.bold: dash.telemetry.vramState !== "ok"
                                        }
                                        Item { Layout.fillWidth: true }
                                        Text { text: dash.telemetry.gpuTemp + "°C"; color: Theme.fgMuted; font.family: Theme.fontMono; font.pixelSize: 10 }
                                    }
                                    Rectangle {
                                        width: parent.width; height: 6; radius: 3; color: Theme.bgElevated
                                        Rectangle {
                                            width: parent.width * Math.min(1, dash.telemetry.vramPct / 100)
                                            height: parent.height; radius: 3; color: Theme.vramColor(dash.telemetry.vramState)
                                        }
                                    }
                                }
                            }

                            // RAM Bar
                            Column {
                                Layout.fillWidth: true
                                spacing: 4
                                RowLayout {
                                    width: parent.width
                                    Text { text: "RAM: " + dash.telemetry.ramUsedGb.toFixed(1) + " / " + dash.telemetry.ramTotalGb.toFixed(1) + " GiB"; color: Theme.fgPrimary; font.family: Theme.fontMono; font.pixelSize: 10 }
                                    Item { Layout.fillWidth: true }
                                    Text { text: "[ " + dash.telemetry.ramPct + "% ]"; color: Theme.fgMuted; font.family: Theme.fontMono; font.pixelSize: 10 }
                                }
                                Rectangle {
                                    width: parent.width; height: 6; radius: 3; color: Theme.bgElevated
                                    Rectangle {
                                        width: parent.width * Math.min(1, dash.telemetry.ramPct / 100)
                                        height: parent.height; radius: 3; color: Theme.statusOk
                                    }
                                }
                            }

                            // Docker & Tunnel Dots
                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: "DOCKER:"; color: Theme.fgMuted; font.family: Theme.fontMono; font.pixelSize: 10 }
                                Item { Layout.fillWidth: true }
                                Text { text: dash.telemetry.dockerLabel; color: Theme.fgPrimary; font.family: Theme.fontMono; font.pixelSize: 10 }
                                Rectangle { Layout.preferredWidth: 8; Layout.preferredHeight: 8; radius: 4; color: Theme.healthColor(dash.telemetry.dockerState) }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: "TUNNEL:"; color: Theme.fgMuted; font.family: Theme.fontMono; font.pixelSize: 10 }
                                Item { Layout.fillWidth: true }
                                Text { text: "seckrates.com " + dash.telemetry.tunnelStatus; color: Theme.fgPrimary; font.family: Theme.fontMono; font.pixelSize: 10 }
                                Rectangle { Layout.preferredWidth: 8; Layout.preferredHeight: 8; radius: 4; color: Theme.healthColor(dash.telemetry.tunnelState) }
                            }
                        }
                    }

                    // Localhost Services Card (live uptime + service name + port with word wrap)
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.minimumHeight: 96
                        radius: 8
                        color: Theme.bgCanvas
                        border.color: Theme.borderDim
                        border.width: 1

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 6

                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: "LOCALHOST SERVICES"
                                    color: Theme.accentBrass
                                    font.family: Theme.fontDisplay
                                    font.pixelSize: 10
                                    font.letterSpacing: 1.4
                                }
                                Item { Layout.fillWidth: true }
                                Text {
                                    text: "● up " + dash.telemetry.uptime
                                    color: Theme.statusOk
                                    font.family: Theme.fontMono
                                    font.pixelSize: 9
                                }
                            }

                            Flickable {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                clip: true
                                contentWidth: width
                                contentHeight: svcCol.implicitHeight
                                boundsBehavior: Flickable.StopAtBounds

                                Column {
                                    id: svcCol
                                    width: parent.width
                                    spacing: 6

                                    Repeater {
                                        model: dash.telemetry.localServices

                                        delegate: Rectangle {
                                            width: svcCol.width
                                            implicitHeight: svcText.implicitHeight + 10
                                            radius: 4
                                            color: Theme.bgSurface
                                            border.color: Theme.borderDim
                                            border.width: 1

                                            Text {
                                                id: svcText
                                                anchors {
                                                    left: parent.left
                                                    right: parent.right
                                                    verticalCenter: parent.verticalCenter
                                                    leftMargin: 8
                                                    rightMargin: 8
                                                }
                                                wrapMode: Text.Wrap
                                                textFormat: Text.StyledText
                                                font.family: Theme.fontMono
                                                font.pixelSize: 10
                                                lineHeight: 1.25
                                                color: Theme.fgPrimary
                                                text: "<font color='" + Theme.statusOk + "'>uptime : " + modelData.uptime + "</font>"
                                                    + " - " + modelData.name
                                                    + " - <font color='" + Theme.accentCyan + "'>" + modelData.port + "</font>"
                                            }
                                        }
                                    }

                                    Text {
                                        visible: !dash.telemetry.localServices || dash.telemetry.localServices.length === 0
                                        width: svcCol.width
                                        text: "No active localhost services"
                                        color: Theme.fgMuted
                                        font.family: Theme.fontMono
                                        font.pixelSize: 10
                                    }
                                }
                            }
                        }
                    }

                    // Now Playing Card
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 64
                        radius: 8
                        color: Theme.bgCanvas
                        border.color: Theme.accentCyanDim
                        border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 10

                            Image {
                                source: Theme.medallionPng
                                Layout.preferredWidth: 40
                                Layout.preferredHeight: 40
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                                mipmap: true
                            }

                            Column {
                                Layout.fillWidth: true
                                spacing: 2
                                Text {
                                    text: "NOW PLAYING"
                                    color: Theme.accentBrass
                                    font.family: Theme.fontDisplay
                                    font.pixelSize: 9
                                    font.letterSpacing: 1.2
                                }
                                Text {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    text: dash.telemetry.mediaTitle
                                    color: Theme.fgPrimary
                                    font.family: Theme.fontMono
                                    font.pixelSize: 10
                                }
                                // Cyan waveform bars (pulses while media is playing)
                                Row {
                                    spacing: 2
                                    height: 8
                                    Repeater {
                                        model: 14
                                        delegate: Rectangle {
                                            width: 3
                                            radius: 1
                                            color: Theme.accentCyan
                                            anchors.bottom: parent.bottom
                                            height: 3 + ((index * 5) % 6)

                                            SequentialAnimation on height {
                                                running: dash.shown && dash.telemetry.mediaStatus === "Playing"
                                                loops: Animation.Infinite
                                                NumberAnimation {
                                                    from: 2 + ((index * 3) % 4)
                                                    to: 6 + ((index * 5) % 4)
                                                    duration: 360 + (index % 5) * 90
                                                    easing.type: Easing.InOutSine
                                                }
                                                NumberAnimation {
                                                    from: 6 + ((index * 5) % 4)
                                                    to: 2 + ((index * 3) % 4)
                                                    duration: 360 + (index % 5) * 90
                                                    easing.type: Easing.InOutSine
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            Text {
                                text: dash.telemetry.mediaStatus === "Playing" ? "󰏤" : "󰐊"
                                color: Theme.accentCyan
                                font.family: Theme.fontIcons
                                font.pixelSize: 16
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Quickshell.execDetached(["playerctl", "play-pause"])
                                }
                            }
                        }
                    }
                }

                // Engraved CORE SYSTEM label inside marble pedestal plaque
                Item {
                    z: 3
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height * (666 / 720)
                    width: parent.width * (202 / 350)
                    height: parent.height * (44 / 720)

                    Text {
                        anchors.centerIn: parent
                        text: "CORE SYSTEM"
                        color: "#3A2C16"
                        font.family: Theme.fontDisplay
                        font.pixelSize: 13
                        font.bold: true
                        font.letterSpacing: 2.2
                    }
                }
            }
            }
        }
    }
}
