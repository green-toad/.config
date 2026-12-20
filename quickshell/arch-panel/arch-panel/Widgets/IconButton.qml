import QtQuick
import "../Services" as Services

// Квадратная кнопка с глифом (питание, перезагрузка). Цвета - из темы,
// на ховере глиф остаётся читаемым (раньше color13 на color7 ~2.5:1).
Rectangle {
    id: root

    property string glyph: ""
    property bool busy: false
    property color glyphColor: Services.Theme.fg
    signal clicked()

    implicitWidth: Services.Theme.px(37)
    implicitHeight: Services.Theme.px(37)
    radius: Services.Theme.px(10)
    color: mouse.pressed ? Services.Theme.controlPress
         : (mouse.containsMouse ? Services.Theme.controlHover : Services.Theme.control)

    Behavior on color { ColorAnimation { duration: 100 } }

    Text {
        anchors.centerIn: parent
        text: root.glyph
        font.family: Services.Theme.iconFont
        font.pixelSize: Services.Theme.px(14)
        color: root.glyphColor
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        enabled: !root.busy
        onClicked: root.clicked()
    }
}
