import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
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
    property string rightTab: "system"
    readonly property string audioBtScript: Quickshell.env("HOME") + "/.config/scripts/telemetry/audio_bt_control.sh"
    property int sinkVol: 100
    property bool sinkMute: false
    property var audioSinks: []
    property int sourceVol: 100
    property bool sourceMute: false
    property var audioSources: []
    property bool btPowered: false
    property bool btDiscovering: false
    property var btDevices: []
    property string btBusyMac: ""
    property string dayNum: Qt.formatDateTime(new Date(), "dd")
    property string monthName: Qt.formatDateTime(new Date(), "MMMM").toUpperCase()
    property string dayLine: Qt.formatDateTime(new Date(), "dddd • HH:mm")

    function refreshAudioBt() {
        if (!audioBtProc.running) {
            audioBtProc.running = true
        }
    }

    function runAudioBt(args, delayMs) {
        const cmd = [dash.audioBtScript].concat(args)
        Quickshell.execDetached(cmd)
        delayedAudioRefresh.interval = delayMs || 260
        delayedAudioRefresh.restart()
    }

    Process {
        id: audioBtProc
        command: [dash.audioBtScript, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(this.text.trim())
                    if (!sinkSliderMa.pressed) dash.sinkVol = d.sink_vol ?? 0
                    dash.sinkMute = Boolean(d.sink_mute)
                    dash.audioSinks = d.sinks || []
                    if (!sourceSliderMa.pressed) dash.sourceVol = d.source_vol ?? 0
                    dash.sourceMute = Boolean(d.source_mute)
                    dash.audioSources = d.sources || []
                    dash.btPowered = Boolean(d.bt_powered)
                    dash.btDiscovering = Boolean(d.bt_discovering)
                    dash.btDevices = d.bt_devices || []
                    dash.btBusyMac = ""
                } catch (e) {}
            }
        }
    }

    Timer {
        id: delayedAudioRefresh
        interval: 260
        repeat: false
        onTriggered: dash.refreshAudioBt()
    }

    Timer {
        id: audioBtTimer
        interval: 2000
        running: dash.shown && dash.rightTab === "audio"
        repeat: true
        onTriggered: dash.refreshAudioBt()
    }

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
        { name: "LibreWolf", sub: "PRIVACY WEB BROWSER", cmd: ["librewolf"], icon: "󰈹", iconFile: "" },
        { name: "Kitty", sub: "TERMINAL EMULATOR", cmd: ["kitty"], iconFile: "kitty.png" },
        { name: "OBS Studio", sub: "STREAMING", cmd: ["obs"], iconFile: "obs.png" },
        { name: "VS Code", sub: "CODE EDITOR", cmd: ["code"], iconFile: "vscode.png" },
        { name: "Nautilus", sub: "FILE MANAGER", cmd: ["nautilus"], iconFile: "nautilus.png" },
        { name: "Vesktop", sub: "COMMUNICATION (DISCORD)", cmd: ["vesktop"], iconFile: "vesktop.png" },
        { name: "Docker Mgr", sub: "CONTAINERS", cmd: ["kitty", "sh", "-c", "docker ps -a; exec zsh"], iconFile: "docker.png" },
        { name: "Hubstaff", sub: "TIME TRACKER", cmd: ["sh", "-c", "cd \"$HOME/.local/bin/hubstaff\" && ./HubstaffClient.bin.x86_64"], iconFile: "hubstaff.png" },
        { name: "Slack", sub: "TEAM COMMUNICATION", cmd: ["flatpak", "run", "com.slack.Slack"], iconFile: "slack.png" },
        { name: "Spotify", sub: "MUSIC STREAMING", cmd: ["flatpak", "run", "com.spotify.Client"], icon: "", iconFile: "spotify.png" },
        { name: "YouTube Music", sub: "ATHENIAN MPV PLAYER", cmd: [Quickshell.env("HOME") + "/.local/bin/athenian-music"], icon: "󰝚", iconFile: "ytmusic.png" },
        { name: "Steam", sub: "GAMING • DIRECT SCANOUT", cmd: ["steam"], icon: "", iconFile: "" }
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
            dash.refreshAudioBt()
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
                                    scale: appRow.isActive ? 1.16 : 1.0
                                    z: appRow.isActive ? 2 : 1

                                    Behavior on scale {
                                        NumberAnimation { duration: 260; easing.type: Easing.OutQuint }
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

                    // Compact Right-Arch Mode Switcher: [ SYSTEM ] | [ AUDIO & BT ]
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 28
                        spacing: 6

                        Repeater {
                            model: [
                                { id: "system", label: "SYSTEM", icon: "󰍛" },
                                { id: "audio",  label: "AUDIO & BT", icon: "󰕾" }
                            ]
                            delegate: Rectangle {
                                required property var modelData
                                readonly property bool active: dash.rightTab === modelData.id
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 5
                                color: active ? Theme.bgElevated : Theme.bgCanvas
                                border.color: active ? Theme.accentCyan : (tabMa.containsMouse ? Theme.accentBrassDim : Theme.borderDim)
                                border.width: 1

                                Row {
                                    anchors.centerIn: parent
                                    spacing: 6
                                    Text {
                                        text: modelData.icon
                                        color: active ? Theme.accentCyan : Theme.accentBrass
                                        font.family: Theme.fontIcons
                                        font.pixelSize: 12
                                    }
                                    Text {
                                        text: modelData.label
                                        color: active ? Theme.fgPrimary : Theme.fgMuted
                                        font.family: Theme.fontDisplay
                                        font.pixelSize: 10
                                        font.bold: active
                                        font.letterSpacing: 1.0
                                    }
                                }

                                MouseArea {
                                    id: tabMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        dash.rightTab = modelData.id
                                        if (modelData.id === "audio") {
                                            dash.refreshAudioBt()
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ── TAB 1: SYSTEM (Observability + Localhost Services + Now Playing) ──
                    ColumnLayout {
                        visible: dash.rightTab === "system"
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 10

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
                                source: Theme.nowPlayingPng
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
                    } // end SYSTEM tab

                    // ── TAB 2: AUDIO & BT (Speaker, Microphone, Bluetooth) ───
                    ColumnLayout {
                        visible: dash.rightTab === "audio"
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 8

                        // Card 1: SPEAKER / OUTPUT
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 152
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
                                    spacing: 6
                                    Text {
                                        text: dash.sinkMute || dash.sinkVol === 0 ? "󰝟" : "󰕾"
                                        color: dash.sinkMute ? Theme.statusErr : Theme.accentCyan
                                        font.family: Theme.fontIcons
                                        font.pixelSize: 14
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                dash.sinkMute = !dash.sinkMute
                                                dash.runAudioBt(["toggle-sink-mute"], 220)
                                            }
                                        }
                                    }
                                    Text {
                                        text: "SPEAKER"
                                        color: Theme.accentBrass
                                        font.family: Theme.fontDisplay
                                        font.pixelSize: 10
                                        font.letterSpacing: 1.4
                                    }
                                    Item { Layout.fillWidth: true }
                                    Text {
                                        text: dash.sinkMute ? "MUTED" : (dash.sinkVol + "%")
                                        color: dash.sinkMute ? Theme.statusErr : Theme.accentCyan
                                        font.family: Theme.fontMono
                                        font.pixelSize: 10
                                        font.bold: true
                                    }
                                }

                                // Volume Slider (0..150%)
                                Item {
                                    id: sinkTrack
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 18
                                    readonly property real ratio: dash.sinkMute ? 0 : Math.max(0, Math.min(1, dash.sinkVol / 150))

                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        height: 6
                                        radius: 3
                                        color: Theme.bgElevated
                                        Rectangle {
                                            anchors.left: parent.left
                                            anchors.top: parent.top
                                            anchors.bottom: parent.bottom
                                            width: parent.width * sinkTrack.ratio
                                            radius: 3
                                            color: dash.sinkVol > 100 ? Theme.accentBrass : Theme.accentCyan
                                        }
                                    }
                                    Rectangle {
                                        width: 12; height: 12; radius: 6
                                        anchors.verticalCenter: parent.verticalCenter
                                        x: Math.max(0, Math.min(sinkTrack.width - width, sinkTrack.width * sinkTrack.ratio - width / 2))
                                        color: Theme.accentBrass
                                        border.color: Theme.accentCyan
                                        border.width: 1.5
                                    }
                                    MouseArea {
                                        id: sinkSliderMa
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        function setFromX(mx, applyNow) {
                                            const r = Math.max(0, Math.min(1, mx / Math.max(1, width)))
                                            const pct = Math.round(r * 150)
                                            dash.sinkVol = pct
                                            if (pct > 0) dash.sinkMute = false
                                            if (applyNow) dash.runAudioBt(["set-sink-vol", String(pct)], 300)
                                        }
                                        onPressed: function(mouse) { setFromX(mouse.x, false) }
                                        onPositionChanged: function(mouse) { if (pressed) setFromX(mouse.x, false) }
                                        onReleased: function(mouse) { setFromX(mouse.x, true) }
                                    }
                                }

                                // Speakers List
                                Flickable {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    clip: true
                                    contentWidth: width
                                    contentHeight: sinkListCol.implicitHeight
                                    boundsBehavior: Flickable.StopAtBounds

                                    Column {
                                        id: sinkListCol
                                        width: parent.width
                                        spacing: 4
                                        Repeater {
                                            model: dash.audioSinks
                                            delegate: Rectangle {
                                                required property var modelData
                                                width: sinkListCol.width
                                                height: 24
                                                radius: 4
                                                color: modelData.active ? Qt.rgba(Theme.accentCyan.r, Theme.accentCyan.g, Theme.accentCyan.b, 0.16)
                                                     : (sinkItemMa.containsMouse ? Theme.bgElevated : Theme.bgSurface)
                                                border.color: modelData.active ? Theme.accentCyan : Theme.borderDim
                                                border.width: 1

                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 7
                                                    anchors.rightMargin: 7
                                                    spacing: 6
                                                    Rectangle {
                                                        width: 6; height: 6; radius: 3
                                                        color: modelData.active ? Theme.accentCyan : Theme.fgMuted
                                                    }
                                                    Text {
                                                        Layout.fillWidth: true
                                                        text: modelData.label
                                                        color: modelData.active ? Theme.accentCyan : Theme.fgPrimary
                                                        font.family: Theme.fontMono
                                                        font.pixelSize: 9
                                                        elide: Text.ElideRight
                                                    }
                                                }
                                                MouseArea {
                                                    id: sinkItemMa
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: dash.runAudioBt(["set-sink", modelData.name], 320)
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // Card 2: MICROPHONE / INPUT
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 142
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
                                    spacing: 6
                                    Text {
                                        text: dash.sourceMute || dash.sourceVol === 0 ? "󰍭" : "󰍬"
                                        color: dash.sourceMute ? Theme.statusErr : Theme.statusOk
                                        font.family: Theme.fontIcons
                                        font.pixelSize: 14
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                dash.sourceMute = !dash.sourceMute
                                                dash.runAudioBt(["toggle-source-mute"], 220)
                                            }
                                        }
                                    }
                                    Text {
                                        text: "MICROPHONE"
                                        color: Theme.accentBrass
                                        font.family: Theme.fontDisplay
                                        font.pixelSize: 10
                                        font.letterSpacing: 1.4
                                    }
                                    Item { Layout.fillWidth: true }
                                    Text {
                                        text: dash.sourceMute ? "MUTED" : (dash.sourceVol + "%")
                                        color: dash.sourceMute ? Theme.statusErr : Theme.statusOk
                                        font.family: Theme.fontMono
                                        font.pixelSize: 10
                                        font.bold: true
                                    }
                                }

                                // Mic Gain Slider (0..150%)
                                Item {
                                    id: sourceTrack
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 18
                                    readonly property real ratio: dash.sourceMute ? 0 : Math.max(0, Math.min(1, dash.sourceVol / 150))

                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        height: 6
                                        radius: 3
                                        color: Theme.bgElevated
                                        Rectangle {
                                            anchors.left: parent.left
                                            anchors.top: parent.top
                                            anchors.bottom: parent.bottom
                                            width: parent.width * sourceTrack.ratio
                                            radius: 3
                                            color: dash.sourceVol > 100 ? Theme.accentBrass : Theme.statusOk
                                        }
                                    }
                                    Rectangle {
                                        width: 12; height: 12; radius: 6
                                        anchors.verticalCenter: parent.verticalCenter
                                        x: Math.max(0, Math.min(sourceTrack.width - width, sourceTrack.width * sourceTrack.ratio - width / 2))
                                        color: Theme.accentBrass
                                        border.color: Theme.statusOk
                                        border.width: 1.5
                                    }
                                    MouseArea {
                                        id: sourceSliderMa
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        function setFromX(mx, applyNow) {
                                            const r = Math.max(0, Math.min(1, mx / Math.max(1, width)))
                                            const pct = Math.round(r * 150)
                                            dash.sourceVol = pct
                                            if (pct > 0) dash.sourceMute = false
                                            if (applyNow) dash.runAudioBt(["set-source-vol", String(pct)], 300)
                                        }
                                        onPressed: function(mouse) { setFromX(mouse.x, false) }
                                        onPositionChanged: function(mouse) { if (pressed) setFromX(mouse.x, false) }
                                        onReleased: function(mouse) { setFromX(mouse.x, true) }
                                    }
                                }

                                // Mics List
                                Flickable {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    clip: true
                                    contentWidth: width
                                    contentHeight: srcListCol.implicitHeight
                                    boundsBehavior: Flickable.StopAtBounds

                                    Column {
                                        id: srcListCol
                                        width: parent.width
                                        spacing: 4
                                        Repeater {
                                            model: dash.audioSources
                                            delegate: Rectangle {
                                                required property var modelData
                                                width: srcListCol.width
                                                height: 24
                                                radius: 4
                                                color: modelData.active ? Qt.rgba(Theme.statusOk.r, Theme.statusOk.g, Theme.statusOk.b, 0.16)
                                                     : (srcItemMa.containsMouse ? Theme.bgElevated : Theme.bgSurface)
                                                border.color: modelData.active ? Theme.statusOk : Theme.borderDim
                                                border.width: 1

                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 7
                                                    anchors.rightMargin: 7
                                                    spacing: 6
                                                    Rectangle {
                                                        width: 6; height: 6; radius: 3
                                                        color: modelData.active ? Theme.statusOk : Theme.fgMuted
                                                    }
                                                    Text {
                                                        Layout.fillWidth: true
                                                        text: modelData.label
                                                        color: modelData.active ? Theme.statusOk : Theme.fgPrimary
                                                        font.family: Theme.fontMono
                                                        font.pixelSize: 9
                                                        elide: Text.ElideRight
                                                    }
                                                }
                                                MouseArea {
                                                    id: srcItemMa
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: dash.runAudioBt(["set-source", modelData.name], 320)
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // Card 3: BLUETOOTH DEVICES
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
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
                                    spacing: 6
                                    Text {
                                        text: dash.btPowered ? "󰂯" : "󰂲"
                                        color: dash.btPowered ? Theme.accentCyan : Theme.fgMuted
                                        font.family: Theme.fontIcons
                                        font.pixelSize: 13
                                    }
                                    Text {
                                        text: "BLUETOOTH"
                                        color: Theme.accentBrass
                                        font.family: Theme.fontDisplay
                                        font.pixelSize: 10
                                        font.letterSpacing: 1.2
                                    }
                                    Item { Layout.fillWidth: true }

                                    // Scan button
                                    Rectangle {
                                        width: 22; height: 20; radius: 4
                                        color: scanMa.containsMouse ? Theme.bgElevated : Theme.bgSurface
                                        border.color: dash.btDiscovering ? Theme.accentCyan : Theme.borderDim
                                        border.width: 1
                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰑐"
                                            color: dash.btDiscovering ? Theme.accentCyan : Theme.accentBrass
                                            font.family: Theme.fontIcons
                                            font.pixelSize: 11
                                        }
                                        MouseArea {
                                            id: scanMa
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: dash.runAudioBt(["bt-scan"], 1000)
                                        }
                                    }

                                    // Blueman manager button
                                    Rectangle {
                                        width: 22; height: 20; radius: 4
                                        color: bmMa.containsMouse ? Theme.bgElevated : Theme.bgSurface
                                        border.color: Theme.borderDim
                                        border.width: 1
                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰒓"
                                            color: Theme.fgMuted
                                            font.family: Theme.fontIcons
                                            font.pixelSize: 11
                                        }
                                        MouseArea {
                                            id: bmMa
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                Quickshell.execDetached(["blueman-manager"])
                                                dash.shown = false
                                            }
                                        }
                                    }

                                    // Power toggle pill
                                    Rectangle {
                                        width: 34; height: 20; radius: 4
                                        color: dash.btPowered ? Qt.rgba(Theme.accentCyan.r, Theme.accentCyan.g, Theme.accentCyan.b, 0.18) : Theme.bgSurface
                                        border.color: dash.btPowered ? Theme.accentCyan : Theme.borderDim
                                        border.width: 1
                                        Text {
                                            anchors.centerIn: parent
                                            text: dash.btPowered ? "ON" : "OFF"
                                            color: dash.btPowered ? Theme.accentCyan : Theme.fgMuted
                                            font.family: Theme.fontMono
                                            font.pixelSize: 9
                                            font.bold: true
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                const next = dash.btPowered ? "off" : "on"
                                                dash.btPowered = !dash.btPowered
                                                dash.runAudioBt(["bt-power", next], 700)
                                            }
                                        }
                                    }
                                }

                                Flickable {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    clip: true
                                    contentWidth: width
                                    contentHeight: btListCol.implicitHeight
                                    boundsBehavior: Flickable.StopAtBounds

                                    Column {
                                        id: btListCol
                                        width: parent.width
                                        spacing: 4

                                        Repeater {
                                            model: dash.btDevices
                                            delegate: Rectangle {
                                                required property var modelData
                                                width: btListCol.width
                                                height: 28
                                                radius: 4
                                                color: modelData.connected ? Qt.rgba(Theme.statusOk.r, Theme.statusOk.g, Theme.statusOk.b, 0.14)
                                                     : (btItemMa.containsMouse ? Theme.bgElevated : Theme.bgSurface)
                                                border.color: modelData.connected ? Theme.statusOk : Theme.borderDim
                                                border.width: 1

                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 8
                                                    anchors.rightMargin: 8
                                                    spacing: 6
                                                    Rectangle {
                                                        width: 6; height: 6; radius: 3
                                                        color: modelData.connected ? Theme.statusOk : (modelData.paired ? Theme.accentBrass : Theme.fgMuted)
                                                    }
                                                    Text {
                                                        Layout.fillWidth: true
                                                        text: modelData.name
                                                        color: modelData.connected ? Theme.fgPrimary : Theme.fgMuted
                                                        font.family: Theme.fontMono
                                                        font.pixelSize: 9
                                                        elide: Text.ElideRight
                                                    }
                                                    Text {
                                                        text: dash.btBusyMac === modelData.mac ? "…"
                                                            : (modelData.connected ? "DISC" : "CONN")
                                                        color: modelData.connected ? Theme.statusOk : Theme.accentCyan
                                                        font.family: Theme.fontMono
                                                        font.pixelSize: 8
                                                        font.bold: true
                                                    }
                                                }
                                                MouseArea {
                                                    id: btItemMa
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        dash.btBusyMac = modelData.mac
                                                        dash.runAudioBt(["bt-toggle", modelData.mac], 1800)
                                                    }
                                                }
                                            }
                                        }

                                        Text {
                                            visible: !dash.btPowered || !dash.btDevices || dash.btDevices.length === 0
                                            width: btListCol.width
                                            text: !dash.btPowered ? "Bluetooth is off" : "No devices found — tap 󰑐 to scan"
                                            color: Theme.fgMuted
                                            font.family: Theme.fontMono
                                            font.pixelSize: 9
                                        }
                                    }
                                }
                            }
                        }
                    } // end AUDIO & BT tab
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
