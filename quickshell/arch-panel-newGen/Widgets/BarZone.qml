import QtQuick
import "../Services" as Services

// Зона бара (left / center / right): ряд виджетов. Состав зоны задан в
// Services/Modules.qml, а каждый виджет сам скрывается, если устройству
// он не нужен (нет батареи, нет wifi-адаптера, нет видеокарты...).
Row {
    id: root

    property var model: []
    property string zone: "left"
    property int barHeight: Services.Theme.px(30)

    signal openDropdown(string name, Item anchorItem, string zone)

    height: barHeight
    spacing: Services.Theme.px(1)

    Repeater {
        model: root.model
        delegate: BarWidget {
            required property string modelData
            type: modelData
            barHeight: root.barHeight
            onOpenDropdown: (name, item) => root.openDropdown(name, item, root.zone)
        }
    }
}
