import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Widgets
import "../Services" as Services

Item {
    id: root

    property var colors

    signal appLaunched()

    property string searchText: ""

    property var filteredApps: {
        var q = root.searchText.toLowerCase().trim()
        var all = DesktopEntries.applications.values
        if (q.length === 0)
            return all
        var out = []
        for (var i = 0; i < all.length; i++) {
            var e = all[i]
            var hay = ((e.name || "") + " " + (e.genericName || "") + " " +
                       (e.comment || "") + " " + (e.keywords || []).join(" ")).toLowerCase()
            if (hay.indexOf(q) !== -1)
                out.push(e)
        }
        return out
    }

    onFilteredAppsChanged: appList.currentIndex = filteredApps.length > 0 ? 0 : -1

    function launch(entry) {
        if (!entry)
            return
        entry.execute()
        root.appLaunched()
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Services.Theme.px(8)

        ListView {
            id: appList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: root.filteredApps
            highlightMoveDuration: 200

            delegate: Rectangle {
                width: appList.width
                height: Services.Theme.px(44)
                radius: Services.Theme.px(8)
                color: ListView.isCurrentItem ? Services.Theme.selection : "transparent"

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: Services.Theme.px(8)
                    spacing: Services.Theme.px(10)

                    IconImage {
                        Layout.preferredWidth: Services.Theme.px(24)
                        Layout.preferredHeight: Services.Theme.px(24)
                        source: modelData.icon ? Quickshell.iconPath(modelData.icon) : ""
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Text {
                            Layout.fillWidth: true
                            text: modelData.name
                            color: Services.Theme.fg
                            font.pixelSize: Services.Theme.px(14)
                            elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true
                            visible: text.length > 0
                            text: modelData.genericName
                            color: Services.Theme.fgDim
                            font.pixelSize: Services.Theme.px(11)
                            elide: Text.ElideRight
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: appList.currentIndex = index
                    onClicked: root.launch(modelData)
                }
            }
        }

        TextField {
            id: searchField
            Layout.fillWidth: true
            focus: true
            placeholderText: "\uf002 Search"
            font.family: "Symbols Nerd Font"
            font.pixelSize: Services.Theme.px(13)

            color: Services.Theme.fg
            placeholderTextColor: Services.Theme.fgMuted
            selectionColor: Services.Theme.selection
            selectedTextColor: Services.Theme.fg

            background: Rectangle {
                implicitHeight: Services.Theme.px(36)
                radius: Services.Theme.px(11)
                color: Services.Theme.well
                border.color: Services.Theme.track
                border.width: 1
            }

            onTextChanged: root.searchText = text
            onAccepted: root.launch(root.filteredApps[appList.currentIndex])

            onActiveFocusChanged: if (activeFocus) text = ""

            Keys.onDownPressed: appList.currentIndex =
                Math.min(appList.currentIndex + 1, root.filteredApps.length - 1)
            Keys.onUpPressed: appList.currentIndex =
                Math.max(appList.currentIndex - 1, 0)
        }
    }
}
