import QtQuick
import "../Services" as Services

// Живые показатели прямо в баре (только широкий режим): CPU / RAM и, если
// в машине есть видеокарта, GPU / VRAM. Модуль GPU сам не появляется на
// устройствах без дискретной видеокарты.
Item {
    id: root

    property int barHeight: Services.Theme.px(30)
    readonly property var u: Services.SystemUsage

    width: row.width + Services.Theme.px(20)
    height: barHeight

    component Stat: Row {
        id: stat
        property string label
        property string value
        property string sample: "100%"      // самое широкое значение - резервирует место
        property color valueColor: Services.Theme.fg
        spacing: Services.Theme.px(4)

        Text {
            text: stat.label
            color: Services.Theme.fgMuted
            font.pixelSize: Services.Theme.px(10)
            font.bold: true
            anchors.baseline: val.baseline
        }
        Text {
            id: val
            text: stat.value
            color: stat.valueColor
            font.pixelSize: Services.Theme.px(12)
            font.bold: true
            // ширина по образцу: числа меняются, а панель - нет
            width: Math.max(implicitWidth, metrics.width)
            TextMetrics { id: metrics; font: val.font; text: stat.sample }
        }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Services.Theme.px(14)

        Stat {
            label: "CPU"
            value: Math.round(root.u.cpuUsage * 100) + "%"
            valueColor: Services.Theme.level(root.u.cpuUsage)
        }
        Stat {
            label: "RAM"
            value: Math.round(root.u.ramUsage * 100) + "%"
            valueColor: Services.Theme.level(root.u.ramUsage)
        }
        Stat {
            visible: Services.Hardware.hasGpu && root.u.gpuState === "ok"
            label: "GPU"
            value: Math.round(root.u.gpuUsage * 100) + "%"
            valueColor: Services.Theme.level(root.u.gpuUsage)
        }
        Stat {
            visible: Services.Hardware.hasGpu && root.u.gpuState === "ok"
            label: "VRAM"
            sample: "00.0/00G"
            value: root.u.vramUsedGb.toFixed(1) + "/" + Math.round(root.u.vramTotalGb) + "G"
            valueColor: Services.Theme.level(root.u.vramUsage)
        }
        Stat {
            visible: root.u.cpuTemp > 0
            label: "TEMP"
            sample: "100°"
            value: Math.round(root.u.cpuTemp) + "°"
            valueColor: root.u.cpuTemp >= 85 ? Services.Theme.crit
                       : (root.u.cpuTemp >= 75 ? Services.Theme.warn : Services.Theme.fg)
        }
    }
}
