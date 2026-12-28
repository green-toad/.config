import QtQuick
import QtQuick.Layouts
import "../Services" as Services

// Батарея в системном меню. Показывается только там, где она есть
// (на ПК блока нет совсем - раньше он выводил заглушку "От сети").
RowLayout {
    id: root
    spacing: Services.Theme.px(8)
    visible: Services.BatteryService.available

    readonly property color levelColor: Services.Theme.batteryLevel(Services.BatteryService.percent)

    Text {
        text: Services.BatteryService.glyph()
        font.family: Services.Theme.iconFont
        font.pixelSize: Services.Theme.px(14)
        color: root.levelColor
        Layout.preferredWidth: Services.Theme.px(18)
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: Services.Theme.px(16)
        color: Services.Theme.well
        radius: Services.Theme.px(4)
        clip: true

        Rectangle {
            x: Services.Theme.px(2)
            y: Services.Theme.px(2)
            width: Math.max(0, (parent.width - Services.Theme.px(4)) * Services.BatteryService.percent)
            height: parent.height - Services.Theme.px(4)
            radius: Services.Theme.px(3)
            color: root.levelColor
            Behavior on width { NumberAnimation { duration: 200 } }
        }
    }

    Text {
        text: Math.round(Services.BatteryService.percent * 100) + "%"
        color: Services.Theme.fg
        font.pixelSize: Services.Theme.px(12)
        font.bold: true
        Layout.preferredWidth: Services.Theme.px(40)
        horizontalAlignment: Text.AlignRight
    }

    Text {
        visible: text.length > 0
        text: {
            const left = Services.BatteryService.fmtLeft()
            if (Services.BatteryService.full) return "заряжена"
            if (left.length === 0) return Services.BatteryService.charging ? "заряжается" : ""
            return (Services.BatteryService.charging ? "до полной " : "осталось ") + left
        }
        color: Services.Theme.fgDim
        font.pixelSize: Services.Theme.px(10)
    }
}
