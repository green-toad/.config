import QtQuick
import Quickshell.Io
import "../Services" as Services

IconButton {
    id: root
    glyph: "\uF011"
    glyphColor: Services.Theme.crit
    busy: updateProc.running
    onClicked: updateProc.running = true

    Process {
        id: updateProc
        command: ["shutdown", "now"]
    }
}
