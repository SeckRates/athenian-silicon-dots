import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import "components"

ShellRoot {
    id: shell

    Telemetry {
        id: telemetryStore
    }

    // Load persisted theme mode (dark / light) on shell startup
    Process {
        id: themeModeProc
        command: ["sh", "-c", "cat \"$HOME/.config/athenian/theme_mode\" 2>/dev/null || echo dark"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                Theme.isLight = (this.text.trim() === "light")
            }
        }
    }

    TopBar {
        id: topBar
        telemetry: telemetryStore
        onToggleDashboard: {
            scenePreview.hide()
            launcher.shown = false
            dashboard.shown = !dashboard.shown
        }
        onToggleLauncher: {
            scenePreview.hide()
            dashboard.shown = false
            launcher.shown = !launcher.shown
        }
        onPreviewScene: function(wsId, wsLabel, centerX) {
            if (!dashboard.shown && !launcher.shown && !windowSwitcher.shown && !screenshotOverlay.shown) {
                scenePreview.showForScene(wsId, wsLabel, centerX)
            }
        }
        onHideScenePreview: scenePreview.hide()
    }

    ScenePreview {
        id: scenePreview
        screen: topBar.screen
        shown: false
    }

    Dock {
        id: dock
        dockVisible: true
        elevateOverDashboard: dashboard.shown
        onToggleDashboard: {
            launcher.shown = false
            dashboard.shown = !dashboard.shown
        }
        onToggleLauncher: {
            dashboard.shown = false
            launcher.shown = !launcher.shown
        }
    }

    VitrailFrame {
        id: vitrail
        dockOpen: dock.dockVisible
        frameVisible: dock.dockVisible
    }

    TriptychDashboard {
        id: dashboard
        screen: topBar.screen
        telemetry: telemetryStore
        dockOpen: dock.dockVisible
        shown: false
    }

    // Show clean Colonnade Pillars background on the other monitor(s) while Dashboard is open
    Variants {
        model: Quickshell.screens

        delegate: PanelWindow {
            required property var modelData
            screen: modelData
            visible: dashboard.shown && modelData !== dashboard.screen

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            exclusionMode: ExclusionMode.Ignore
            color: Theme.bgCanvas
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "quickshell"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            Image {
                anchors.fill: parent
                source: Theme.wallpaperPng
                fillMode: Image.PreserveAspectCrop
                smooth: true
                mipmap: true
            }

            MouseArea {
                anchors.fill: parent
                onClicked: dashboard.shown = false
            }
        }
    }

    Launcher {
        id: launcher
        shown: false
    }

    WindowSwitcher {
        id: windowSwitcher
        shown: false
    }

    ScreenshotOverlay {
        id: screenshotOverlay
        shown: false
    }

    ThemeTransition {
        id: themeTransition
    }

    NotificationCenter {
        id: notifications
        screen: topBar.screen
    }

    IpcHandler {
        target: "athenian"

        function toggleDashboard(): void {
            if (screenshotOverlay.shown) return
            scenePreview.hide()
            launcher.shown = false
            dashboard.shown = !dashboard.shown
        }

        function toggleLauncher(): void {
            scenePreview.hide()
            dashboard.shown = false
            launcher.shown = !launcher.shown
        }

        function toggleDock(): void {
            dock.dockVisible = !dock.dockVisible
        }

        function cycleWindow(): void {
            scenePreview.hide()
            dashboard.shown = false
            launcher.shown = false
            windowSwitcher.cycle(1)
        }

        function cycleWindowPrev(): void {
            scenePreview.hide()
            dashboard.shown = false
            launcher.shown = false
            windowSwitcher.cycle(-1)
        }

        function openScreenshot(prevGeom: string): void {
            screenshotOverlay.open(prevGeom)
        }

        function setTheme(mode: string): void {
            Theme.isLight = (mode.trim() === "light")
        }

        function animateTheme(mode: string): void {
            themeTransition.start(mode)
        }

        function toggleTheme(): void {
            Quickshell.execDetached([Quickshell.env("HOME") + "/.config/hypr/scripts/toggle_theme.sh", "toggle"])
        }
    }
}
