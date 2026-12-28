import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import "../Services" as Services

Row {
    id: root
    spacing: Services.Theme.px(10)

    readonly property var hyprWorkspaces: Hyprland.workspaces
    readonly property int activeId: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
    property int visibleCount: 10

    Repeater {
        model: root.visibleCount

        delegate: Rectangle {
            id: dot
            required property int index
            readonly property int wsId: index + 1
            readonly property bool active: wsId === root.activeId
            readonly property bool exists: {
                for (let i = 0; i < root.hyprWorkspaces.values.length; i++) {
                    if (root.hyprWorkspaces.values[i].id === wsId) return true
                }
                return false
            }

            width: active ? Services.Theme.px(18) : Services.Theme.px(8)
            height: Services.Theme.px(8)
            radius: height / 2
            // раньше пустые рабочие столы красились в color0 - почти чёрный
            // на тёмной панели; теперь читаемые оттенки темы
            color: active ? Services.Theme.accent
                 : (exists ? Services.Theme.fgMuted : Services.Theme.track)

            Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 140 } }

            MouseArea {
                anchors.fill: parent
                anchors.margins: -Services.Theme.px(3)
                cursorShape: Qt.PointingHandCursor
                onClicked: Hyprland.dispatch("workspace " + dot.wsId)
            }
        }
    }
}
