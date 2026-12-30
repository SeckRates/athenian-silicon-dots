import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import ".."

// Athenian Silicon — Native Dark/Light Classical Notification Toasts
// Replicates the carved marble / obsidian double-hairline + Greek-key meander cards.
PanelWindow {
    id: notifWin
    anchors {
        top: true
        right: true
        bottom: true
    }
    margins {
        top: Theme.topBarHeight + 14
        right: 16
    }

    implicitWidth: 420
    visible: activeToasts.length > 0
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-notifications"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    mask: Region {
        item: toastStack
    }

    property var activeToasts: []
    property int _uidCounter: 1

    function addToast(notif) {
        const uid = notifWin._uidCounter++
        const urg = notif.urgency
        const timeoutMs = (urg === NotificationUrgency.Critical) ? 12000
                        : (urg === NotificationUrgency.Low)      ? 5000
                        : 7000
        const entry = {
            uid: uid,
            notif: notif,
            desktopEntry: notif.desktopEntry || "",
            appName: notif.appName || "SYSTEM",
            summary: notif.summary || "",
            body: notif.body || "",
            urgency: urg,
            timeoutMs: timeoutMs,
            actions: notif.actions || [],
            dismissFn: null,
            expireFn: null,
            openFn: null
        }
        entry.dismissFn = function() { notifWin.dismissToast(entry) }
        entry.expireFn = function() {
            notifWin.removeToastByUid(uid)
            try { if (notif) notif.expire() } catch (e) {}
        }
        entry.openFn = function(actionObj) { notifWin.openToast(entry, actionObj) }

        // Remove if same notification ID already exists
        let next = notifWin.activeToasts.filter(t => t.notif !== notif)
        next.unshift(entry)
        if (next.length > 5) {
            const overflow = next.pop()
            try { if (overflow && overflow.notif) overflow.notif.expire() } catch (e) {}
        }
        notifWin.activeToasts = next

        try {
            notif.closed.connect(function() {
                notifWin.removeToastByUid(uid)
            })
        } catch (e) {}
    }

    function removeToastByUid(uid) {
        const next = notifWin.activeToasts.filter(t => t.uid !== uid)
        if (next.length !== notifWin.activeToasts.length) {
            notifWin.activeToasts = next
        }
    }

    function dismissToast(entry) {
        removeToastByUid(entry.uid)
        try { if (entry.notif) entry.notif.dismiss() } catch (e) {}
    }

    function openToast(entry, actionObj) {
        if (!entry) return
        if (actionObj) {
            try { actionObj.invoke() } catch (e) {}
        } else if (entry.actions && entry.actions.length > 0) {
            for (let i = 0; i < entry.actions.length; i++) {
                if (entry.actions[i] && entry.actions[i].identifier === "default") {
                    try { entry.actions[i].invoke() } catch (e) {}
                    break
                }
            }
        }
        Quickshell.execDetached([
            Quickshell.env("HOME") + "/.config/hypr/scripts/focus_notification_app.sh",
            entry.desktopEntry || "",
            entry.appName || "",
            entry.summary || ""
        ])
        dismissToast(entry)
    }

    NotificationServer {
        id: server
        keepOnReload: true
        bodySupported: true
        bodyMarkupSupported: false
        actionsSupported: true
        imageSupported: true
        onNotification: function(notif) {
            notif.tracked = true
            notifWin.addToast(notif)
        }
    }

    Column {
        id: toastStack
        anchors.top: parent.top
        anchors.right: parent.right
        width: 404
        spacing: 12

        function expireEntry(entry) {
            if (!entry) return
            const n = entry.notif
            notifWin.removeToastByUid(entry.uid)
            try { if (n) n.expire() } catch (e) {}
        }

        function dismissEntry(entry) {
            if (!entry) return
            notifWin.dismissToast(entry)
        }

        Repeater {
            model: notifWin.activeToasts

            delegate: Item {
                id: cardWrapper
                required property var modelData
                width: toastStack.width
                height: cardRect.height
                opacity: 0.0
                transform: Translate {
                    id: slideTx
                    x: 42
                }

                Component.onCompleted: {
                    enterAnim.start()
                }

                ParallelAnimation {
                    id: enterAnim
                    NumberAnimation {
                        target: cardWrapper
                        property: "opacity"
                        from: 0.0
                        to: 1.0
                        duration: 240
                        easing.type: Easing.OutQuint
                    }
                    NumberAnimation {
                        target: slideTx
                        property: "x"
                        from: 42
                        to: 0
                        duration: 280
                        easing.type: Easing.OutQuint
                    }
                }

                Timer {
                    id: autoExpire
                    interval: cardWrapper.modelData.timeoutMs
                    running: !cardHover.hovered
                    repeat: false
                    onTriggered: {
                        const fn = cardWrapper.modelData.expireFn
                        if (fn) fn()
                    }
                }

                readonly property bool isCritical: cardWrapper.modelData.urgency === NotificationUrgency.Critical
                readonly property bool isLow: cardWrapper.modelData.urgency === NotificationUrgency.Low
                readonly property color accentColor: isCritical ? Theme.statusErr
                                                   : isLow      ? Theme.statusOk
                                                   : Theme.accentCyan
                readonly property color headerTextColor: Theme.isLight ? "#1B222C" : "#E8E6E1"
                readonly property color bodyTextColor: Theme.isLight ? "#2A323D" : "#E0DDD6"
                readonly property color cardBgColor: Theme.isLight ? "#F5F0E6" : "#131820"

                HoverHandler {
                    id: cardHover
                }

                Rectangle {
                    id: cardRect
                    width: parent.width
                    height: Math.max(150, contentCol.implicitHeight + 40)
                    radius: 10
                    color: cardWrapper.cardBgColor
                    clip: true

                    // Subtle marble grain overlay matching mockup texture
                    Image {
                        anchors.fill: parent
                        source: Theme.marbleGrainPng
                        fillMode: Image.Tile
                        opacity: Theme.isLight ? 0.16 : 0.10
                    }

                    // Double-hairline + 4-corner Greek-key meander border SVG
                    Image {
                        anchors.fill: parent
                        source: Theme.notifFrameSvg
                        fillMode: Image.Stretch
                        smooth: true
                    }

                    // Subtle urgency indicator glow hairline along top inner edge for Low / Critical
                    Rectangle {
                        visible: cardWrapper.isCritical || cardWrapper.isLow
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.topMargin: 8
                        anchors.leftMargin: 44
                        anchors.rightMargin: 44
                        height: 2
                        radius: 1
                        color: cardWrapper.accentColor
                        opacity: cardWrapper.isCritical ? 0.90 : 0.72
                    }

                    // Left-click to open & focus originating app; right-click to dismiss
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: function(mouse) {
                            if (mouse.button === Qt.RightButton) {
                                const fn = cardWrapper.modelData.dismissFn
                                if (fn) fn()
                            } else {
                                const fn = cardWrapper.modelData.openFn
                                if (fn) fn(null)
                            }
                        }
                    }

                    ColumnLayout {
                        id: contentCol
                        anchors.fill: parent
                        anchors.leftMargin: 24
                        anchors.rightMargin: 24
                        anchors.topMargin: 20
                        anchors.bottomMargin: 20
                        spacing: 8

                        // Header Row: "VESKTOP • NEW MESSAGE"  |  "NOW"
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: {
                                    const app = cardWrapper.modelData.appName.toUpperCase()
                                    const sum = cardWrapper.modelData.summary.toUpperCase()
                                    return sum ? (app + " • " + sum) : app
                                }
                                color: cardWrapper.isCritical ? cardWrapper.accentColor : cardWrapper.headerTextColor
                                font.family: Theme.fontDisplay
                                font.pixelSize: 13
                                font.bold: true
                                font.letterSpacing: 0.7
                            }

                            Rectangle {
                                visible: cardWrapper.isCritical || cardWrapper.isLow
                                Layout.preferredHeight: 16
                                Layout.preferredWidth: tagTxt.implicitWidth + 10
                                radius: 3
                                color: Qt.rgba(cardWrapper.accentColor.r, cardWrapper.accentColor.g, cardWrapper.accentColor.b, 0.16)
                                border.color: cardWrapper.accentColor
                                border.width: 1
                                Text {
                                    id: tagTxt
                                    anchors.centerIn: parent
                                    text: cardWrapper.isCritical ? "ALERT" : "INFO"
                                    color: cardWrapper.accentColor
                                    font.family: Theme.fontMono
                                    font.pixelSize: 8
                                    font.bold: true
                                }
                            }

                            Text {
                                text: "NOW"
                                color: Theme.fgMuted
                                font.family: Theme.fontMono
                                font.pixelSize: 10
                                font.bold: true
                            }
                        }

                        // Body Row: Sculpted Cloud+Scroll Emblem + Message & Action Buttons
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: 14

                            Image {
                                Layout.preferredWidth: 112
                                Layout.preferredHeight: 80
                                Layout.alignment: Qt.AlignVCenter
                                source: Theme.notifEmblemPng
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                                mipmap: true
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                spacing: 10

                                Text {
                                    Layout.fillWidth: true
                                    text: cardWrapper.modelData.body !== "" ? cardWrapper.modelData.body : cardWrapper.modelData.summary
                                    color: cardWrapper.bodyTextColor
                                    font.family: Theme.fontMono
                                    font.pixelSize: 12
                                    wrapMode: Text.Wrap
                                    maximumLineCount: 3
                                    elide: Text.ElideRight
                                    lineHeight: 1.25
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Repeater {
                                        model: (cardWrapper.modelData.actions || []).slice(0, 1)
                                        delegate: Rectangle {
                                            required property var modelData
                                            Layout.preferredHeight: 28
                                            Layout.preferredWidth: actTxt.implicitWidth + 22
                                            radius: 5
                                            color: actMa.containsMouse
                                                ? Qt.rgba(cardWrapper.accentColor.r, cardWrapper.accentColor.g, cardWrapper.accentColor.b, 0.22)
                                                : Qt.rgba(cardWrapper.accentColor.r, cardWrapper.accentColor.g, cardWrapper.accentColor.b, Theme.isLight ? 0.08 : 0.12)
                                            border.color: cardWrapper.accentColor
                                            border.width: 1.2

                                            Text {
                                                id: actTxt
                                                anchors.centerIn: parent
                                                text: "[ " + (modelData.text || "Open") + " ]"
                                                color: Theme.isLight ? cardWrapper.accentColor : cardWrapper.accentColor
                                                font.family: Theme.fontMono
                                                font.pixelSize: 11
                                                font.bold: true
                                            }

                                            MouseArea {
                                                id: actMa
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    const fn = cardWrapper.modelData.openFn
                                                    if (fn) fn(modelData)
                                                }
                                            }
                                        }
                                    }

                                    Rectangle {
                                        Layout.preferredHeight: 28
                                        Layout.preferredWidth: disTxt.implicitWidth + 22
                                        radius: 5
                                        color: disMa.containsMouse ? Theme.bgElevated : "transparent"
                                        border.color: Theme.isLight ? "#7B8494" : "#4E5868"
                                        border.width: 1

                                        Text {
                                            id: disTxt
                                            anchors.centerIn: parent
                                            text: "[ Dismiss ]"
                                            color: Theme.isLight ? "#4A5462" : "#B0B7C3"
                                            font.family: Theme.fontMono
                                            font.pixelSize: 11
                                        }

                                        MouseArea {
                                            id: disMa
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                const fn = cardWrapper.modelData.dismissFn
                                                if (fn) fn()
                                            }
                                        }
                                    }

                                    Item { Layout.fillWidth: true }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
