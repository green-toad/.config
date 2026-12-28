import QtQuick
import Quickshell
import Quickshell.Wayland
import "Widgets"
import "Services" as Services

// Рабочий стол: окно на весь экран на слое Bottom (выше обоев, НИЖЕ обычных
// окон; видно на всех рабочих столах). Здесь живут:
//   - большие часы - на каждом экране (бывший отдельный проект bigClock)
//   - заметки-пины - на первом экране (Widgets/PinNote.qml)
// Одно окно на экран вместо двух: полноэкранная прозрачная поверхность стоит
// заметной памяти, поэтому часы и заметки делят её.
// Мышь принимает только область под заметками, всё остальное - сквозное.
Scope {
    id: root

    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property string time: Qt.formatDateTime(clock.date, "hh\nmm")

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData

            readonly property bool hasPins: modelData === Quickshell.screens[0]

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            color: "transparent"
            exclusionMode: ExclusionMode.Ignore

            WlrLayershell.layer: WlrLayer.Bottom
            WlrLayershell.namespace: "arch-panel-desktop"
            // клавиатура - по клику на заметку
            WlrLayershell.keyboardFocus: hasPins ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

            readonly property var pinBounds: pins.item ? pins.item.bounds : ({ x: 0, y: 0, w: 0, h: 0 })

            mask: Region {
                x: win.pinBounds.x
                y: win.pinBounds.y
                width: win.pinBounds.w
                height: win.pinBounds.h
            }

            // --- большие часы (цвета палитры как раньше: color11 / контур color12) ---
            Text {
                anchors.left: parent.left
                anchors.leftMargin: win.screen.width / 25
                anchors.verticalCenter: parent.verticalCenter
                font.pixelSize: win.screen.width / 7
                text: root.time
                color: Services.Theme.colors.color11
                style: Text.Outline
                styleColor: Services.Theme.colors.color12
            }

            // --- заметки (только на первом экране) ---
            Loader {
                id: pins
                anchors.fill: parent
                active: win.hasPins
                sourceComponent: PinsScene {}
            }
        }
    }
}
