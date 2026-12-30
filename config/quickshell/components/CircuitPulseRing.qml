import QtQuick
import ".."

// Athenian Silicon — Hover Orbiting Electric-Current PCB Ring
// Runs zero animations while inactive (0% idle CPU/GPU cost).
Item {
    id: pulseRoot
    property bool active: false

    opacity: active ? 1.0 : 0.0
    Behavior on opacity {
        NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
    }

    // Primary electric-current cyan arcs orbiting clockwise
    Image {
        id: outerArc
        source: Theme.circuitCurrentSvg
        anchors.fill: parent
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true

        RotationAnimation on rotation {
            from: 0
            to: 360
            duration: 1200
            loops: Animation.Infinite
            running: pulseRoot.active
        }
    }

    // Subtle counter-rotating inner trace current
    Image {
        source: Theme.circuitCurrentSvg
        anchors.fill: parent
        anchors.margins: 4
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
        opacity: 0.45

        RotationAnimation on rotation {
            from: 360
            to: 0
            duration: 2100
            loops: Animation.Infinite
            running: pulseRoot.active
        }
    }
}
