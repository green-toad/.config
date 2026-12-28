import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import "../Services" as Services

// Иконки трея, перекрашенные под палитру панели. ЛКМ - активировать,
// СКМ - вторичное действие, ПКМ - меню приложения: оно рисуется не отдельным
// окном, а выпадающей частью панели (DropDownContents/TrayMenuDropdownContent).
RowLayout {
    id: root
    spacing: Services.Theme.px(4)

    property bool monochrome: true
    property color tint: Services.Theme.fgDim
    // 0..1: насколько сильно закрашивать (1 = чистый силуэт одного цвета)
    property real tintStrength: 0.85

    Repeater {
        model: SystemTray.items

        delegate: Item {
            id: trayItem
            required property SystemTrayItem modelData

            readonly property bool menuOpen: Services.PanelState.trayItem === modelData
                                             && Services.PanelState.trayMenuVisible

            implicitWidth: Services.Theme.px(26)
            implicitHeight: Services.Theme.px(26)

            Rectangle {
                anchors.fill: parent
                radius: Services.Theme.px(7)
                color: Services.Theme.fg
                opacity: (hover.hovered || trayItem.menuOpen) ? 0.16 : 0
                Behavior on opacity { NumberAnimation { duration: 120 } }
            }

            IconImage {
                anchors.centerIn: parent
                width: Services.Theme.px(18)
                height: Services.Theme.px(18)
                source: trayItem.modelData.icon
                asynchronous: true

                layer.enabled: root.monochrome
                layer.effect: MultiEffect {
                    saturation: -1.0
                    brightness: 0.2
                    colorization: root.tintStrength
                    colorizationColor: root.tint
                }
            }

            // HoverHandler вместо MouseArea{hoverEnabled}: MouseArea "съедает"
            // hover, и полоска панели под треем считала, что курсор ушёл.
            HoverHandler {
                id: hover
                cursorShape: Qt.PointingHandCursor
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

                onClicked: mouse => {
                    if (mouse.button === Qt.LeftButton) {
                        if (trayItem.modelData.onlyMenu && trayItem.modelData.hasMenu)
                            Services.PanelState.trayMenuRequested(trayItem.modelData, trayItem)
                        else
                            trayItem.modelData.activate()
                    } else if (mouse.button === Qt.MiddleButton) {
                        trayItem.modelData.secondaryActivate()
                    } else if (mouse.button === Qt.RightButton) {
                        if (trayItem.modelData.hasMenu)
                            Services.PanelState.trayMenuRequested(trayItem.modelData, trayItem)
                    }
                }
            }
        }
    }
}
