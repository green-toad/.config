import QtQuick
import QtQuick.Layouts
import "../Services" as Services

// Громкость: кнопка mute, слайдер, проценты.
RowLayout {
    id: root
    spacing: Services.Theme.px(8)

    Item {
        Layout.preferredWidth: Services.Theme.px(22)
        Layout.preferredHeight: Services.Theme.px(22)

        Text {
            anchors.centerIn: parent
            text: Services.AudioService.muted ? "\uF026" : "\uF028"
            font.family: Services.Theme.iconFont
            font.pixelSize: Services.Theme.px(14)
            color: Services.AudioService.muted ? Services.Theme.crit : Services.Theme.fgDim
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: Services.AudioService.toggleMute()
        }
    }

    StyledSlider {
        Layout.fillWidth: true
        from: 0
        to: 1.5
        value: Services.AudioService.volume
        onMoved: Services.AudioService.setVolume(value)
    }

    Text {
        text: Math.round(Services.AudioService.volume * 100) + "%"
        color: Services.Theme.fg
        font.pixelSize: Services.Theme.px(11)
        Layout.preferredWidth: Services.Theme.px(36)
        horizontalAlignment: Text.AlignRight
    }
}
