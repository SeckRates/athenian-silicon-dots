import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "#0D1014"

    property bool isLight: (typeof config !== "undefined" && config.stringValue && config.stringValue("Mode") === "light")
    property bool sweepActive: false
    property bool sweepToLight: true
    property real sweepProgress: 1.0
    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property string currentUser: userModel.lastUser !== "" ? userModel.lastUser : "SeckRates"
    property string errorMsg: ""
    property bool oskVisible: true
    property bool shiftOn: false
    property bool capsOn: false

    function typeKey(ch) {
        passwordInput.text += ch
        if (root.shiftOn) root.shiftOn = false
        passwordInput.forceActiveFocus()
    }

    function backspaceKey() {
        if (passwordInput.text.length > 0) {
            passwordInput.text = passwordInput.text.slice(0, -1)
        }
        passwordInput.forceActiveFocus()
    }

    Component.onCompleted: {
        // Always prioritize Hyprland as the default session on every boot (even if last login was GNOME)
        var count = sessionModel.rowCount()
        var fallbackIdx = -1
        for (var i = 0; i < count; i++) {
            var label = String(sessionModel.data(sessionModel.index(i, 0), Qt.DisplayRole) || "").trim()
            var lower = label.toLowerCase()
            if (lower === "hyprland") {
                root.sessionIndex = i
                fallbackIdx = -1
                break
            }
            if (lower.indexOf("hyprland") !== -1) {
                if (lower.indexOf("uwsm") === -1) {
                    root.sessionIndex = i
                    fallbackIdx = -1
                    break
                } else if (fallbackIdx === -1) {
                    fallbackIdx = i
                }
            }
        }
        if (fallbackIdx !== -1) {
            root.sessionIndex = fallbackIdx
        }
        passwordInput.forceActiveFocus()
    }

    readonly property color bgCanvas: isLight ? "#F3EFE6" : "#0D1014"
    readonly property color bgSurface: isLight ? "#E7E0D2" : "#151A22"
    readonly property color bgElevated: isLight ? "#DCD3C1" : "#1C232E"
    readonly property color borderDim: isLight ? "#C9BEA8" : "#232A36"
    readonly property color fgPrimary: isLight ? "#1B222C" : "#E8E6E1"
    readonly property color fgMuted: isLight ? "#5A6472" : "#7B8494"
    readonly property color accentCyan: isLight ? "#1B7F91" : "#4FB3C4"
    readonly property color accentBrass: isLight ? "#9A7432" : "#C8A464"
    readonly property color statusErr: isLight ? "#B84242" : "#D16969"

    Connections {
        target: sddm
        function onLoginFailed() {
            root.errorMsg = "Authentication failed"
            passwordInput.text = ""
            passwordInput.forceActiveFocus()
        }
        function onLoginSucceeded() {
            root.errorMsg = ""
        }
    }

    Image {
        anchors.fill: parent
        source: root.isLight ? "assets/colonnade_wallpaper_light.jpg" : "assets/colonnade_wallpaper.png"
        fillMode: Image.PreserveAspectCrop
    }

    Rectangle {
        anchors.fill: parent
        color: root.isLight ? "#F4EFE6" : "#0D1014"
        opacity: root.isLight ? 0.14 : 0.22
    }

    // ── Top Bar ──────────────────────────────────────────────────────────────
    Rectangle {
        id: topBar
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 40
        color: root.isLight ? "#E8F3EFE6" : "#E0151A22"
        border.color: root.borderDim
        border.width: 1

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 20
            anchors.rightMargin: 20
            spacing: 16

            Rectangle {
                Layout.preferredHeight: 28
                Layout.preferredWidth: leftRow.implicitWidth + 24
                radius: 4
                color: root.bgCanvas
                border.color: root.accentBrass
                border.width: 1

                Row {
                    id: leftRow
                    anchors.centerIn: parent
                    spacing: 8

                    Image {
                        source: root.isLight ? "assets/arch_silicon_logo_light.png" : "assets/arch_silicon_logo.png"
                        width: 18
                        height: 18
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: "ARCH LINUX  •  ATHENIAN SILICON"
                        color: root.fgPrimary
                        font.family: "Cinzel"
                        font.pixelSize: 11
                        font.letterSpacing: 1.4
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }

            Item { Layout.fillWidth: true }

            // Live Light / Dark Mode toggle pill on login screen
            Rectangle {
                Layout.preferredHeight: 28
                Layout.preferredWidth: modeText.implicitWidth + 24
                radius: 4
                color: modeMouse.containsMouse ? root.bgElevated : root.bgCanvas
                border.color: modeMouse.containsMouse ? root.accentCyan : root.accentBrass
                border.width: 1

                Text {
                    id: modeText
                    anchors.centerIn: parent
                    text: root.isLight ? "󰖙  LIGHT" : "󰖔  DARK"
                    color: root.accentBrass
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 10
                    font.bold: true
                }

                MouseArea {
                    id: modeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.sweepToLight = !root.isLight
                        root.sweepProgress = 1.0
                        root.sweepActive = true
                        sddmSweepFlipTimer.restart()
                        sddmSweepAnim.restart()
                    }
                }
            }

            Rectangle {
                Layout.preferredHeight: 28
                Layout.preferredWidth: Math.max(210, sessionText.implicitWidth + 36)
                radius: 4
                color: root.bgCanvas
                border.color: root.borderDim
                border.width: 1

                Text {
                    id: sessionText
                    anchors.centerIn: parent
                    text: {
                        if (sessionModel.rowCount() === 0) return "Hyprland (Wayland)"
                        return sessionModel.data(sessionModel.index(root.sessionIndex, 0), Qt.DisplayRole) + "  ▾"
                    }
                    color: root.fgPrimary
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 11
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (sessionModel.rowCount() > 0) {
                            root.sessionIndex = (root.sessionIndex + 1) % sessionModel.rowCount()
                        }
                    }
                }
            }

            Text {
                id: topClock
                text: Qt.formatDateTime(new Date(), "HH:mm  •  ddd dd MMM").toUpperCase()
                color: root.fgMuted
                font.family: "JetBrainsMono Nerd Font Propo"
                font.pixelSize: 11
            }
        }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: {
            var now = new Date()
            topClock.text = Qt.formatDateTime(now, "HH:mm  •  ddd dd MMM").toUpperCase()
            mainClock.text = Qt.formatDateTime(now, "HH:mm")
            dateLabel.text = Qt.formatDateTime(now, "dddd, dd MMMM").toUpperCase()
        }
    }

    // ── Central Carved Marble Temple Archway (570x760) ───────────────────────
    Item {
        id: archway
        width: 570
        height: 760
        anchors.centerIn: parent
        anchors.verticalCenterOffset: 8

        // Subtle sanctuary backing behind the carved marble opening
        Rectangle {
            x: parent.width * 0.175
            y: parent.height * 0.195
            width: parent.width * 0.65
            height: parent.height * 0.68
            radius: width * 0.44
            color: root.isLight ? "#F2F4EFE6" : "#E80D1014"
            clip: true
            z: 1

            Image {
                source: "assets/svg/astrolabe_watermark.svg"
                width: 320
                height: 320
                anchors.centerIn: parent
                opacity: root.isLight ? 0.06 : 0.09
            }
        }

        // Carved Marble Ionic Temple Archway PNG Cutout
        Image {
            anchors.fill: parent
            source: "assets/temple_arch_frame.png"
            fillMode: Image.PreserveAspectFit
            smooth: true
            z: 2
        }

        // Engraved SeckRates label locked inside exact marble base plaque (y=0.895..0.938)
        Item {
            x: parent.width * 0.36
            y: parent.height * 0.895
            width: parent.width * 0.28
            height: parent.height * 0.043
            z: 4

            Text {
                anchors.centerIn: parent
                width: parent.width - 8
                horizontalAlignment: Text.AlignHCenter
                text: "SeckRates"
                color: "#3A2C16"
                font.family: "Cinzel"
                font.pixelSize: 12
                font.bold: true
                font.letterSpacing: 1.0
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 8
            }
        }

        // Interior Sanctuary Widgets
        ColumnLayout {
            anchors.fill: parent
            anchors.leftMargin: parent.width * 0.22
            anchors.rightMargin: parent.width * 0.22
            anchors.topMargin: parent.height * 0.265
            anchors.bottomMargin: parent.height * 0.17
            spacing: 10
            z: 3

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "ATHENIAN ARCH  •  SECKRATES"
                color: root.accentBrass
                font.family: "Cinzel"
                font.pixelSize: 10
                font.letterSpacing: 1.3
            }

            Text {
                id: mainClock
                Layout.alignment: Qt.AlignHCenter
                text: Qt.formatDateTime(new Date(), "HH:mm")
                color: root.fgPrimary
                font.family: "Cinzel"
                font.pixelSize: 60
            }

            Text {
                id: dateLabel
                Layout.alignment: Qt.AlignHCenter
                text: Qt.formatDateTime(new Date(), "dddd, dd MMMM").toUpperCase()
                color: root.fgPrimary
                font.family: "Cinzel"
                font.pixelSize: 12
                font.letterSpacing: 1.8
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "Pagadian UTC+8"
                color: root.fgMuted
                font.family: "EB Garamond"
                font.italic: true
                font.pixelSize: 12
            }

            Item {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 106
                Layout.preferredHeight: 106

                Image {
                    anchors.fill: parent
                    source: root.isLight ? "assets/sr_logo_dark.png" : "assets/sr_medallion.png"
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                }

                Rectangle {
                    width: 15
                    height: 15
                    radius: 8
                    color: root.accentCyan
                    border.color: root.bgCanvas
                    border.width: 2
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.rightMargin: 6
                    anchors.bottomMargin: 6
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: root.currentUser
                color: root.fgPrimary
                font.family: "EB Garamond"
                font.pixelSize: 22
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "software engineer // sysadmin"
                color: root.fgMuted
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 10
            }

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 286
                Layout.preferredHeight: 44
                radius: 6
                color: root.bgSurface
                border.color: root.errorMsg !== "" ? root.statusErr : root.accentCyan
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 8
                    spacing: 8

                    Text {
                        text: "󰌾"
                        color: root.accentBrass
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 13
                    }

                    TextField {
                        id: passwordInput
                        Layout.fillWidth: true
                        echoMode: TextInput.Password
                        color: root.fgPrimary
                        placeholderText: "Enter passphrase..."
                        placeholderTextColor: root.fgMuted
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                        background: Item {}
                        focus: true
                        onAccepted: sddm.login(root.currentUser, passwordInput.text, root.sessionIndex)
                    }

                    Rectangle {
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
                        radius: 4
                        color: root.oskVisible ? root.accentCyan : root.bgElevated
                        border.color: root.oskVisible ? root.accentCyan : root.borderDim
                        border.width: 1
                        Text {
                            anchors.centerIn: parent
                            text: "󰌌"
                            color: root.oskVisible ? root.bgCanvas : root.accentBrass
                            font.family: "JetBrainsMono Nerd Font Propo"
                            font.pixelSize: 13
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.oskVisible = !root.oskVisible
                                passwordInput.forceActiveFocus()
                            }
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
                        radius: 4
                        color: root.bgElevated
                        border.color: root.borderDim
                        border.width: 1
                        Text {
                            anchors.centerIn: parent
                            text: "↵"
                            color: root.accentCyan
                            font.pixelSize: 13
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: sddm.login(root.currentUser, passwordInput.text, root.sessionIndex)
                        }
                    }
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: root.errorMsg !== "" ? root.errorMsg : "session: " + (sessionModel.rowCount() > 0 ? sessionModel.data(sessionModel.index(root.sessionIndex, 0), Qt.DisplayRole) : "Hyprland (Wayland)")
                color: root.errorMsg !== "" ? root.statusErr : root.fgMuted
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 9
            }

            Item { Layout.fillHeight: true }
        }
    }

    // ── Bottom APPLICATIONS / Power Dock / CORE SYSTEM ─────────────────────
    Rectangle {
        width: 220
        height: 42
        radius: 4
        color: root.isLight ? "#EFF3EFE6" : "#EB151A22"
        border.color: root.accentBrass
        border.width: 1
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.leftMargin: 42
        anchors.bottomMargin: 28
        Text {
            anchors.centerIn: parent
            text: "APPLICATIONS"
            color: root.fgPrimary
            font.family: "Cinzel"
            font.pixelSize: 13
            font.letterSpacing: 3
        }
    }

    Rectangle {
        width: 260
        height: 46
        radius: 8
        color: root.isLight ? "#F5F3EFE6" : "#F2151A22"
        border.color: root.accentBrass
        border.width: 1
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 26

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            spacing: 12

            Repeater {
                model: [
                    { label: "󰒲", tip: "Sleep", act: "suspend", col: root.isLight ? "#1B222C" : "#E8E6E1" },
                    { label: "󰜉", tip: "Reboot", act: "reboot", col: root.isLight ? "#1B222C" : "#E8E6E1" },
                    { label: "⏻", tip: "Power Off", act: "poweroff", col: root.isLight ? "#B84242" : "#D16969" }
                ]
                delegate: Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 32
                    radius: 16
                    color: pwrArea.containsMouse ? root.bgElevated : root.bgCanvas
                    border.color: pwrArea.containsMouse ? root.accentCyan : root.borderDim
                    border.width: 1

                    Text {
                        anchors.centerIn: parent
                        text: modelData.label + " " + modelData.tip
                        color: modelData.col
                        font.family: "JetBrainsMono Nerd Font Propo"
                        font.pixelSize: 10
                    }
                    MouseArea {
                        id: pwrArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (modelData.act === "suspend") sddm.suspend()
                            else if (modelData.act === "reboot") sddm.reboot()
                            else sddm.powerOff()
                        }
                    }
                }
            }
        }
    }

    Rectangle {
        width: 220
        height: 42
        radius: 4
        color: root.isLight ? "#EFF3EFE6" : "#EB151A22"
        border.color: root.accentBrass
        border.width: 1
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: 42
        anchors.bottomMargin: 28
        Text {
            anchors.centerIn: parent
            text: "CORE SYSTEM"
            color: root.fgPrimary
            font.family: "Cinzel"
            font.pixelSize: 13
            font.letterSpacing: 3
        }
    }

    // ── Athenian Silicon On-Screen Keyboard (Boot Login Fallback) ────────────
    Rectangle {
        id: oskPanel
        visible: root.oskVisible
        z: 20
        width: 780
        height: 236
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 22
        radius: 10
        color: root.isLight ? "#F5F3EFE6" : "#F2151A22"
        border.color: root.accentBrass
        border.width: 2

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 6

            // Row 1: Number & Symbol Row + Backspace
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 5

                Repeater {
                    model: [
                        { n: "`", s: "~" }, { n: "1", s: "!" }, { n: "2", s: "@" },
                        { n: "3", s: "#" }, { n: "4", s: "$" }, { n: "5", s: "%" },
                        { n: "6", s: "^" }, { n: "7", s: "&" }, { n: "8", s: "*" },
                        { n: "9", s: "(" }, { n: "0", s: ")" }, { n: "-", s: "_" },
                        { n: "=", s: "+" }
                    ]
                    delegate: Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 5
                        color: k1Area.pressed ? root.accentCyan : (k1Area.containsMouse ? root.bgElevated : root.bgCanvas)
                        border.color: k1Area.containsMouse ? root.accentCyan : root.borderDim
                        border.width: 1
                        Text {
                            anchors.centerIn: parent
                            text: root.shiftOn ? modelData.s : modelData.n
                            color: k1Area.pressed ? root.bgCanvas : root.fgPrimary
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 13
                            font.bold: true
                        }
                        MouseArea {
                            id: k1Area
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.typeKey(root.shiftOn ? modelData.s : modelData.n)
                        }
                    }
                }

                Rectangle {
                    Layout.preferredWidth: 74
                    Layout.fillHeight: true
                    radius: 5
                    color: bsArea.pressed ? root.accentBrass : (bsArea.containsMouse ? root.bgElevated : root.bgCanvas)
                    border.color: bsArea.containsMouse ? root.accentBrass : root.borderDim
                    border.width: 1
                    Text {
                        anchors.centerIn: parent
                        text: "⌫"
                        color: bsArea.pressed ? root.bgCanvas : root.accentBrass
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 15
                        font.bold: true
                    }
                    MouseArea {
                        id: bsArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.backspaceKey()
                    }
                }
            }

            // Row 2: QWERTY Top Row
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 5

                Repeater {
                    model: [
                        { n: "q", s: "Q", letter: true }, { n: "w", s: "W", letter: true },
                        { n: "e", s: "E", letter: true }, { n: "r", s: "R", letter: true },
                        { n: "t", s: "T", letter: true }, { n: "y", s: "Y", letter: true },
                        { n: "u", s: "U", letter: true }, { n: "i", s: "I", letter: true },
                        { n: "o", s: "O", letter: true }, { n: "p", s: "P", letter: true },
                        { n: "[", s: "{", letter: false }, { n: "]", s: "}", letter: false },
                        { n: "\\", s: "|", letter: false }
                    ]
                    delegate: Rectangle {
                        readonly property bool up: modelData.letter ? (root.shiftOn !== root.capsOn) : root.shiftOn
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 5
                        color: k2Area.pressed ? root.accentCyan : (k2Area.containsMouse ? root.bgElevated : root.bgCanvas)
                        border.color: k2Area.containsMouse ? root.accentCyan : root.borderDim
                        border.width: 1
                        Text {
                            anchors.centerIn: parent
                            text: parent.up ? modelData.s : modelData.n
                            color: k2Area.pressed ? root.bgCanvas : root.fgPrimary
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 13
                            font.bold: true
                        }
                        MouseArea {
                            id: k2Area
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.typeKey(parent.up ? modelData.s : modelData.n)
                        }
                    }
                }
            }

            // Row 3: Caps + ASDF Row + Enter
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 5

                Rectangle {
                    Layout.preferredWidth: 74
                    Layout.fillHeight: true
                    radius: 5
                    color: root.capsOn ? root.accentBrass : (capsArea.containsMouse ? root.bgElevated : root.bgCanvas)
                    border.color: root.capsOn ? root.accentBrass : root.borderDim
                    border.width: 1
                    Text {
                        anchors.centerIn: parent
                        text: "Caps"
                        color: root.capsOn ? root.bgCanvas : root.accentBrass
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        font.bold: true
                    }
                    MouseArea {
                        id: capsArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.capsOn = !root.capsOn
                            passwordInput.forceActiveFocus()
                        }
                    }
                }

                Repeater {
                    model: [
                        { n: "a", s: "A", letter: true }, { n: "s", s: "S", letter: true },
                        { n: "d", s: "D", letter: true }, { n: "f", s: "F", letter: true },
                        { n: "g", s: "G", letter: true }, { n: "h", s: "H", letter: true },
                        { n: "j", s: "J", letter: true }, { n: "k", s: "K", letter: true },
                        { n: "l", s: "L", letter: true },
                        { n: ";", s: ":", letter: false }, { n: "'", s: "\"", letter: false }
                    ]
                    delegate: Rectangle {
                        readonly property bool up: modelData.letter ? (root.shiftOn !== root.capsOn) : root.shiftOn
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 5
                        color: k3Area.pressed ? root.accentCyan : (k3Area.containsMouse ? root.bgElevated : root.bgCanvas)
                        border.color: k3Area.containsMouse ? root.accentCyan : root.borderDim
                        border.width: 1
                        Text {
                            anchors.centerIn: parent
                            text: parent.up ? modelData.s : modelData.n
                            color: k3Area.pressed ? root.bgCanvas : root.fgPrimary
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 13
                            font.bold: true
                        }
                        MouseArea {
                            id: k3Area
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.typeKey(parent.up ? modelData.s : modelData.n)
                        }
                    }
                }

                Rectangle {
                    Layout.preferredWidth: 96
                    Layout.fillHeight: true
                    radius: 5
                    color: entArea.pressed ? root.accentCyan : (entArea.containsMouse ? root.bgElevated : "#143038")
                    border.color: root.accentCyan
                    border.width: 1
                    Text {
                        anchors.centerIn: parent
                        text: "Enter ↵"
                        color: entArea.pressed ? root.bgCanvas : root.accentCyan
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                        font.bold: true
                    }
                    MouseArea {
                        id: entArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: sddm.login(root.currentUser, passwordInput.text, root.sessionIndex)
                    }
                }
            }

            // Row 4: Shift + ZXCV Row + Shift
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 5

                Rectangle {
                    Layout.preferredWidth: 88
                    Layout.fillHeight: true
                    radius: 5
                    color: root.shiftOn ? root.accentCyan : (shLArea.containsMouse ? root.bgElevated : root.bgCanvas)
                    border.color: root.shiftOn ? root.accentCyan : root.borderDim
                    border.width: 1
                    Text {
                        anchors.centerIn: parent
                        text: "Shift"
                        color: root.shiftOn ? root.bgCanvas : root.accentBrass
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        font.bold: true
                    }
                    MouseArea {
                        id: shLArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.shiftOn = !root.shiftOn
                            passwordInput.forceActiveFocus()
                        }
                    }
                }

                Repeater {
                    model: [
                        { n: "z", s: "Z", letter: true }, { n: "x", s: "X", letter: true },
                        { n: "c", s: "C", letter: true }, { n: "v", s: "V", letter: true },
                        { n: "b", s: "B", letter: true }, { n: "n", s: "N", letter: true },
                        { n: "m", s: "M", letter: true },
                        { n: ",", s: "<", letter: false }, { n: ".", s: ">", letter: false },
                        { n: "/", s: "?", letter: false }
                    ]
                    delegate: Rectangle {
                        readonly property bool up: modelData.letter ? (root.shiftOn !== root.capsOn) : root.shiftOn
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 5
                        color: k4Area.pressed ? root.accentCyan : (k4Area.containsMouse ? root.bgElevated : root.bgCanvas)
                        border.color: k4Area.containsMouse ? root.accentCyan : root.borderDim
                        border.width: 1
                        Text {
                            anchors.centerIn: parent
                            text: parent.up ? modelData.s : modelData.n
                            color: k4Area.pressed ? root.bgCanvas : root.fgPrimary
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 13
                            font.bold: true
                        }
                        MouseArea {
                            id: k4Area
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.typeKey(parent.up ? modelData.s : modelData.n)
                        }
                    }
                }

                Rectangle {
                    Layout.preferredWidth: 88
                    Layout.fillHeight: true
                    radius: 5
                    color: root.shiftOn ? root.accentCyan : (shRArea.containsMouse ? root.bgElevated : root.bgCanvas)
                    border.color: root.shiftOn ? root.accentCyan : root.borderDim
                    border.width: 1
                    Text {
                        anchors.centerIn: parent
                        text: "Shift"
                        color: root.shiftOn ? root.bgCanvas : root.accentBrass
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        font.bold: true
                    }
                    MouseArea {
                        id: shRArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.shiftOn = !root.shiftOn
                            passwordInput.forceActiveFocus()
                        }
                    }
                }
            }

            // Row 5: Clear + Space + Hide
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 5

                Rectangle {
                    Layout.preferredWidth: 110
                    Layout.fillHeight: true
                    radius: 5
                    color: clrArea.pressed ? root.statusErr : (clrArea.containsMouse ? root.bgElevated : root.bgCanvas)
                    border.color: clrArea.containsMouse ? root.statusErr : root.borderDim
                    border.width: 1
                    Text {
                        anchors.centerIn: parent
                        text: "Clear"
                        color: clrArea.pressed ? root.bgCanvas : root.statusErr
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        font.bold: true
                    }
                    MouseArea {
                        id: clrArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            passwordInput.text = ""
                            passwordInput.forceActiveFocus()
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 5
                    color: spArea.pressed ? root.accentCyan : (spArea.containsMouse ? root.bgElevated : root.bgCanvas)
                    border.color: spArea.containsMouse ? root.accentCyan : root.borderDim
                    border.width: 1
                    Text {
                        anchors.centerIn: parent
                        text: "Space"
                        color: spArea.pressed ? root.bgCanvas : root.fgMuted
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        font.letterSpacing: 1.5
                    }
                    MouseArea {
                        id: spArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.typeKey(" ")
                    }
                }

                Rectangle {
                    Layout.preferredWidth: 110
                    Layout.fillHeight: true
                    radius: 5
                    color: hideArea.containsMouse ? root.bgElevated : root.bgCanvas
                    border.color: hideArea.containsMouse ? root.accentBrass : root.borderDim
                    border.width: 1
                    Text {
                        anchors.centerIn: parent
                        text: "Hide ✕"
                        color: root.accentBrass
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        font.bold: true
                    }
                    MouseArea {
                        id: hideArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.oskVisible = false
                            passwordInput.forceActiveFocus()
                        }
                    }
                }
            }
        }
    }

    // ── Right-to-Left Dawn / Dusk Horizon Sweep Curtain ────────────────────
    Timer {
        id: sddmSweepFlipTimer
        interval: 300
        repeat: false
        onTriggered: root.isLight = root.sweepToLight
    }

    NumberAnimation {
        id: sddmSweepAnim
        target: root
        property: "sweepProgress"
        from: 1.0
        to: 0.0
        duration: 680
        easing.type: Easing.InOutCubic
        onFinished: root.sweepActive = false
    }

    Item {
        visible: root.sweepActive
        anchors.fill: parent
        z: 50
        readonly property real waveX: -200 + root.sweepProgress * (parent.width + 400)

        Rectangle {
            x: parent.waveX - 180
            y: 0
            width: 360
            height: parent.height

            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.00; color: "transparent" }
                GradientStop {
                    position: 0.30
                    color: root.sweepToLight ? Qt.rgba(255/255, 206/255, 115/255, 0.55) : Qt.rgba(18/255, 28/255, 42/255, 0.65)
                }
                GradientStop {
                    position: 0.50
                    color: root.sweepToLight ? Qt.rgba(255/255, 244/255, 214/255, 0.90) : Qt.rgba(143/255, 240/255, 255/255, 0.78)
                }
                GradientStop {
                    position: 0.72
                    color: root.sweepToLight ? Qt.rgba(243/255, 239/255, 230/255, 0.45) : Qt.rgba(13/255, 16/255, 20/255, 0.52)
                }
                GradientStop { position: 1.00; color: "transparent" }
            }
        }

        Rectangle {
            x: parent.waveX - 1
            y: 0
            width: 2
            height: parent.height
            color: root.sweepToLight ? "#FFE4A0" : "#8FF0FF"
            opacity: 0.92
        }
    }
}
