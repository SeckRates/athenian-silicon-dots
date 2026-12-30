import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    readonly property string scriptsDir: Quickshell.env("HOME") + "/.config/scripts/telemetry"

    property int cpuPct: 0
    property string cpuName: "CPU"
    property real ramUsedGb: 0.0
    property real ramTotalGb: 32.0
    property int ramPct: 0
    property string uptime: "—"
    property string mediaTitle: "Idle"
    property string mediaStatus: "Stopped"
    property string hz: "240Hz"

    property int vramUsedMib: 0
    property int vramTotalMib: 8192
    property real vramUsedGb: 0.0
    property real vramTotalGb: 8.0
    property int vramPct: 0
    property int gpuTemp: 0
    property int gpuUtil: 0
    property string vramState: "ok"

    property int dockerRunning: 0
    property int dockerExpected: 7
    property int dockerTotal: 0
    property string dockerLabel: "0/7"
    property string dockerState: "err"

    property string tunnelStatus: "…"
    property int tunnelCode: 0
    property string tunnelState: "warn"

    property var localServices: []

    // ── GPU / VRAM Guard (3s interval) ──────────────────────────────────────
    Process {
        id: gpuProc
        command: [root.scriptsDir + "/gpu_vram.sh"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(this.text.trim())
                    root.vramUsedMib = d.used_mib ?? 0
                    root.vramTotalMib = d.total_mib ?? 8192
                    root.vramUsedGb = d.used_gb ?? 0
                    root.vramTotalGb = d.total_gb ?? 8.0
                    root.vramPct = d.pct ?? 0
                    root.gpuTemp = d.temp ?? 0
                    root.gpuUtil = d.util ?? 0
                    root.vramState = d.state ?? "ok"
                } catch (e) {}
            }
        }
    }

    // ── CPU / RAM / Uptime / Media (3s interval) ────────────────────────────
    Process {
        id: sysProc
        command: [root.scriptsDir + "/sys_stats.sh"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(this.text.trim())
                    root.cpuPct = d.cpu_pct ?? 0
                    root.cpuName = d.cpu_name ?? "CPU"
                    root.ramUsedGb = d.ram_used_gb ?? 0
                    root.ramTotalGb = d.ram_total_gb ?? 32.0
                    root.ramPct = d.ram_pct ?? 0
                    root.uptime = d.uptime ?? "—"
                    root.mediaTitle = d.media ?? "Idle"
                    root.mediaStatus = d.media_status ?? "Stopped"
                    root.hz = d.hz ?? "240Hz"
                } catch (e) {}
            }
        }
    }

    // ── Docker Lab Stack (10s interval) ─────────────────────────────────────
    Process {
        id: dockerProc
        command: [root.scriptsDir + "/docker_status.sh"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(this.text.trim())
                    root.dockerRunning = d.running ?? 0
                    root.dockerExpected = d.expected ?? 7
                    root.dockerTotal = d.total ?? 0
                    root.dockerLabel = d.label ?? "OFF"
                    root.dockerState = d.state ?? "err"
                } catch (e) {}
            }
        }
    }

    // ── Cloudflare Tunnel Probe (12s interval) ──────────────────────────────
    Process {
        id: tunnelProc
        command: [root.scriptsDir + "/tunnel_probe.sh"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(this.text.trim())
                    root.tunnelStatus = d.status ?? "ERR"
                    root.tunnelCode = d.code ?? 0
                    root.tunnelState = d.state ?? "err"
                } catch (e) {}
            }
        }
    }

    // ── Localhost Listening Services (10s interval) ─────────────────────────
    Process {
        id: localServicesProc
        command: [root.scriptsDir + "/localhost_services.sh"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(this.text.trim())
                    root.localServices = Array.isArray(d.services) ? d.services : []
                } catch (e) {}
            }
        }
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        onTriggered: {
            gpuProc.running = false
            gpuProc.running = true
            sysProc.running = false
            sysProc.running = true
        }
    }

    Timer {
        interval: 10000
        running: true
        repeat: true
        onTriggered: {
            dockerProc.running = false
            dockerProc.running = true
            tunnelProc.running = false
            tunnelProc.running = true
            localServicesProc.running = false
            localServicesProc.running = true
        }
    }
}
