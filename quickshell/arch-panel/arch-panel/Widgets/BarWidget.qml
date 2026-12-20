import QtQuick
import Quickshell
import "../Services" as Services

// Виджет бара по имени. Наведение на любой виджет с дропдауном открывает его
// (см. Services/Modules.dropdownFor). Если модуль не нужен устройству
// (Modules.available) - виджет скрыт и не занимает места.
// Чтобы добавить новый тип: Component + case в pickComponent() + имя в
// Services/Modules.qml.
Item {
    id: root

    property string type: ""
    property int barHeight: Services.Theme.px(30)

    // (имя дропдауна, элемент-якорь)
    signal openDropdown(string name, Item anchorItem)

    readonly property bool available: Services.Modules.available(type)
    readonly property string dropdownName: Services.Modules.dropdownFor(type)

    visible: available
    width: available && loader.item ? loader.item.width : 0
    height: barHeight

    function pickComponent(t) {
        switch (t) {
            case "logo": return logoComp
            case "network": case "bluetooth": case "audio": return iconComp
            case "nowplaying": return nowPlayingComp
            case "workspaces": return workspacesComp
            case "tray": return trayComp
            case "notifications": return bellComp
            case "pin": return pinComp
            case "battery": return batteryComp
            case "clock": return clockComp
            default: return unknownComp
        }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: Services.Theme.px(3)
        radius: Services.Theme.px(8)
        color: Services.Theme.hover
        opacity: hover.hovered && root.dropdownName !== "" ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 120 } }
    }

    Loader {
        id: loader
        anchors.verticalCenter: parent.verticalCenter
        sourceComponent: root.pickComponent(root.type)
    }

    HoverHandler {
        id: hover
        enabled: root.dropdownName !== ""
        onHoveredChanged: if (hovered) root.openDropdown(root.dropdownName, root)
    }

    // ------------------------------------------------------------ иконки
    Component {
        id: iconComp
        BarIcon {
            barHeight: root.barHeight
            glyphSize: 14
            glyph: {
                switch (root.type) {
                    case "network": return Services.Modules.wifiShown ? wifiGlyph() : "\uF0E8"
                    case "bluetooth": return "\uF294"
                    default: return Services.AudioService.muted ? "\uF026" : "\uF028"
                }
            }
            glyphColor: {
                switch (root.type) {
                    case "network":
                        if (!Services.Modules.wifiShown) return Services.Hardware.wiredLink ? Services.Theme.fgDim : Services.Theme.fgMuted
                        return Services.WifiService.wifiEnabled ? Services.Theme.fgDim : Services.Theme.fgMuted
                    case "bluetooth": return Services.BluetoothService.enabled ? Services.Theme.fgDim : Services.Theme.fgMuted
                    default: return Services.AudioService.muted ? Services.Theme.fgMuted : Services.Theme.fgDim
                }
            }

            function wifiGlyph() {
                const s = Services.WifiService.signalStrength
                if (!Services.WifiService.connected || s > 0.75) return "\uF1EB"
                if (s > 0.5) return "\uF6AB"
                if (s > 0.25) return "\uF6AC"
                return "\uF6AD"
            }
        }
    }

    // Логотип и показатели - ОДНА область наведения и один дропдаун
    // (раньше их было два, и меню прыгало при переходе между ними).
    Component {
        id: logoComp
        Row {
            BarIcon {
                barHeight: root.barHeight
                glyphSize: 16
                glyph: "\uF303"
            }
            BarStats {
                visible: Services.Profile.wide
                barHeight: root.barHeight
            }
        }
    }
    Component { id: nowPlayingComp; NowPlaying { barHeight: root.barHeight } }
    Component { id: workspacesComp; Workspaces {} }
    Component { id: trayComp; SysTray {} }

    // ---------------------------------------------------------- колокольчик
    Component {
        id: bellComp
        Item {
            width: Services.Theme.px(40)
            height: root.barHeight

            Text {
                anchors.centerIn: parent
                text: Services.NotificationService.dnd ? "\uF1F6" : "\uF0F3"
                font.family: Services.Theme.iconFont
                font.pixelSize: Services.Theme.px(14)
                color: Services.NotificationService.count > 0 ? Services.Theme.fg : Services.Theme.fgDim
            }

            Rectangle {
                visible: Services.NotificationService.count > 0
                width: Services.Theme.px(7)
                height: width
                radius: width / 2
                color: Services.Theme.accent
                x: parent.width / 2 + Services.Theme.px(3)
                y: parent.height / 2 - Services.Theme.px(11)
            }
        }
    }

    // ------------------------------------------------- кнопка "новая заметка"
    Component {
        id: pinComp
        Item {
            width: Services.Theme.px(40)
            height: root.barHeight

            Rectangle {
                anchors.fill: parent
                anchors.margins: Services.Theme.px(3)
                radius: Services.Theme.px(8)
                color: Services.Theme.hover
                opacity: pinMouse.containsMouse ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 120 } }
            }

            Text {
                anchors.centerIn: parent
                text: "\uF08D"
                font.family: Services.Theme.iconFont
                font.pixelSize: Services.Theme.px(14)
                color: pinMouse.containsMouse ? Services.Theme.fg : Services.Theme.fgDim
                // булавка "наклоняется" на наведении и вдавливается при клике
                rotation: pinMouse.containsMouse ? -20 : 0
                scale: pinMouse.pressed ? 0.78 : 1
                Behavior on rotation { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                Behavior on scale { NumberAnimation { duration: 90 } }
            }

            MouseArea {
                id: pinMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Services.PinService.create()
            }
        }
    }

    // ------------------------------------------------------------ батарея
    Component {
        id: batteryComp
        Row {
            spacing: Services.Theme.px(6)
            leftPadding: Services.Theme.px(8)
            rightPadding: Services.Theme.px(8)

            Text {
                text: Services.BatteryService.glyph()
                font.family: Services.Theme.iconFont
                font.pixelSize: Services.Theme.px(13)
                color: Services.Theme.batteryLevel(Services.BatteryService.percent)
            }
            Text {
                text: Math.round(Services.BatteryService.percent * 100) + "%"
                font.pixelSize: Services.Theme.px(12)
                color: Services.BatteryService.percent < 0.15 && !Services.BatteryService.charging
                       ? Services.Theme.crit : Services.Theme.fgDim
            }
        }
    }

    // --------------------------------------------------------------- часы
    Component {
        id: clockComp
        Text {
            leftPadding: Services.Theme.px(10)
            rightPadding: Services.Theme.px(12)
            text: Qt.formatDateTime(clock.date, Services.Profile.wide ? "ddd d MMM   HH:mm" : "HH:mm")
            font.pixelSize: Services.Theme.px(12)
            font.bold: true
            color: Services.Theme.fg
            SystemClock { id: clock; precision: SystemClock.Minutes }
        }
    }

    Component {
        id: unknownComp
        Text {
            leftPadding: Services.Theme.px(8)
            rightPadding: Services.Theme.px(8)
            text: "?" + root.type
            font.pixelSize: Services.Theme.px(11)
            color: Services.Theme.crit
        }
    }
}
