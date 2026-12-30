import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."

// Dsaquel/dots (Vitrail)-inspired click-through Greek-key screen frame.
PanelWindow {
    id: frame
    property bool dockOpen: true
    property bool frameVisible: true

    visible: frameVisible
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    margins {
        top: Theme.topBarHeight
        left: dockOpen ? Theme.dockWidth : 0
    }

    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    exclusiveZone: 0
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "quickshell-vitrail"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // Subtle brass & dark-slate perimeter hairline
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        color: "transparent"
        border.color: Theme.accentBrassDim
        border.width: 1
        opacity: 0.65
    }

    // Top Greek-key meander frieze
    Image {
        source: Theme.meanderSvg
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 22
        anchors.rightMargin: 22
        anchors.topMargin: 1
        height: 9
        fillMode: Image.TileHorizontally
        opacity: 0.48
    }

    // Bottom Greek-key meander frieze
    Image {
        source: Theme.meanderSvg
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 22
        anchors.rightMargin: 22
        anchors.bottomMargin: 1
        height: 9
        fillMode: Image.TileHorizontally
        opacity: 0.48
    }

    // Left & Right thin cyan/brass rails
    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.leftMargin: 4
        anchors.topMargin: 22
        anchors.bottomMargin: 22
        width: 1
        color: Theme.accentCyanDim
        opacity: 0.45
    }
    Rectangle {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.rightMargin: 4
        anchors.topMargin: 22
        anchors.bottomMargin: 22
        width: 1
        color: Theme.accentCyanDim
        opacity: 0.45
    }

    // 4 PCB + Brass Corner Brackets
    Image {
        source: Theme.cornerBracketSvg
        width: 24; height: 24
        anchors.top: parent.top; anchors.left: parent.left
        anchors.topMargin: 0; anchors.leftMargin: 0
        opacity: 0.78
    }
    Image {
        source: Theme.cornerBracketSvg
        width: 24; height: 24
        anchors.top: parent.top; anchors.right: parent.right
        anchors.topMargin: 0; anchors.rightMargin: 0
        mirror: true
        opacity: 0.78
    }
    Image {
        source: Theme.cornerBracketSvg
        width: 24; height: 24
        anchors.bottom: parent.bottom; anchors.left: parent.left
        anchors.bottomMargin: 0; anchors.leftMargin: 0
        transform: Scale { yScale: -1; origin.y: 12 }
        opacity: 0.78
    }
    Image {
        source: Theme.cornerBracketSvg
        width: 24; height: 24
        anchors.bottom: parent.bottom; anchors.right: parent.right
        anchors.bottomMargin: 0; anchors.rightMargin: 0
        mirror: true
        transform: Scale { yScale: -1; origin.y: 12 }
        opacity: 0.78
    }
}
