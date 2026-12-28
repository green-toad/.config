import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell.Networking
import "../Services" as Services

Item {
    id: root

    property var colors

    // 320/60 минус поля дропдауна: полный список или только заголовок с тумблером
    implicitHeight: Services.WifiService.wifiEnabled ? Services.Theme.px(300) : Services.Theme.px(40)

    property var expandedNetwork: null
    property string authError: ""

    onVisibleChanged: {
        if (visible) Services.WifiService.startScan()
        else {
            Services.WifiService.stopScan()
            expandedNetwork = null
        }
    }

    function signalIcon(s) {
        if (s > 0.75) return "\uF1EB"
        if (s > 0.5) return "\uF6AB"
        if (s > 0.25) return "\uF6AC"
        return "\uF6AD"
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Services.Theme.px(6)
        RowLayout {
            Layout.fillWidth: true
            spacing: Services.Theme.px(8)
            Text {
                text: "\uF1EB"
                font.family: "Symbols Nerd Font"
                font.pixelSize: Services.Theme.px(15)
                color: Services.WifiService.wifiEnabled ? Services.Theme.accent : Services.Theme.fgMuted
            }

            Text {
                Layout.fillWidth: true
                elide: Text.ElideRight
                font.pixelSize: Services.Theme.px(12)
                color: Services.Theme.fg
                text: {
                    if (!Services.WifiService.available) return "Адаптер не найден"
                    if (!Services.WifiService.wifiEnabled) return "Wi-Fi выключен"
                    if (Services.WifiService.connected) return Services.WifiService.ssid
                    return Services.WifiService.scanning ? "Поиск сетей…" : "Не подключено"
                }
            }

            BusyIndicator {
                visible: Services.WifiService.scanning
                running: visible
                implicitWidth: Services.Theme.px(25)
                implicitHeight: Services.Theme.px(25)
            }

            Text {
                text: "\uF021"
                font.family: "Symbols Nerd Font"
                font.pixelSize: Services.Theme.px(13)
                color: Services.Theme.fgDim
                opacity: rescanArea.containsMouse ? 1 : 0.7
                MouseArea {
                    id: rescanArea
                    anchors.fill: parent
                    anchors.margins: -Services.Theme.px(5)
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Services.WifiService.startScan()
                }
            }

            // Switch {
            //     enabled: Services.WifiService.wifiHardwareEnabled
            //     checked: Services.WifiService.wifiEnabled
            //     onToggled: Services.WifiService.setEnabled(checked)
            // }

            Rectangle {
                id: wifiButton

                implicitWidth: Services.Theme.px(24)
                implicitHeight: Services.Theme.px(24)
                radius: Services.Theme.px(11)
                color: mouseArea.pressed ? Services.Theme.controlPress
                     : (Services.WifiService.wifiEnabled ? Services.Theme.accent
                        : (mouseArea.containsMouse ? Services.Theme.controlHover : Services.Theme.control))

                Behavior on color { ColorAnimation { duration: 100 } }

                Text {
                    anchors.centerIn: parent
                    text: "\u{F1EB}"
                    font.family: "Symbols Nerd Font"
                    font.pixelSize: Services.Theme.px(13)
                    color: Services.WifiService.wifiEnabled ? Services.Theme.onAccent : Services.Theme.fgMuted
                }

                MouseArea {
                    id: mouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    enabled: Services.WifiService.wifiHardwareEnabled
                    onClicked: Services.WifiService.setEnabled(!Services.WifiService.wifiEnabled)
                }
            }
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: Services.Theme.track }

        ListView {
            id: netList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            visible: Services.WifiService.wifiEnabled
            model: Services.WifiService.sortedNetworks
            spacing: Services.Theme.px(2)
            boundsBehavior: Flickable.StopAtBounds

            delegate: ColumnLayout {
                width: netList.width
                spacing: Services.Theme.px(0)
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Services.Theme.px(38)
                    radius: Services.Theme.px(8)
                    color: modelData.connected
                           ? Services.Theme.selection
                           : (rowHover.hovered ? Services.Theme.hover : "transparent")

                    Behavior on color { ColorAnimation { duration: 100 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: Services.Theme.px(8)
                        spacing: Services.Theme.px(8)
                        Text {
                            text: root.signalIcon(modelData.signalStrength)
                            font.family: "Symbols Nerd Font"
                            font.pixelSize: Services.Theme.px(14)
                            color: Services.Theme.fgDim
                        }

                        Text {
                            Layout.fillWidth: true
                            text: modelData.name
                            color: Services.Theme.fg
                            font.pixelSize: Services.Theme.px(12)
                            elide: Text.ElideRight
                        }

                        Text {
                            visible: modelData.security !== WifiSecurityType.Open
                            text: "\uF023"
                            font.family: "Symbols Nerd Font"
                            font.pixelSize: Services.Theme.px(10)
                            color: Services.Theme.fgDim
                            opacity: 0.7
                        }

                        Text {
                            visible: modelData.connected
                            text: "\uF00C"
                            font.family: "Symbols Nerd Font"
                            font.pixelSize: Services.Theme.px(11)
                            color: Services.Theme.ok
                        }

                        Text {
                            visible: modelData.known && rowHover.hovered
                            text: "\uF1F8"
                            font.family: "Symbols Nerd Font"
                            font.pixelSize: Services.Theme.px(11)
                            color: Services.Theme.crit
                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -Services.Theme.px(5)
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    Services.WifiService.forget(modelData)
                                    if (root.expandedNetwork === modelData)
                                        root.expandedNetwork = null
                                }
                            }
                        }
                    }

                    HoverHandler { id: rowHover }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.authError = ""
                            if (modelData.connected) {
                                Services.WifiService.disconnectFrom(modelData)
                                root.expandedNetwork = null
                            } else if (modelData.known || modelData.security === WifiSecurityType.Open) {
                                Services.WifiService.connectTo(modelData)
                                root.expandedNetwork = null
                            } else {
                                root.expandedNetwork = (root.expandedNetwork === modelData) ? null : modelData
                            }
                        }
                    }

                    Connections {
                        target: modelData
                        function onConnectionFailed(reason) {
                            root.authError = "Не удалось подключиться"
                            root.expandedNetwork = modelData
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: Services.Theme.px(10)
                    Layout.rightMargin: Services.Theme.px(4)
                    Layout.topMargin: Services.Theme.px(4)
                    Layout.bottomMargin: Services.Theme.px(4)
                    visible: root.expandedNetwork === modelData
                    spacing: Services.Theme.px(6)
                    TextField {
                        id: pwField
                        Layout.fillWidth: true
                        placeholderText: root.authError.length > 0 ? root.authError : "Пароль"
                        echoMode: TextInput.Password
                        color: Services.Theme.fgDim
                        placeholderTextColor: root.authError.length > 0 ? Services.Theme.crit : Services.Theme.fgMuted
                        background: Rectangle {
                            implicitHeight: Services.Theme.px(30)
                            radius: Services.Theme.px(8)
                            color: Services.Theme.well
                            border.color: Services.Theme.track
                            border.width: 1
                        }
                        onVisibleChanged: if (visible) { text = ""; forceActiveFocus() }
                        onAccepted: {
                            root.authError = ""
                            Services.WifiService.connectWithPassword(modelData, text)
                        }
                    }

                    Text {
                        text: "\uF00C"
                        font.family: "Symbols Nerd Font"
                        color: Services.Theme.ok
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -Services.Theme.px(6)
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.authError = ""
                                Services.WifiService.connectWithPassword(modelData, pwField.text)
                            }
                        }
                    }

                    Text {
                        text: "\uF00D"
                        font.family: "Symbols Nerd Font"
                        color: Services.Theme.crit
                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -Services.Theme.px(6)
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.expandedNetwork = null
                        }
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: netList.count === 0 && Services.WifiService.wifiEnabled && !Services.WifiService.scanning
                text: "Сети не найдены"
                color: Services.Theme.fgDim
                opacity: 0.6
                font.pixelSize: Services.Theme.px(12)
            }
        }
    }
}
