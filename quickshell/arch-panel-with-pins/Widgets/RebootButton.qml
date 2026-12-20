import QtQuick
import Quickshell.Io
import "../Services" as Services

IconButton {
    id: root
    glyph: "\uF021"
    busy: proc.running
    onClicked: proc.running = true

    Process {
        id: proc
        command: ["reboot"]
    }
}
