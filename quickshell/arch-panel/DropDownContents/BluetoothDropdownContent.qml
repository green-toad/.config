import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell.Bluetooth
import "../Services" as Services

// Полноценная замена bluetoothctl: список устройств (спаренные/доступные),
// pair/connect/disconnect/forget, тумблер адаптера, discovery, батарея.
Item {
    id: root

    property var colors

    // 320/60 минус поля дропдауна: полный список или только заголовок с тумблером
    implicitHeight: Services.BluetoothService.enabled ? Services.Theme.px(300) : Services.Theme.px(40)

    onVisibleChanged: {
        if (visible) Services.BluetoothService.setDiscovering(true)
        else Services.BluetoothService.setDiscovering(false)
    }

    function stateLabel(dev) {
        if (dev.pairing) return "Сопряжение…"
        switch (dev.state) {
            case BluetoothDeviceState.Connecting: return "Подключение…"
            case BluetoothDeviceState.Disconnecting: return "Отключение…"
            case BluetoothDeviceState.Connected: return "Подключено"
            default: return dev.paired ? "Сопряжено" : "Доступно"
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Services.Theme.px(6)
        // --- header ---
        RowLayout {
            Layout.fillWidth: true
            spacing: Services.Theme.px(8)
            Text {
                text: "\uF294"
                font.family: "Symbols Nerd Font"
                font.pixelSize: Services.Theme.px(15)
                color: Services.BluetoothService.enabled ? Services.Theme.accent : Services.Theme.fgMuted
            }

            Text {
                Layout.fillWidth: true
                elide: Text.ElideRight
                font.pixelSize: Services.Theme.px(12)
                color: Services.Theme.fg
                text: {
                    if (!Services.BluetoothService.available) return "Адаптер не найден"
                    if (!Services.BluetoothService.enabled) return "Bluetooth выключен"
                    const n = Services.BluetoothService.connectedDevices.length
                    if (n === 1) return Services.BluetoothService.connectedDevices[0].name
                    if (n > 1) return n + " устройств подключено"
                    return Services.BluetoothService.discovering ? "Поиск устройств…" : "Не подключено"
                }
            }

            BusyIndicator {
                visible: Services.BluetoothService.discovering
                running: visible
                implicitWidth: Services.Theme.px(25)
                implicitHeight: Services.Theme.px(25)
            }

            // Switch {
            //     checked: Services.BluetoothService.enabled
            //     onToggled: Services.BluetoothService.setEnabled(checked)
            // }

            Rectangle {
                id: bluetoothButton

                implicitWidth: Services.Theme.px(27)
                implicitHeight: Services.Theme.px(27)
                radius: Services.Theme.px(13)
                color: mouseArea.pressed ? Services.Theme.controlPress
                     : (Services.BluetoothService.enabled ? Services.Theme.accent
                        : (mouseArea.containsMouse ? Services.Theme.controlHover : Services.Theme.control))

                Behavior on color { ColorAnimation { duration: 100 } }

                Text {
                    anchors.centerIn: parent
                    text: "\u{F293}"
                    font.family: "Symbols Nerd Font"
                    font.pixelSize: Services.Theme.px(17)
                    color: Services.BluetoothService.enabled ? Services.Theme.onAccent : Services.Theme.fgMuted
                }

                MouseArea {
                    id: mouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Services.BluetoothService.setEnabled(!Services.BluetoothService.enabled)
                }
            }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: Services.Theme.track }

        // --- список устройств ---
        ListView {
            id: devList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            visible: Services.BluetoothService.enabled
            model: Services.BluetoothService.sortedDevices
            spacing: Services.Theme.px(2)
            boundsBehavior: Flickable.StopAtBounds

            delegate: Rectangle {
                width: devList.width
                implicitHeight: Services.Theme.px(42)
                radius: Services.Theme.px(8)
                color: modelData.connected
                       ? Services.Theme.selection
                       : (rowHover.hovered ? Services.Theme.hover : "transparent")

                Behavior on color { ColorAnimation { duration: 100 } }

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: Services.Theme.px(8)
                    spacing: Services.Theme.px(8)
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Services.Theme.px(0)
                        Text {
                            Layout.fillWidth: true
                            text: modelData.name.length > 0 ? modelData.name : modelData.deviceName
                            color: Services.Theme.fg
                            font.pixelSize: Services.Theme.px(12)
                            elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true
                            text: root.stateLabel(modelData)
                            color: Services.Theme.fgDim
                            opacity: 0.65
                            font.pixelSize: Services.Theme.px(10)
                            elide: Text.ElideRight
                        }
                    }

                    Text {
                        visible: modelData.batteryAvailable
                        text: "\uF240 " + Math.round(modelData.battery * 100) + "%"
                        font.family: "Symbols Nerd Font"
                        font.pixelSize: Services.Theme.px(10)
                        color: Services.Theme.fgDim
                        opacity: 0.75
                    }

                    // Забыть — только для спаренных, по ховеру
                    Text {
                        visible: modelData.paired && rowHover.hovered
                        text: "\uF1F8"
                        font.family: "Symbols Nerd Font"
                        font.pixelSize: Services.Theme.px(11)
                        color: Services.Theme.crit
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -Services.Theme.px(5)
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Services.BluetoothService.forget(modelData)
                        }
                    }

                    // Основная кнопка действия: подключить/отключить/сопрячь
                    Rectangle {
                        implicitWidth: actionLabel.implicitWidth + Services.Theme.px(16)
                        implicitHeight: Services.Theme.px(24)
                        radius: Services.Theme.px(7)
                        color: actionArea.pressed ? Services.Theme.controlPress
                               : (actionArea.containsMouse ? Services.Theme.controlHover : Services.Theme.control)

                        Text {
                            id: actionLabel
                            anchors.centerIn: parent
                            font.pixelSize: Services.Theme.px(11)
                            color: Services.Theme.fg
                            text: {
                                if (modelData.connected) return "Отключить"
                                if (modelData.paired) return "Подключить"
                                return "Сопряжение"
                            }
                        }

                        MouseArea {
                            id: actionArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (modelData.connected)
                                    Services.BluetoothService.disconnectFrom(modelData)
                                else if (modelData.paired)
                                    Services.BluetoothService.connectTo(modelData)
                                else
                                    Services.BluetoothService.pair(modelData)
                            }
                        }
                    }
                }

                HoverHandler { id: rowHover }
            }

            Text {
                anchors.centerIn: parent
                visible: devList.count === 0 && Services.BluetoothService.enabled
                text: Services.BluetoothService.discovering ? "Поиск…" : "Устройства не найдены"
                color: Services.Theme.fgDim
                opacity: 0.6
                font.pixelSize: Services.Theme.px(12)
            }
        }
    }
}
