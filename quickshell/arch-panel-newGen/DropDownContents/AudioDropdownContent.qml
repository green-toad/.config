import QtQuick
import QtQuick.Layouts
import "../Widgets"
import "../Services" as Services

// Звук: громкость + плеер.
Item {
    id: root

    property var colors

    implicitHeight: col.implicitHeight

    ColumnLayout {
        id: col
        anchors.fill: parent
        spacing: Services.Theme.px(8)

        VolumeRow {
            Layout.fillWidth: true
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Services.Theme.track
        }

        PlayerPanel {
            Layout.fillWidth: true
            colors: root.colors
        }
    }
}
