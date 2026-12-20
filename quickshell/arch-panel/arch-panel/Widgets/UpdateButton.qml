import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../Services" as Services

Rectangle {
    id: root

    property string scriptPath: Quickshell.env("HOME") + "/.config/scripts/genColor.sh"
    property bool running: updateProc.running

    implicitWidth: Services.Theme.px(150)
    implicitHeight: Services.Theme.px(37)
    radius: Services.Theme.px(10)
    color: mouseArea.pressed ? Services.Theme.controlPress
         : (mouseArea.containsMouse ? Services.Theme.controlHover : Services.Theme.control)

    Behavior on color { ColorAnimation { duration: 100 } }

    RowLayout {
        anchors.centerIn: parent
        spacing: Services.Theme.px(6)

        Text {
            text: root.running ? "\uF110" : "\uF021"
            font.family: Services.Theme.iconFont
            font.pixelSize: Services.Theme.px(13)
            color: Services.Theme.accent

            RotationAnimation on rotation {
                running: root.running
                loops: Animation.Infinite
                from: 0
                to: 360
                duration: 900
            }
        }

        Text {
            text: root.running ? "Обновление..." : "Обновить"
            color: Services.Theme.fg
            font.pixelSize: Services.Theme.px(12)
            font.bold: true
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        enabled: !root.running
        onClicked: updateProc.running = true
    }

    Process {
        id: updateProc
        command: ["bash", root.scriptPath]
    }
}
