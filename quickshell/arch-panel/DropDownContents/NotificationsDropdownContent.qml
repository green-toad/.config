import QtQuick
import QtQuick.Layouts
import "../Widgets"
import "../Services" as Services

// История уведомлений: список, "не беспокоить", очистка.
Item {
    id: root

    property var colors
    readonly property real listMax: Services.Theme.px(400)
    readonly property bool empty: Services.NotificationService.count === 0

    implicitHeight: col.implicitHeight

    ColumnLayout {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Services.Theme.px(8)

        RowLayout {
            Layout.fillWidth: true
            spacing: Services.Theme.px(8)

            Text {
                Layout.fillWidth: true
                text: "Уведомления" + (root.empty ? "" : "  ·  " + Services.NotificationService.count)
                color: Services.Theme.fg
                font.pixelSize: Services.Theme.px(13)
                font.bold: true
            }

            // не беспокоить
            Rectangle {
                implicitWidth: dndRow.implicitWidth + Services.Theme.px(16)
                implicitHeight: Services.Theme.px(26)
                radius: Services.Theme.px(8)
                color: Services.NotificationService.dnd ? Services.Theme.accent
                     : (dndArea.containsMouse ? Services.Theme.controlHover : Services.Theme.control)

                Row {
                    id: dndRow
                    anchors.centerIn: parent
                    spacing: Services.Theme.px(6)
                    Text {
                        text: Services.NotificationService.dnd ? "\uF1F6" : "\uF0F3"
                        font.family: Services.Theme.iconFont
                        font.pixelSize: Services.Theme.px(11)
                        color: Services.NotificationService.dnd ? Services.Theme.onAccent : Services.Theme.fg
                    }
                    Text {
                        text: "Не беспокоить"
                        font.pixelSize: Services.Theme.px(11)
                        color: Services.NotificationService.dnd ? Services.Theme.onAccent : Services.Theme.fg
                    }
                }
                MouseArea {
                    id: dndArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Services.NotificationService.toggleDnd()
                }
            }

            Rectangle {
                visible: !root.empty
                implicitWidth: clearLabel.implicitWidth + Services.Theme.px(16)
                implicitHeight: Services.Theme.px(26)
                radius: Services.Theme.px(8)
                color: clearArea.containsMouse ? Services.Theme.controlHover : Services.Theme.control

                Text {
                    id: clearLabel
                    anchors.centerIn: parent
                    text: "Очистить"
                    font.pixelSize: Services.Theme.px(11)
                    color: Services.Theme.fg
                }
                MouseArea {
                    id: clearArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Services.NotificationService.clearAll()
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Services.Theme.track
        }

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: root.empty ? Services.Theme.px(64)
                                    : Math.min(flick.contentHeight, root.listMax)

            Text {
                anchors.centerIn: parent
                visible: root.empty
                text: Services.NotificationService.dnd ? "Нет уведомлений · режим «не беспокоить»" : "Нет уведомлений"
                color: Services.Theme.fgMuted
                font.pixelSize: Services.Theme.px(12)
            }

            Flickable {
                id: flick
                anchors.fill: parent
                visible: !root.empty
                clip: true
                contentWidth: width
                contentHeight: cards.implicitHeight
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: cards
                    width: flick.width
                    spacing: Services.Theme.px(6)

                    Repeater {
                        model: Services.NotificationService.historyList
                        delegate: NotificationCard {
                            required property var modelData
                            width: cards.width
                            notif: modelData
                        }
                    }
                }
            }
        }
    }
}
