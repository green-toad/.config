import QtQuick
import QtQuick.Controls
import "../Services" as Services

// Общий слайдер в стиле панели (громкость, перемотка трека).
Slider {
    id: control

    property color fillColor: Services.Theme.accent

    implicitHeight: Services.Theme.px(18)

    background: Rectangle {
        x: control.leftPadding
        y: control.topPadding + control.availableHeight / 2 - height / 2
        width: control.availableWidth
        height: Services.Theme.px(6)
        radius: height / 2
        color: Services.Theme.track
        opacity: control.enabled ? 1 : 0.5

        Rectangle {
            width: control.visualPosition * parent.width
            height: parent.height
            radius: parent.radius
            color: control.fillColor
        }
    }

    handle: Rectangle {
        x: control.leftPadding + control.visualPosition * (control.availableWidth - width)
        y: control.topPadding + control.availableHeight / 2 - height / 2
        width: Services.Theme.px(12)
        height: width
        radius: width / 2
        color: Services.Theme.fg
        visible: control.enabled
    }
}
