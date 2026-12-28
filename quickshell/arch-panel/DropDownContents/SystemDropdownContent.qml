import QtQuick
import QtQuick.Layouts
import "../Widgets"
import "../Services" as Services

// Системный монитор. Состав подстраивается под машину:
//   - GPU и VRAM есть только там, где есть видеокарта
//   - батарея - только где есть батарея
// Питание/перезагрузка/обновление цветов/зона картинки - как раньше.
Item {
    id: root

    property var colors      // оставлено для совместимости, цвета берутся из Theme
    readonly property var u: Services.SystemUsage
    readonly property bool gpuOn: Services.Hardware.hasGpu
    readonly property bool gpuAwake: gpuOn && u.gpuState === "ok"

    implicitHeight: col.implicitHeight

    onVisibleChanged: Services.PanelState.systemOpen = visible
    Component.onDestruction: Services.PanelState.systemOpen = false

    function temp(t) { return t > 0 ? Math.round(t) + "°C" : "" }

    ColumnLayout {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Services.Theme.px(10)

        // ---- кольца ------------------------------------------------------
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Services.Theme.px(14)

            CircularGauge {
                Layout.alignment: Qt.AlignTop
                value: root.u.cpuUsage
                label: "CPU"
                subLabel: root.temp(root.u.cpuTemp)
            }
            CircularGauge {
                Layout.alignment: Qt.AlignTop
                value: root.u.ramUsage
                label: "RAM"
                subLabel: root.u.ramUsedGb.toFixed(1) + " ГБ"
            }
            CircularGauge {
                visible: root.gpuOn
                Layout.alignment: Qt.AlignTop
                value: root.u.gpuUsage
                label: "GPU"
                centerText: root.gpuAwake ? "" : "—"
                subLabel: root.gpuAwake ? root.temp(root.u.gpuTemp) : "спит"
            }
            CircularGauge {
                visible: root.gpuOn
                Layout.alignment: Qt.AlignTop
                value: root.u.vramUsage
                label: "VRAM"
                centerText: root.gpuAwake ? "" : "—"
                subLabel: root.gpuAwake ? root.u.vramUsedGb.toFixed(1) + " ГБ" : ""
            }
        }

        // ---- плитки с подробностями -------------------------------------------
        GridLayout {
            Layout.fillWidth: true
            columns: Services.Profile.wide ? 3 : 2
            columnSpacing: Services.Theme.px(6)
            rowSpacing: Services.Theme.px(6)

            StatTile {
                label: "Процессор"
                value: (root.u.cpuTemp > 0 ? root.temp(root.u.cpuTemp) + " · " : "")
                       + "load " + root.u.load1.toFixed(2)
                valueColor: root.u.cpuTemp >= 85 ? Services.Theme.crit
                          : (root.u.cpuTemp >= 75 ? Services.Theme.warn : Services.Theme.fg)
            }
            StatTile {
                label: "Память"
                value: root.u.ramUsedGb.toFixed(1) + " / " + root.u.ramTotalGb.toFixed(1) + " ГБ"
            }
            StatTile {
                visible: root.u.swapTotalGb > 0.05
                label: "Swap"
                value: Math.round(root.u.swapUsage * 100) + "% из " + root.u.swapTotalGb.toFixed(1) + " ГБ"
                valueColor: Services.Theme.level(root.u.swapUsage)
            }
            StatTile {
                visible: root.gpuOn
                label: root.gpuAwake && root.u.gpuName.length > 0 ? "GPU · " + root.u.gpuName : "GPU"
                value: {
                    if (!root.gpuAwake) return "спит (режим энергосбережения)"
                    const parts = []
                    if (root.u.gpuTemp > 0) parts.push(root.temp(root.u.gpuTemp))
                    if (root.u.gpuPower > 0) parts.push(Math.round(root.u.gpuPower) + " Вт")
                    return parts.length > 0 ? parts.join(" · ") : Math.round(root.u.gpuUsage * 100) + "%"
                }
                valueColor: root.u.gpuTemp >= 85 ? Services.Theme.crit
                          : (root.u.gpuTemp >= 75 ? Services.Theme.warn : Services.Theme.fg)
            }
            StatTile {
                visible: root.gpuAwake
                label: "Видеопамять"
                value: root.u.vramUsedGb.toFixed(1) + " / " + root.u.vramTotalGb.toFixed(1) + " ГБ"
                valueColor: Services.Theme.level(root.u.vramUsage)
            }
            StatTile {
                label: "Диск /"
                value: Services.SystemUsage.fmtGb(root.u.diskUsedGb) + " / " + Services.SystemUsage.fmtGb(root.u.diskTotalGb)
                valueColor: Services.Theme.level(root.u.diskUsage)
            }
            StatTile {
                label: "Сеть"
                value: "↓ " + Services.SystemUsage.fmtRate(root.u.netDown) + "  ↑ " + Services.SystemUsage.fmtRate(root.u.netUp)
            }
            StatTile {
                label: "Аптайм"
                value: Services.SystemUsage.fmtUptime(root.u.uptimeSec)
            }
        }

        // ---- батарея (только на устройствах с батареей) -----------------------
        QuickStatusRow {
            Layout.fillWidth: true
        }

        // ---- действия -------------------------------------------------------
        RowLayout {
            Layout.fillWidth: true
            spacing: Services.Theme.px(8)

            UpdateButton { Layout.fillWidth: true }
            RebootButton {}
            PowerButton {}
        }

        ImageDropZone {
            Layout.fillWidth: true
            Layout.preferredHeight: Services.Theme.px(54)
        }
    }
}
