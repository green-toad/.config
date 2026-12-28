import QtQuick
import QtQuick.Layouts
import "../Services" as Services

// Плитка "подпись / значение" для системного монитора.
Rectangle {
    id: root

    property string label: ""
    property string value: ""
    property color valueColor: Services.Theme.fg

    Layout.fillWidth: true
    implicitHeight: Services.Theme.px(38)
    radius: Services.Theme.px(8)
    color: Services.Theme.well

    Column {
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Services.Theme.px(9)
        anchors.rightMargin: Services.Theme.px(6)
        spacing: Services.Theme.px(1)

        Text {
            width: parent.width
            text: root.label
            elide: Text.ElideRight
            color: Services.Theme.fgMuted
            font.pixelSize: Services.Theme.px(10)
        }
        Text {
            width: parent.width
            text: root.value
            elide: Text.ElideRight
            color: root.valueColor
            font.pixelSize: Services.Theme.px(12)
            font.bold: true
        }
    }
}
