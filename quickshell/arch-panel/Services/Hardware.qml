pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Что за машина: ноутбук/ПК, есть ли дискретная видеокарта, проводной линк.
// Данные даёт scripts/hw-probe.sh (читает только sysfs, ничего не будит).
// Батарея, wifi-адаптер и bluetooth-адаптер определяются своими сервисами
// (UPower / NetworkManager / BlueZ), здесь - то, чего у них нет.
Singleton {
    id: root

    function localPath(rel) {
        return decodeURIComponent(Qt.resolvedUrl(rel).toString().replace(/^file:\/\//, ""))
    }

    property string chassis: "unknown"      // laptop | desktop | unknown
    property string gpuVendor: "none"       // nvidia | amd | none
    property bool wiredLink: false          // кабель воткнут и линк поднят
    property bool wiredHw: false
    property bool probed: false

    readonly property bool hasGpu: gpuVendor !== "none"
    readonly property bool isLaptop: chassis === "laptop" || BatteryService.available
    readonly property bool isDesktop: !isLaptop

    function apply(text) {
        const m = {}
        for (const line of text.split("\n")) {
            const i = line.indexOf("=")
            if (i > 0) m[line.slice(0, i)] = line.slice(i + 1).trim()
        }
        chassis = m.chassis || "unknown"
        gpuVendor = m.gpu || "none"
        wiredLink = m.wired === "1"
        wiredHw = m.wired_hw === "1"
        probed = true
    }

    function probe() {
        if (!proc.running) proc.running = true
    }

    Process {
        id: proc
        command: ["bash", root.localPath("../scripts/hw-probe.sh")]
        stdout: StdioCollector { onStreamFinished: root.apply(text) }
    }

    // линк по кабелю может появиться/пропасть
    Timer {
        interval: 15000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.probe()
    }
}
