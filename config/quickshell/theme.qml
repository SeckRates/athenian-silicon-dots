import QtQuick

// Spec alias referencing the singleton Theme.qml tokens.
QtObject {
    property bool isLight: false
    readonly property color bgCanvas: isLight ? "#F3EFE6" : "#0D1014"
    readonly property color bgSurface: isLight ? "#E7E0D2" : "#151A22"
    readonly property color bgElevated: isLight ? "#DCD3C1" : "#1C232E"
    readonly property color borderDim: isLight ? "#C9BEA8" : "#232A36"
    readonly property color fgPrimary: isLight ? "#1B222C" : "#E8E6E1"
    readonly property color fgMuted: isLight ? "#5A6472" : "#7B8494"
    readonly property color accentCyan: isLight ? "#1B7F91" : "#4FB3C4"
    readonly property color accentBrass: isLight ? "#9A7432" : "#C8A464"
    readonly property color statusOk: isLight ? "#2D8653" : "#7EC699"
    readonly property color statusErr: isLight ? "#B84242" : "#D16969"
    readonly property string fontMono: "JetBrainsMono Nerd Font"
    readonly property string fontIcons: "JetBrainsMono Nerd Font Propo"
    readonly property string fontDisplay: "Cinzel"
    readonly property string fontMonogram: "Cinzel Decorative"
    readonly property string fontSerif: "EB Garamond"
}
