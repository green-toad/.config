import QtQuick
import Quickshell
import Quickshell.Io
import "../Services" as Services

// Зона для картинки: скидываешь файл - запускается genStatColor.sh.
Rectangle {
    id: root

    property string scriptPath: Quickshell.env("HOME") + "/.config/scripts/genStatColor.sh"

    property bool hovering: false
    property string lastFile: ""
    property string statusText: "Перетащите изображение сюда"

    color: hovering ? Services.Theme.wellHover : Services.Theme.well
    radius: Services.Theme.px(10)
    border.width: Services.Theme.px(2)
    border.color: hovering ? Services.Theme.accent : Services.Theme.track

    Behavior on color { ColorAnimation { duration: 120 } }
    Behavior on border.color { ColorAnimation { duration: 120 } }

    Row {
        anchors.centerIn: parent
        spacing: Services.Theme.px(10)
        width: Math.min(implicitWidth, parent.width - Services.Theme.px(16))

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "\uF03E"
            font.family: Services.Theme.iconFont
            font.pixelSize: Services.Theme.px(20)
            color: Services.Theme.accent
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, root.width - Services.Theme.px(60))
            elide: Text.ElideRight
            text: root.statusText
            color: Services.Theme.fgDim
            font.pixelSize: Services.Theme.px(11)
        }
    }

    DropArea {
        anchors.fill: parent
        onEntered: drag => {
            root.hovering = true
            Services.PanelState.dragging = true
        }
        onExited: {
            root.hovering = false
            Services.PanelState.dragging = false
        }

        onDropped: drop => {
            root.hovering = false
            Services.PanelState.dragging = false
            let path = ""
            if (drop.hasUrls && drop.urls.length > 0) {
                path = decodeURIComponent(drop.urls[0].toString().replace("file://", ""))
            } else if (drop.hasText) {
                path = drop.text.trim()
            }

            if (path.length === 0) return

            root.lastFile = path
            root.statusText = "Обработка: " + path.split("/").pop()
            runScript.command = ["bash", root.scriptPath, path]
            runScript.running = true
        }
    }

    Process {
        id: runScript
        onExited: (exitCode, exitStatus) => {
            root.statusText = exitCode === 0
                ? "Готово: " + root.lastFile.split("/").pop()
                : "Ошибка при обработке файла"
        }
    }
}
