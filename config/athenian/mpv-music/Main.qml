import QtQuick
import QtQuick.Layouts
import QtQuick.Effects

Window {
    id: win
    width: 1220
    height: 780
    minimumWidth: 920
    minimumHeight: 620
    visible: true
    color: theme.bgCanvas
    title: player.currentTitle !== ""
        ? (player.currentTitle + " — " + player.currentArtist + " • Athenian Music")
        : "Athenian Music — MPV"

    // ── Athenian Silicon Live Dark / Light Tokens ────────────────────────────
    QtObject {
        id: theme
        readonly property bool isLight: player.isLight

        readonly property color bgCanvas: isLight ? "#F3EFE6" : "#0D1014"
        readonly property color bgSurface: isLight ? "#E7E0D2" : "#151A22"
        readonly property color bgSurfaceAlpha: isLight ? Qt.rgba(231/255, 224/255, 210/255, 0.90) : Qt.rgba(21/255, 26/255, 34/255, 0.90)
        readonly property color bgCard: isLight ? Qt.rgba(246/255, 242/255, 233/255, 0.88) : Qt.rgba(21/255, 26/255, 34/255, 0.82)
        readonly property color bgElevated: isLight ? "#DCD3C1" : "#1C232E"
        readonly property color bgInput: isLight ? "#EDE7DA" : "#0E1218"
        readonly property color borderDim: isLight ? "#C9BEA8" : "#232A36"
        readonly property color fgPrimary: isLight ? "#1B222C" : "#E8E6E1"
        readonly property color fgMuted: isLight ? "#5A6472" : "#7B8494"
        readonly property color accentCyan: isLight ? "#1B7F91" : "#4FB3C4"
        readonly property color accentCyanDim: isLight ? Qt.rgba(27/255, 127/255, 145/255, 0.16) : Qt.rgba(79/255, 179/255, 196/255, 0.16)
        readonly property color accentCyanBorder: isLight ? Qt.rgba(27/255, 127/255, 145/255, 0.45) : Qt.rgba(79/255, 179/255, 196/255, 0.45)
        readonly property color accentBrass: isLight ? "#9A7432" : "#C8A464"
        readonly property color accentBrassDim: isLight ? Qt.rgba(154/255, 116/255, 50/255, 0.48) : Qt.rgba(200/255, 164/255, 100/255, 0.45)
        readonly property color statusOk: isLight ? "#2D8653" : "#7EC699"

        readonly property string fontMono: "JetBrainsMono Nerd Font"
        readonly property string fontIcons: "JetBrainsMono Nerd Font Propo"
        readonly property string fontDisplay: "Cinzel"

        readonly property string assetsDir: "file:///home/SeckRates/.config/athenian/assets/"
        readonly property string marbleGrain: assetsDir + (isLight ? "marble_grain_light.jpg" : "marble_grain.png")
        readonly property string medallionPng: assetsDir + (isLight ? "icons-light/ytmusic.png" : "icons/ytmusic.png")
        readonly property string meanderSvg: assetsDir + "svg/meander_tile.svg"
        readonly property string astrolabeSvg: assetsDir + "svg/astrolabe_watermark.svg"
        readonly property string pcbVertSvg: assetsDir + "svg/pcb_column_traces.svg"
        readonly property string cornerSvg: assetsDir + "svg/pcb_corner_bracket.svg"
    }

    function fmtSec(sec) {
        if (!sec || sec < 0) return "0:00"
        const s = Math.floor(sec)
        const m = Math.floor(s / 60)
        const r = s % 60
        return m + ":" + (r < 10 ? "0" : "") + r
    }

    // Track whether the user manually scrolled lyrics recently
    property bool userScrolledLyrics: false
    Timer {
        id: resumeAutoScrollTimer
        interval: 3500
        repeat: false
        onTriggered: win.userScrolledLyrics = false
    }

    // Album art fallback state
    property int mainArtStage: 0 // 0=maxres, 1=mqdefault, 2=medallion
    property int nextArtStage: 0
    Connections {
        target: player
        function onTrackChanged() {
            win.mainArtStage = 0
            win.userScrolledLyrics = false
        }
        function onNextTrackChanged() {
            win.nextArtStage = 0
        }
        function onThemeChanged() {
            sweepOverlay.trigger(player.isLight)
        }
    }

    // ── Background Canvas + Marble Grain + Flanking PCB Traces ───────────────
    Rectangle {
        id: rootItem
        anchors.fill: parent
        color: theme.bgCanvas
        focus: true

        Behavior on color { ColorAnimation { duration: 220 } }

        // Global keyboard shortcuts (disabled while typing in search/filter)
        Keys.onPressed: function(event) {
            if (searchInput.activeFocus || filterInput.activeFocus) {
                if (event.key === Qt.Key_Escape) {
                    rootItem.forceActiveFocus()
                    event.accepted = true
                }
                return
            }
            if (event.key === Qt.Key_Space) {
                player.togglePlayPause()
                event.accepted = true
            } else if (event.key === Qt.Key_Right) {
                player.seekRelative(5)
                event.accepted = true
            } else if (event.key === Qt.Key_Left) {
                player.seekRelative(-5)
                event.accepted = true
            } else if (event.key === Qt.Key_Up) {
                player.setVolume(player.volume + 5)
                event.accepted = true
            } else if (event.key === Qt.Key_Down) {
                player.setVolume(player.volume - 5)
                event.accepted = true
            } else if (event.key === Qt.Key_N) {
                player.nextTrack()
                event.accepted = true
            } else if (event.key === Qt.Key_P) {
                player.prevTrack()
                event.accepted = true
            } else if (event.key === Qt.Key_M) {
                player.toggleMute()
                event.accepted = true
            } else if (event.key === Qt.Key_S) {
                player.toggleShuffle()
                event.accepted = true
            } else if (event.key === Qt.Key_R) {
                player.cycleRepeatMode()
                event.accepted = true
            }
        }

        // Subtle marble texture
        Image {
            anchors.fill: parent
            source: theme.marbleGrain
            fillMode: Image.Tile
            opacity: theme.isLight ? 0.16 : 0.08
        }

        // Flanking vertical PCB column traces
        Image {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 82
            source: theme.pcbVertSvg
            fillMode: Image.TileVertically
            opacity: theme.isLight ? 0.22 : 0.28
        }
        Image {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 82
            source: theme.pcbVertSvg
            fillMode: Image.TileVertically
            opacity: theme.isLight ? 0.22 : 0.28
            transform: Scale { xScale: -1; origin.x: 41 }
        }

        // Soft top ambient radial glow
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 280
            gradient: Gradient {
                GradientStop { position: 0.0; color: theme.isLight ? Qt.rgba(27/255, 127/255, 145/255, 0.10) : Qt.rgba(79/255, 179/255, 196/255, 0.12) }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }

        // ── Main Vertical Chrome ─────────────────────────────────────────────
        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            // ════════════════════════════════════════════════════════════════
            // TOP HEADER BAR (58px)
            // ════════════════════════════════════════════════════════════════
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 58
                color: theme.bgSurfaceAlpha

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    anchors.bottomMargin: 6
                    spacing: 12

                    // Brand medallion + title
                    Image {
                        source: theme.medallionPng
                        Layout.preferredWidth: 34
                        Layout.preferredHeight: 34
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        mipmap: true
                    }

                    Column {
                        spacing: 1
                        Text {
                            text: "ATHENIAN MUSIC"
                            color: theme.fgPrimary
                            font.family: theme.fontDisplay
                            font.pixelSize: 15
                            font.bold: true
                            font.letterSpacing: 1.4
                        }
                        Text {
                            text: player.playlistLoading
                                ? "LOADING PLAYLIST…"
                                : (player.playlistTitle.toUpperCase() + "  •  " + player.trackCount + " TRACKS")
                            color: theme.accentBrass
                            font.family: theme.fontMono
                            font.pixelSize: 10
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // Search / Playlist URL Input
                    Rectangle {
                        Layout.preferredWidth: Math.min(win.width * 0.34, 390)
                        Layout.preferredHeight: 34
                        radius: 6
                        color: theme.bgInput
                        border.color: searchInput.activeFocus ? theme.accentCyan : theme.borderDim
                        border.width: 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 8
                            spacing: 6

                            Text {
                                text: "󰍉"
                                color: searchInput.activeFocus ? theme.accentCyan : theme.fgMuted
                                font.family: theme.fontIcons
                                font.pixelSize: 14
                            }

                            TextInput {
                                id: searchInput
                                Layout.fillWidth: true
                                color: theme.fgPrimary
                                font.family: theme.fontMono
                                font.pixelSize: 11
                                clip: true
                                selectByMouse: true
                                verticalAlignment: TextInput.AlignVCenter
                                selectionColor: theme.accentCyan
                                selectedTextColor: theme.bgCanvas

                                Text {
                                    anchors.fill: parent
                                    verticalAlignment: Text.AlignVCenter
                                    visible: !searchInput.text && !searchInput.activeFocus
                                    text: "Search YouTube or paste playlist URL…"
                                    color: theme.fgMuted
                                    font.family: theme.fontMono
                                    font.pixelSize: 11
                                    elide: Text.ElideRight
                                }

                                onAccepted: {
                                    if (text.trim() !== "") {
                                        player.loadQueryOrUrl(text.trim())
                                    }
                                    rootItem.forceActiveFocus()
                                }
                            }

                            Rectangle {
                                visible: searchInput.text !== ""
                                width: 18; height: 18; radius: 9
                                color: clearSearchMa.containsMouse ? theme.bgElevated : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: "×"
                                    color: theme.fgMuted
                                    font.family: theme.fontMono
                                    font.pixelSize: 13
                                }
                                MouseArea {
                                    id: clearSearchMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: searchInput.text = ""
                                }
                            }
                        }
                    }

                    // Preset "↺ HYPE" pill
                    Rectangle {
                        Layout.preferredHeight: 32
                        Layout.preferredWidth: hypeRow.implicitWidth + 20
                        radius: 5
                        color: hypeMa.containsMouse ? theme.bgElevated : theme.bgInput
                        border.color: hypeMa.containsMouse ? theme.accentCyan : theme.accentBrassDim
                        border.width: 1

                        Row {
                            id: hypeRow
                            anchors.centerIn: parent
                            spacing: 5
                            Text {
                                text: "󰑐"
                                color: theme.accentCyan
                                font.family: theme.fontIcons
                                font.pixelSize: 13
                            }
                            Text {
                                text: "HYPE"
                                color: theme.fgPrimary
                                font.family: theme.fontDisplay
                                font.pixelSize: 11
                                font.bold: true
                                font.letterSpacing: 1.0
                            }
                        }
                        MouseArea {
                            id: hypeMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: player.loadDefaultPlaylist()
                        }
                    }

                    // Live Dark / Light toggle pill
                    Rectangle {
                        Layout.preferredHeight: 32
                        Layout.preferredWidth: modeRow.implicitWidth + 22
                        radius: 5
                        color: modeMa.containsMouse ? theme.bgElevated : theme.bgInput
                        border.color: modeMa.containsMouse ? theme.accentCyan : theme.accentBrassDim
                        border.width: 1

                        Row {
                            id: modeRow
                            anchors.centerIn: parent
                            spacing: 5
                            Text {
                                text: theme.isLight ? "󰖙" : "󰖔"
                                color: theme.accentBrass
                                font.family: theme.fontIcons
                                font.pixelSize: 13
                            }
                            Text {
                                text: theme.isLight ? "LIGHT" : "DARK"
                                color: theme.accentBrass
                                font.family: theme.fontMono
                                font.pixelSize: 11
                                font.bold: true
                            }
                        }
                        MouseArea {
                            id: modeMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: player.toggleTheme()
                        }
                    }
                }

                // Bottom Greek-key meander frieze
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 1
                    color: theme.accentBrassDim
                }
                Image {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 8
                    source: theme.meanderSvg
                    fillMode: Image.TileHorizontally
                    opacity: theme.isLight ? 0.65 : 0.58
                }
            }

            // ════════════════════════════════════════════════════════════════
            // 3-COLUMN SANCTUARY CONTENT AREA
            // ════════════════════════════════════════════════════════════════
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.margins: 14
                spacing: 14

                // ────────────────────────────────────────────────────────────
                // LEFT COLUMN (330px): Album Art, Visualizer, & What's Next
                // ────────────────────────────────────────────────────────────
                Rectangle {
                    Layout.preferredWidth: 330
                    Layout.fillHeight: true
                    radius: 10
                    color: theme.bgCard
                    border.color: theme.accentBrassDim
                    border.width: 1
                    clip: true

                    // Astrolabe watermark
                    Image {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.top
                        anchors.topMargin: 18
                        width: 290
                        height: 290
                        source: theme.astrolabeSvg
                        fillMode: Image.PreserveAspectFit
                        opacity: theme.isLight ? 0.22 : 0.16
                    }

                    // 4 PCB corner brackets
                    Image { anchors.left: parent.left; anchors.top: parent.top; anchors.margins: 6; width: 28; height: 28; source: theme.cornerSvg }
                    Image { anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 6; width: 28; height: 28; source: theme.cornerSvg; transform: Scale { xScale: -1; origin.x: 14 } }
                    Image { anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 6; width: 28; height: 28; source: theme.cornerSvg; transform: Scale { yScale: -1; origin.y: 14 } }
                    Image { anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 6; width: 28; height: 28; source: theme.cornerSvg; transform: Scale { xScale: -1; yScale: -1; origin.x: 14; origin.y: 14 } }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 18
                        spacing: 12

                        // Square Album Art with Blurred Ambient Glow
                        Item {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.preferredWidth: 256
                            Layout.preferredHeight: 256
                            Layout.topMargin: 6

                            // Hidden source for MultiEffect ambient glow
                            Image {
                                id: glowSrc
                                anchors.fill: parent
                                source: mainArt.source
                                fillMode: Image.PreserveAspectCrop
                                visible: false
                                smooth: true
                            }

                            MultiEffect {
                                anchors.fill: glowSrc
                                anchors.margins: -14
                                source: glowSrc
                                visible: win.mainArtStage < 2 && mainArt.status === Image.Ready
                                blurEnabled: true
                                blurMax: 32
                                blur: 0.85
                                opacity: theme.isLight ? 0.24 : 0.36
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: 10
                                color: theme.bgElevated
                                border.color: theme.accentBrass
                                border.width: 2
                                clip: true

                                Image {
                                    id: mainArt
                                    anchors.fill: parent
                                    anchors.margins: 2
                                    source: win.mainArtStage === 0 && player.currentThumbMax !== ""
                                        ? player.currentThumbMax
                                        : (win.mainArtStage <= 1 && player.currentThumbFallback !== ""
                                            ? player.currentThumbFallback
                                            : theme.medallionPng)
                                    fillMode: win.mainArtStage < 2 && player.currentThumbFallback !== ""
                                        ? Image.PreserveAspectCrop
                                        : Image.PreserveAspectFit
                                    smooth: true
                                    mipmap: true
                                    onStatusChanged: {
                                        if (status === Image.Error && win.mainArtStage < 2) {
                                            win.mainArtStage += 1
                                        }
                                    }
                                }
                            }
                        }

                        // 18-Bar Animated Cyan / Brass Visualizer
                        Item {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.preferredWidth: 244
                            Layout.preferredHeight: 34

                            property var barLevels: [
                                0.18, 0.32, 0.50, 0.42, 0.68, 0.54,
                                0.82, 0.60, 0.90, 0.72, 0.58, 0.78,
                                0.48, 0.64, 0.38, 0.52, 0.28, 0.20
                            ]
                            id: viz

                            Timer {
                                interval: 110
                                running: player.playing && !player.buffering
                                repeat: true
                                onTriggered: {
                                    const next = []
                                    for (let i = 0; i < 18; i++) {
                                        const centerBias = 1.0 - Math.abs(i - 8.5) / 11.0
                                        const target = 0.18 + Math.random() * 0.82 * Math.max(0.35, centerBias)
                                        const prev = viz.barLevels[i]
                                        next.push(prev * 0.42 + target * 0.58)
                                    }
                                    viz.barLevels = next
                                }
                            }

                            Row {
                                anchors.centerIn: parent
                                spacing: 5
                                height: parent.height
                                Repeater {
                                    model: 18
                                    Rectangle {
                                        required property int index
                                        width: 8
                                        height: Math.max(4, parent.height * (
                                            player.playing && !player.buffering
                                                ? viz.barLevels[index]
                                                : (0.14 + (index % 3) * 0.05)
                                        ))
                                        radius: 3
                                        anchors.verticalCenter: parent.verticalCenter
                                        color: (index % 4 === 0) ? theme.accentBrass : theme.accentCyan
                                        opacity: player.playing ? 0.90 : 0.35

                                        Behavior on height {
                                            NumberAnimation { duration: 105; easing.type: Easing.OutQuad }
                                        }
                                    }
                                }
                            }
                        }

                        // Title & Artist
                        Column {
                            Layout.fillWidth: true
                            spacing: 4

                            Text {
                                width: parent.width
                                text: player.currentTitle !== "" ? player.currentTitle : "Awaiting Stream…"
                                color: theme.fgPrimary
                                font.family: theme.fontDisplay
                                font.pixelSize: 17
                                font.bold: true
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.Wrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                            }
                            Text {
                                width: parent.width
                                text: player.currentArtist !== "" ? player.currentArtist : "Athenian MPV Engine"
                                color: theme.accentBrass
                                font.family: theme.fontMono
                                font.pixelSize: 12
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                            }
                        }

                        // Track badge pill
                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            height: 22
                            width: badgeTxt.implicitWidth + 18
                            radius: 11
                            color: theme.accentCyanDim
                            border.color: theme.accentCyanBorder
                            border.width: 1
                            Text {
                                id: badgeTxt
                                anchors.centerIn: parent
                                text: player.currentIndex >= 0
                                    ? ("TRACK " + (player.currentIndex + 1) + " / " + player.trackCount + "  •  MPV STREAM")
                                    : "MPV IDLE"
                                color: theme.accentCyan
                                font.family: theme.fontMono
                                font.pixelSize: 9
                                font.bold: true
                            }
                        }

                        Item { Layout.fillHeight: true }

                        // "WHAT'S NEXT" Interactive Preview Card
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 82
                            radius: 8
                            color: nextCardMa.containsMouse ? theme.bgElevated : theme.bgInput
                            border.color: nextCardMa.containsMouse ? theme.accentCyan : theme.borderDim
                            border.width: 1

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 6

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: "UP NEXT"
                                        color: theme.accentBrass
                                        font.family: theme.fontDisplay
                                        font.pixelSize: 10
                                        font.bold: true
                                        font.letterSpacing: 1.4
                                    }
                                    Item { Layout.fillWidth: true }
                                    Text {
                                        text: player.nextTrackDuration
                                        color: theme.fgMuted
                                        font.family: theme.fontMono
                                        font.pixelSize: 10
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 10

                                    Rectangle {
                                        width: 42
                                        height: 42
                                        radius: 5
                                        color: theme.bgElevated
                                        border.color: theme.borderDim
                                        border.width: 1
                                        clip: true

                                        Image {
                                            anchors.fill: parent
                                            source: win.nextArtStage === 0 && player.nextTrackThumb !== ""
                                                ? player.nextTrackThumb
                                                : (win.nextArtStage <= 1 && player.nextTrackFallback !== ""
                                                    ? player.nextTrackFallback
                                                    : theme.medallionPng)
                                            fillMode: Image.PreserveAspectCrop
                                            smooth: true
                                            onStatusChanged: {
                                                if (status === Image.Error && win.nextArtStage < 2) {
                                                    win.nextArtStage += 1
                                                }
                                            }
                                        }
                                    }

                                    Column {
                                        Layout.fillWidth: true
                                        spacing: 2
                                        Text {
                                            width: parent.width
                                            text: player.nextTrackTitle
                                            color: theme.fgPrimary
                                            font.family: theme.fontMono
                                            font.pixelSize: 11
                                            font.bold: true
                                            elide: Text.ElideRight
                                        }
                                        Text {
                                            width: parent.width
                                            text: player.nextTrackArtist
                                            color: theme.fgMuted
                                            font.family: theme.fontMono
                                            font.pixelSize: 10
                                            elide: Text.ElideRight
                                        }
                                    }

                                    Text {
                                        text: "󰒭"
                                        color: nextCardMa.containsMouse ? theme.accentCyan : theme.fgMuted
                                        font.family: theme.fontIcons
                                        font.pixelSize: 16
                                    }
                                }
                            }

                            MouseArea {
                                id: nextCardMa
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: player.nextTrack()
                            }
                        }
                    }
                }

                // ────────────────────────────────────────────────────────────
                // CENTER COLUMN (fillWidth): Time-Synced Scrolling Lyrics
                // ────────────────────────────────────────────────────────────
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 10
                    color: theme.bgCard
                    border.color: theme.accentBrassDim
                    border.width: 1
                    clip: true

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 10

                        // Lyrics Header Bar
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            Text {
                                text: "LYRICS"
                                color: theme.fgPrimary
                                font.family: theme.fontDisplay
                                font.pixelSize: 14
                                font.bold: true
                                font.letterSpacing: 1.8
                            }

                            Rectangle {
                                height: 22
                                width: lyrStatusTxt.implicitWidth + 16
                                radius: 11
                                color: player.lyricsSynced ? theme.accentCyanDim : theme.bgInput
                                border.color: player.lyricsSynced ? theme.accentCyanBorder : theme.borderDim
                                border.width: 1
                                Text {
                                    id: lyrStatusTxt
                                    anchors.centerIn: parent
                                    text: player.lyricsStatus
                                    color: player.lyricsSynced ? theme.accentCyan : theme.fgMuted
                                    font.family: theme.fontMono
                                    font.pixelSize: 9
                                    font.bold: true
                                }
                            }

                            Item { Layout.fillWidth: true }

                            // Return-to-sync button shown if user scrolled manually
                            Rectangle {
                                visible: win.userScrolledLyrics && player.lyricsSynced
                                height: 24
                                width: syncBtnTxt.implicitWidth + 14
                                radius: 4
                                color: theme.accentCyanDim
                                border.color: theme.accentCyan
                                border.width: 1
                                Text {
                                    id: syncBtnTxt
                                    anchors.centerIn: parent
                                    text: "SYNC"
                                    color: theme.accentCyan
                                    font.family: theme.fontMono
                                    font.pixelSize: 9
                                    font.bold: true
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        win.userScrolledLyrics = false
                                        lyricsView.scrollToActive()
                                    }
                                }
                            }

                            // Refresh Lyrics button
                            Rectangle {
                                width: 28
                                height: 26
                                radius: 5
                                color: refMa.containsMouse ? theme.bgElevated : theme.bgInput
                                border.color: refMa.containsMouse ? theme.accentCyan : theme.borderDim
                                border.width: 1
                                Text {
                                    anchors.centerIn: parent
                                    text: "󰑐"
                                    color: theme.accentBrass
                                    font.family: theme.fontIcons
                                    font.pixelSize: 14
                                }
                                MouseArea {
                                    id: refMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: player.refreshLyrics()
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            height: 1
                            color: theme.borderDim
                        }

                        // Lyrics Scroll Area
                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            // Empty / Loading State
                            Column {
                                anchors.centerIn: parent
                                spacing: 12
                                visible: lyricsView.count === 0

                                Image {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    source: theme.astrolabeSvg
                                    width: 110
                                    height: 110
                                    opacity: theme.isLight ? 0.36 : 0.28
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: player.lyricsStatus === "LOADING…"
                                        ? "Searching synced lyrics…"
                                        : (player.currentIndex < 0
                                            ? "Streaming audio via MPV…"
                                            : "Instrumental or no synced lyrics found")
                                    color: theme.fgMuted
                                    font.family: theme.fontDisplay
                                    font.pixelSize: 14
                                    font.letterSpacing: 0.8
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    visible: player.statusMessage !== ""
                                    text: player.statusMessage
                                    color: theme.accentBrass
                                    font.family: theme.fontMono
                                    font.pixelSize: 11
                                }
                            }

                            ListView {
                                id: lyricsView
                                anchors.fill: parent
                                clip: true
                                visible: count > 0
                                model: lyricsModel
                                spacing: 10
                                boundsBehavior: Flickable.StopAtBounds

                                header: Item { width: lyricsView.width; height: Math.max(40, lyricsView.height * 0.38) }
                                footer: Item { width: lyricsView.width; height: Math.max(40, lyricsView.height * 0.38) }

                                function scrollToActive() {
                                    if (!player.lyricsSynced || player.currentLyricIndex < 0 || win.userScrolledLyrics) {
                                        return
                                    }
                                    lyricsView.positionViewAtIndex(player.currentLyricIndex, ListView.Center)
                                    const targetY = lyricsView.contentY
                                    if (Math.abs(targetY - prevContentY) > 1) {
                                        lyricsScrollAnim.stop()
                                        lyricsScrollAnim.from = prevContentY
                                        lyricsScrollAnim.to = targetY
                                        lyricsScrollAnim.start()
                                    }
                                }

                                property real prevContentY: 0
                                NumberAnimation {
                                    id: lyricsScrollAnim
                                    target: lyricsView
                                    property: "contentY"
                                    duration: 320
                                    easing.type: Easing.OutCubic
                                }

                                onMovementStarted: {
                                    win.userScrolledLyrics = true
                                    resumeAutoScrollTimer.restart()
                                }

                                Connections {
                                    target: player
                                    function onLyricIndexChanged() {
                                        lyricsView.prevContentY = lyricsView.contentY
                                        lyricsView.scrollToActive()
                                    }
                                }

                                delegate: Item {
                                    required property int index
                                    required property real lineTime
                                    required property string lineText
                                    width: lyricsView.width
                                    height: Math.max(30, lyricLbl.implicitHeight + 12)

                                    readonly property bool isActive: player.lyricsSynced && player.currentLyricIndex === index
                                    readonly property bool isPast: player.lyricsSynced && player.currentLyricIndex > index

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 6
                                        color: isActive
                                            ? theme.accentCyanDim
                                            : (lineMa.containsMouse && player.lyricsSynced ? Qt.rgba(theme.accentBrass.r, theme.accentBrass.g, theme.accentBrass.b, 0.10) : "transparent")
                                        Behavior on color { ColorAnimation { duration: 160 } }

                                        Rectangle {
                                            visible: isActive
                                            anchors.left: parent.left
                                            anchors.top: parent.top
                                            anchors.bottom: parent.bottom
                                            anchors.topMargin: 5
                                            anchors.bottomMargin: 5
                                            width: 3
                                            radius: 2
                                            color: theme.accentCyan
                                        }
                                    }

                                    Text {
                                        id: lyricLbl
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.leftMargin: 16
                                        anchors.rightMargin: 16
                                        text: lineText
                                        wrapMode: Text.Wrap
                                        color: isActive
                                            ? theme.accentCyan
                                            : (isPast ? theme.fgMuted : theme.fgPrimary)
                                        opacity: isActive ? 1.0 : (isPast ? 0.50 : 0.86)
                                        font.family: isActive ? theme.fontDisplay : theme.fontMono
                                        font.pixelSize: isActive ? 19 : (isPast ? 14 : 15)
                                        font.bold: isActive
                                        Behavior on opacity { NumberAnimation { duration: 180 } }
                                        Behavior on color { ColorAnimation { duration: 180 } }
                                    }

                                    MouseArea {
                                        id: lineMa
                                        anchors.fill: parent
                                        hoverEnabled: player.lyricsSynced
                                        cursorShape: player.lyricsSynced ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: {
                                            if (player.lyricsSynced && lineTime >= 0) {
                                                win.userScrolledLyrics = false
                                                player.seekToLyric(index)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ────────────────────────────────────────────────────────────
                // RIGHT COLUMN (356px): Interactive Playlist / Queue Panel
                // ────────────────────────────────────────────────────────────
                Rectangle {
                    Layout.preferredWidth: 356
                    Layout.fillHeight: true
                    radius: 10
                    color: theme.bgCard
                    border.color: theme.accentBrassDim
                    border.width: 1
                    clip: true

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 10

                        // Queue Header
                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "QUEUE  •  " + player.playlistTitle.toUpperCase()
                                color: theme.fgPrimary
                                font.family: theme.fontDisplay
                                font.pixelSize: 13
                                font.bold: true
                                font.letterSpacing: 1.0
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                            Text {
                                text: "[ " + queueView.count + " ]"
                                color: theme.accentCyan
                                font.family: theme.fontMono
                                font.pixelSize: 11
                                font.bold: true
                            }
                        }

                        // Instant Filter Input
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 32
                            radius: 5
                            color: theme.bgInput
                            border.color: filterInput.activeFocus ? theme.accentCyan : theme.borderDim
                            border.width: 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 9
                                anchors.rightMargin: 8
                                spacing: 6

                                Text {
                                    text: "󰍉"
                                    color: theme.fgMuted
                                    font.family: theme.fontIcons
                                    font.pixelSize: 13
                                }
                                TextInput {
                                    id: filterInput
                                    Layout.fillWidth: true
                                    color: theme.fgPrimary
                                    font.family: theme.fontMono
                                    font.pixelSize: 11
                                    clip: true
                                    selectByMouse: true
                                    verticalAlignment: TextInput.AlignVCenter
                                    onTextChanged: player.setFilterText(text)

                                    Text {
                                        anchors.fill: parent
                                        verticalAlignment: Text.AlignVCenter
                                        visible: !filterInput.text && !filterInput.activeFocus
                                        text: "Filter playlist…"
                                        color: theme.fgMuted
                                        font.family: theme.fontMono
                                        font.pixelSize: 11
                                    }
                                }
                                Rectangle {
                                    visible: filterInput.text !== ""
                                    width: 16; height: 16; radius: 8
                                    color: "transparent"
                                    Text {
                                        anchors.centerIn: parent
                                        text: "×"
                                        color: theme.fgMuted
                                        font.family: theme.fontMono
                                        font.pixelSize: 12
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: filterInput.text = ""
                                    }
                                }
                            }
                        }

                        // Queue ListView
                        ListView {
                            id: queueView
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            model: playlistModel
                            spacing: 4
                            boundsBehavior: Flickable.StopAtBounds

                            delegate: Rectangle {
                                id: qRow
                                required property int trackIndex
                                required property string title
                                required property string artist
                                required property string durationText
                                required property string thumbMax
                                required property string thumbFallback

                                property int artStage: 0
                                readonly property bool isCurrent: trackIndex === player.currentIndex
                                readonly property bool isNext: trackIndex === player.nextTrackIndex && !isCurrent

                                width: queueView.width
                                height: 56
                                radius: 6
                                color: isCurrent
                                    ? theme.accentCyanDim
                                    : (qMa.containsMouse ? theme.bgElevated : theme.bgInput)
                                border.color: isCurrent
                                    ? theme.accentCyanBorder
                                    : (qMa.containsMouse ? theme.accentBrassDim : "transparent")
                                border.width: 1

                                Rectangle {
                                    visible: isCurrent
                                    anchors.left: parent.left
                                    anchors.top: parent.top
                                    anchors.bottom: parent.bottom
                                    anchors.topMargin: 6
                                    anchors.bottomMargin: 6
                                    width: 3
                                    radius: 2
                                    color: theme.accentCyan
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    spacing: 9

                                    Text {
                                        Layout.preferredWidth: 20
                                        horizontalAlignment: Text.AlignHCenter
                                        text: isCurrent ? (player.playing ? "▶" : "❚❚") : (trackIndex + 1)
                                        color: isCurrent ? theme.accentCyan : theme.fgMuted
                                        font.family: theme.fontMono
                                        font.pixelSize: isCurrent ? 11 : 10
                                        font.bold: isCurrent
                                    }

                                    Rectangle {
                                        Layout.preferredWidth: 40
                                        Layout.preferredHeight: 40
                                        radius: 5
                                        color: theme.bgElevated
                                        border.color: isCurrent ? theme.accentCyan : theme.borderDim
                                        border.width: 1
                                        clip: true

                                        Image {
                                            anchors.fill: parent
                                            source: qRow.artStage === 0 && qRow.thumbFallback !== ""
                                                ? qRow.thumbFallback
                                                : theme.medallionPng
                                            fillMode: Image.PreserveAspectCrop
                                            smooth: true
                                            onStatusChanged: {
                                                if (status === Image.Error && qRow.artStage < 1) {
                                                    qRow.artStage = 1
                                                }
                                            }
                                        }
                                    }

                                    Column {
                                        Layout.fillWidth: true
                                        spacing: 2

                                        RowLayout {
                                            width: parent.width
                                            spacing: 5
                                            Text {
                                                Layout.fillWidth: true
                                                text: qRow.title
                                                color: isCurrent ? theme.accentCyan : theme.fgPrimary
                                                font.family: theme.fontMono
                                                font.pixelSize: 11
                                                font.bold: isCurrent
                                                elide: Text.ElideRight
                                            }
                                            Rectangle {
                                                visible: isNext
                                                height: 15
                                                width: nextTag.implicitWidth + 8
                                                radius: 3
                                                color: "transparent"
                                                border.color: theme.accentBrass
                                                border.width: 1
                                                Text {
                                                    id: nextTag
                                                    anchors.centerIn: parent
                                                    text: "NEXT"
                                                    color: theme.accentBrass
                                                    font.family: theme.fontMono
                                                    font.pixelSize: 8
                                                    font.bold: true
                                                }
                                            }
                                        }

                                        Text {
                                            width: parent.width
                                            text: qRow.artist
                                            color: theme.fgMuted
                                            font.family: theme.fontMono
                                            font.pixelSize: 10
                                            elide: Text.ElideRight
                                        }
                                    }

                                    Text {
                                        text: qRow.durationText
                                        color: isCurrent ? theme.accentBrass : theme.fgMuted
                                        font.family: theme.fontMono
                                        font.pixelSize: 10
                                    }
                                }

                                MouseArea {
                                    id: qMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: player.playIndex(qRow.trackIndex)
                                }
                            }
                        }
                    }
                }
            }

            // ════════════════════════════════════════════════════════════════
            // BOTTOM TRANSPORT & SCRUBBER BAR (86px)
            // ════════════════════════════════════════════════════════════════
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 86
                color: theme.bgSurfaceAlpha

                // Top Greek-key meander frieze
                Image {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    height: 8
                    source: theme.meanderSvg
                    fillMode: Image.TileHorizontally
                    opacity: theme.isLight ? 0.65 : 0.58
                }
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    height: 1
                    color: theme.accentBrassDim
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 20
                    anchors.rightMargin: 20
                    anchors.topMargin: 12
                    anchors.bottomMargin: 8
                    spacing: 4

                    // Scrubbable Progress / Duration Row
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10

                        Text {
                            Layout.preferredWidth: 44
                            horizontalAlignment: Text.AlignRight
                            text: seekArea.dragging
                                ? win.fmtSec(seekArea.dragRatio * player.duration)
                                : player.positionText
                            color: seekArea.dragging ? theme.accentCyan : theme.fgMuted
                            font.family: theme.fontMono
                            font.pixelSize: 11
                        }

                        Item {
                            id: seekTrack
                            Layout.fillWidth: true
                            Layout.preferredHeight: 18

                            readonly property real ratio: player.duration > 0
                                ? Math.max(0, Math.min(1, seekArea.dragging ? seekArea.dragRatio : (player.position / player.duration)))
                                : 0

                            Rectangle {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                height: seekArea.containsMouse || seekArea.dragging ? 6 : 4
                                radius: 3
                                color: theme.borderDim

                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.top: parent.top
                                    anchors.bottom: parent.bottom
                                    width: parent.width * seekTrack.ratio
                                    radius: 3
                                    gradient: Gradient {
                                        orientation: Gradient.Horizontal
                                        GradientStop { position: 0.0; color: theme.accentCyan }
                                        GradientStop { position: 1.0; color: theme.accentBrass }
                                    }
                                }
                            }

                            Rectangle {
                                width: seekArea.containsMouse || seekArea.dragging ? 14 : 10
                                height: width
                                radius: width / 2
                                anchors.verticalCenter: parent.verticalCenter
                                x: Math.max(0, Math.min(seekTrack.width - width, seekTrack.width * seekTrack.ratio - width / 2))
                                color: theme.accentBrass
                                border.color: theme.accentCyan
                                border.width: 2
                                visible: player.duration > 0
                            }

                            MouseArea {
                                id: seekArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                property bool dragging: false
                                property real dragRatio: 0

                                function updateRatio(mx) {
                                    dragRatio = Math.max(0, Math.min(1, mx / Math.max(1, width)))
                                }

                                onPressed: function(mouse) {
                                    if (player.duration <= 0) return
                                    dragging = true
                                    updateRatio(mouse.x)
                                }
                                onPositionChanged: function(mouse) {
                                    if (dragging) updateRatio(mouse.x)
                                }
                                onReleased: function(mouse) {
                                    if (!dragging) return
                                    updateRatio(mouse.x)
                                    dragging = false
                                    player.seekTo(dragRatio * player.duration)
                                }
                            }
                        }

                        Text {
                            Layout.preferredWidth: 44
                            text: player.durationText
                            color: theme.fgMuted
                            font.family: theme.fontMono
                            font.pixelSize: 11
                        }
                    }

                    // Transport Controls Row
                    Item {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 46

                        // Left: Open in browser + live status
                        Row {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 10

                            Rectangle {
                                height: 26
                                width: ytExtLbl.implicitWidth + 16
                                radius: 5
                                color: ytExtMa.containsMouse ? theme.bgElevated : theme.bgInput
                                border.color: ytExtMa.containsMouse ? theme.accentCyan : theme.borderDim
                                border.width: 1
                                Text {
                                    id: ytExtLbl
                                    anchors.centerIn: parent
                                    text: "↗ YT MUSIC"
                                    color: theme.fgMuted
                                    font.family: theme.fontMono
                                    font.pixelSize: 10
                                    font.bold: true
                                }
                                MouseArea {
                                    id: ytExtMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Qt.openUrlExternally(player.currentUrl)
                                }
                            }

                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 5
                                Rectangle {
                                    width: 7; height: 7; radius: 4
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: player.buffering
                                        ? theme.accentBrass
                                        : (player.playing ? theme.statusOk : theme.fgMuted)
                                }
                                Text {
                                    text: player.statusMessage !== ""
                                        ? player.statusMessage
                                        : (player.buffering ? "BUFFERING…" : (player.playing ? "PLAYING" : "PAUSED"))
                                    color: theme.fgMuted
                                    font.family: theme.fontMono
                                    font.pixelSize: 10
                                }
                            }
                        }

                        // Center: Shuffle / Prev / Play-Pause Medallion / Next / Repeat
                        Row {
                            anchors.centerIn: parent
                            spacing: 14

                            // Shuffle
                            Rectangle {
                                width: 32; height: 32; radius: 16
                                anchors.verticalCenter: parent.verticalCenter
                                color: shufMa.containsMouse ? theme.bgElevated : "transparent"
                                border.color: player.shuffle ? theme.accentCyan : "transparent"
                                border.width: 1
                                Text {
                                    anchors.centerIn: parent
                                    text: "󰒟"
                                    color: player.shuffle ? theme.accentCyan : theme.fgMuted
                                    font.family: theme.fontIcons
                                    font.pixelSize: 16
                                }
                                MouseArea {
                                    id: shufMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: player.toggleShuffle()
                                }
                            }

                            // Prev
                            Rectangle {
                                width: 36; height: 36; radius: 18
                                anchors.verticalCenter: parent.verticalCenter
                                color: prevMa.containsMouse ? theme.bgElevated : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: "󰒮"
                                    color: prevMa.containsMouse ? theme.accentCyan : theme.fgPrimary
                                    font.family: theme.fontIcons
                                    font.pixelSize: 20
                                }
                                MouseArea {
                                    id: prevMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: player.prevTrack()
                                }
                            }

                            // Play / Pause Sculpted Medallion
                            Rectangle {
                                width: 46; height: 46; radius: 23
                                anchors.verticalCenter: parent.verticalCenter
                                color: playMa.containsMouse ? theme.accentCyan : theme.bgElevated
                                border.color: theme.accentBrass
                                border.width: 2
                                scale: playMa.pressed ? 0.94 : (playMa.containsMouse ? 1.06 : 1.0)
                                Behavior on scale { NumberAnimation { duration: 120 } }

                                Text {
                                    anchors.centerIn: parent
                                    anchors.horizontalCenterOffset: player.playing ? 0 : 1
                                    text: player.playing ? "󰏤" : "󰐊"
                                    color: playMa.containsMouse ? theme.bgCanvas : theme.accentCyan
                                    font.family: theme.fontIcons
                                    font.pixelSize: 22
                                }
                                MouseArea {
                                    id: playMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: player.togglePlayPause()
                                }
                            }

                            // Next
                            Rectangle {
                                width: 36; height: 36; radius: 18
                                anchors.verticalCenter: parent.verticalCenter
                                color: nextMa.containsMouse ? theme.bgElevated : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: "󰒭"
                                    color: nextMa.containsMouse ? theme.accentCyan : theme.fgPrimary
                                    font.family: theme.fontIcons
                                    font.pixelSize: 20
                                }
                                MouseArea {
                                    id: nextMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: player.nextTrack()
                                }
                            }

                            // Repeat
                            Rectangle {
                                width: 32; height: 32; radius: 16
                                anchors.verticalCenter: parent.verticalCenter
                                color: repMa.containsMouse ? theme.bgElevated : "transparent"
                                border.color: player.repeatMode !== "off" ? theme.accentBrass : "transparent"
                                border.width: 1
                                Text {
                                    anchors.centerIn: parent
                                    text: player.repeatMode === "one" ? "󰑘" : "󰑖"
                                    color: player.repeatMode === "off" ? theme.fgMuted : theme.accentBrass
                                    font.family: theme.fontIcons
                                    font.pixelSize: 16
                                }
                                Text {
                                    visible: player.repeatMode === "one"
                                    anchors.right: parent.right
                                    anchors.bottom: parent.bottom
                                    anchors.margins: 2
                                    text: "1"
                                    color: theme.accentCyan
                                    font.family: theme.fontMono
                                    font.pixelSize: 8
                                    font.bold: true
                                }
                                MouseArea {
                                    id: repMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: player.cycleRepeatMode()
                                }
                            }
                        }

                        // Right: Mute + Volume Slider + %
                        Row {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 8

                            Rectangle {
                                width: 28; height: 28; radius: 14
                                anchors.verticalCenter: parent.verticalCenter
                                color: muteMa.containsMouse ? theme.bgElevated : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: player.muted || player.volume === 0 ? "󰝟" : "󰕾"
                                    color: player.muted ? theme.accentBrass : theme.fgPrimary
                                    font.family: theme.fontIcons
                                    font.pixelSize: 17
                                }
                                MouseArea {
                                    id: muteMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: player.toggleMute()
                                }
                            }

                            Item {
                                id: volTrack
                                width: 108
                                height: 20
                                anchors.verticalCenter: parent.verticalCenter

                                readonly property real volRatio: player.muted ? 0 : Math.max(0, Math.min(1, player.volume / 130))

                                Rectangle {
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    height: 4
                                    radius: 2
                                    color: theme.borderDim

                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.top: parent.top
                                        anchors.bottom: parent.bottom
                                        width: parent.width * volTrack.volRatio
                                        radius: 2
                                        color: theme.accentCyan
                                    }
                                }
                                Rectangle {
                                    width: 11; height: 11; radius: 6
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: Math.max(0, Math.min(volTrack.width - width, volTrack.width * volTrack.volRatio - width / 2))
                                    color: theme.accentBrass
                                    border.color: theme.accentCyan
                                    border.width: 1.5
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    function applyVol(mx) {
                                        const r = Math.max(0, Math.min(1, mx / Math.max(1, width)))
                                        player.setVolume(Math.round(r * 130))
                                    }
                                    onPressed: function(mouse) { applyVol(mouse.x) }
                                    onPositionChanged: function(mouse) { if (pressed) applyVol(mouse.x) }
                                }
                            }

                            Text {
                                width: 38
                                anchors.verticalCenter: parent.verticalCenter
                                text: player.muted ? "MUTE" : (player.volume + "%")
                                color: theme.fgMuted
                                font.family: theme.fontMono
                                font.pixelSize: 10
                            }
                        }
                    }
                }
            }
        }

        // ── Right-to-Left Dawn / Dusk Theme Transition Sweep ─────────────────
        Item {
            id: sweepOverlay
            anchors.fill: parent
            visible: false
            z: 999

            property bool toLight: false

            function trigger(lightTarget) {
                toLight = lightTarget
                visible = true
                sweepAnim.restart()
            }

            Rectangle {
                id: sweepBand
                width: sweepOverlay.width * 0.30
                height: sweepOverlay.height
                x: sweepOverlay.width

                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 0.34; color: sweepOverlay.toLight ? Qt.rgba(255/255, 206/255, 115/255, 0.50) : Qt.rgba(18/255, 28/255, 42/255, 0.56) }
                    GradientStop { position: 0.52; color: sweepOverlay.toLight ? Qt.rgba(255/255, 244/255, 214/255, 0.85) : Qt.rgba(143/255, 240/255, 255/255, 0.72) }
                    GradientStop { position: 0.74; color: sweepOverlay.toLight ? Qt.rgba(243/255, 239/255, 230/255, 0.40) : Qt.rgba(13/255, 16/255, 20/255, 0.44) }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }

            NumberAnimation {
                id: sweepAnim
                target: sweepBand
                property: "x"
                from: sweepOverlay.width
                to: -sweepOverlay.width * 0.32
                duration: 620
                easing.type: Easing.InOutCubic
                onFinished: sweepOverlay.visible = false
            }
        }
    }
}
