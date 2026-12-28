pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Метрики системы одним вызовом scripts/sysstat.sh (вместо россыпи процессов).
// GPU опрашивается только если видеокарта есть (Hardware) и значения кому-то
// нужны: в широком баре они видны всегда, в компактном - при открытом
// системном меню (PanelState.systemOpen).
Singleton {
    id: root

    // ---- CPU / RAM ------------------------------------------------------
    property real cpuUsage: 0          // 0..1
    property real cpuTemp: -1          // °C, -1 - нет датчика
    property real load1: 0
    property real ramUsage: 0          // 0..1
    property real ramUsedGb: 0
    property real ramTotalGb: 0
    property real swapUsage: 0
    property real swapTotalGb: 0

    // ---- диск / сеть / аптайм -----------------------------------------------
    property real diskUsage: 0
    property real diskUsedGb: 0
    property real diskTotalGb: 0
    property real netDown: 0           // байт/с
    property real netUp: 0
    property real uptimeSec: 0

    // ---- GPU --------------------------------------------------------------
    property string gpuState: "none"   // none | ok | asleep
    property string gpuName: ""
    property real gpuUsage: 0          // 0..1
    property real gpuTemp: -1
    property real gpuPower: -1         // Вт
    property real vramUsage: 0         // 0..1
    property real vramUsedGb: 0
    property real vramTotalGb: 0

    readonly property bool wantGpu: Hardware.hasGpu && (Profile.wide || PanelState.systemOpen)

    property real _prevIdle: 0
    property real _prevTotal: 0
    property real _prevRx: -1
    property real _prevTx: -1
    property real _prevTime: 0

    function parse(text) {
        const now = Date.now()
        let gpuSeen = false
        for (const line of text.split("\n")) {
            const p = line.trim().split(/\s+/)
            switch (p[0]) {
            case "cpu": {
                const v = p.slice(1).map(Number)
                const idle = v[3] + (v[4] || 0)
                const total = v.reduce((a, b) => a + b, 0)
                const dT = total - root._prevTotal
                if (root._prevTotal > 0 && dT > 0)
                    root.cpuUsage = Math.max(0, Math.min(1, 1 - (idle - root._prevIdle) / dT))
                root._prevIdle = idle
                root._prevTotal = total
                break
            }
            case "mem": {
                const t = Number(p[1]), a = Number(p[2]), st = Number(p[3]), sf = Number(p[4])
                if (t > 0) {
                    root.ramUsage = (t - a) / t
                    root.ramUsedGb = (t - a) / 1048576
                    root.ramTotalGb = t / 1048576
                }
                root.swapTotalGb = st / 1048576
                root.swapUsage = st > 0 ? (st - sf) / st : 0
                break
            }
            case "temp": {
                const t = Number(p[1])
                root.cpuTemp = t > 0 ? t / 1000 : -1
                break
            }
            case "load": root.load1 = Number(p[1]) || 0; break
            case "uptime": root.uptimeSec = Number(p[1]) || 0; break
            case "disk": {
                const u = Number(p[1]), t = Number(p[2])
                if (t > 0) {
                    root.diskUsage = u / t
                    root.diskUsedGb = u / 1073741824
                    root.diskTotalGb = t / 1073741824
                }
                break
            }
            case "net": {
                const rx = Number(p[1]), tx = Number(p[2])
                const dt = (now - root._prevTime) / 1000
                if (root._prevRx >= 0 && dt > 0.2) {
                    root.netDown = Math.max(0, (rx - root._prevRx) / dt)
                    root.netUp = Math.max(0, (tx - root._prevTx) / dt)
                }
                root._prevRx = rx
                root._prevTx = tx
                root._prevTime = now
                break
            }
            case "gpu": {
                gpuSeen = true
                if (p[1] === "asleep") {
                    root.gpuState = "asleep"
                    root.gpuUsage = 0
                    root.vramUsage = 0
                } else if (p.length >= 6) {
                    const util = Number(p[1]), vu = Number(p[2]), vt = Number(p[3])
                    root.gpuState = "ok"
                    root.gpuUsage = util >= 0 ? Math.min(1, util / 100) : 0
                    root.vramUsedGb = vu / 1024
                    root.vramTotalGb = vt / 1024
                    root.vramUsage = vt > 0 ? Math.min(1, vu / vt) : 0
                    root.gpuTemp = Number(p[4])
                    root.gpuPower = Number(p[5])
                    root.gpuName = p.slice(6).join(" ")
                }
                break
            }
            }
        }
        if (!gpuSeen && !root.wantGpu && root.gpuState === "ok") root.gpuState = "none"
    }

    function refresh() {
        if (!proc.running) proc.running = true
    }

    Process {
        id: proc
        command: ["bash", Hardware.localPath("../scripts/sysstat.sh"),
                  root.wantGpu ? Hardware.gpuVendor : "none"]
        stdout: StdioCollector { onStreamFinished: root.parse(text) }
    }

    Timer {
        interval: (Profile.wide || PanelState.systemOpen) ? 2000 : 10000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    // при открытии меню сразу свежие данные
    Connections {
        target: PanelState
        function onSystemOpenChanged() { if (PanelState.systemOpen) root.refresh() }
    }

    // ---- форматирование ---------------------------------------------------
    function fmtRate(b) {
        if (b >= 1048576) return (b / 1048576).toFixed(1) + " МБ/с"
        if (b >= 1024) return Math.round(b / 1024) + " КБ/с"
        return Math.round(b) + " Б/с"
    }
    function fmtGb(g) { return (g >= 100 ? Math.round(g) : g.toFixed(1)) + " ГБ" }
    function fmtUptime(s) {
        const d = Math.floor(s / 86400), h = Math.floor((s % 86400) / 3600), m = Math.floor((s % 3600) / 60)
        return d > 0 ? d + " д " + h + " ч" : (h > 0 ? h + " ч " + m + " м" : m + " м")
    }
}
