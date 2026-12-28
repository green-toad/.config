import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import "../Services" as Services

// Меню приложения из трея прямо в панели (вместо отдельного окна).
// Подменю открываются на месте, "назад" - в заголовке.
Item {
    id: root

    property var colors
    signal done()

    readonly property var trayItem: Services.PanelState.trayItem
    // цепочка открытых подменю (последнее - текущее)
    property var stack: []
    readonly property var currentMenu: stack.length > 0 ? stack[stack.length - 1]
                                       : (trayItem ? trayItem.menu : null)
    readonly property real listMax: Services.Theme.px(380)

    onTrayItemChanged: stack = []
    onVisibleChanged: if (!visible) stack = []

    implicitHeight: col.implicitHeight

    QsMenuOpener {
        id: opener
        menu: root.currentMenu
    }

    function open(entry) { stack = stack.concat([entry]) }
    function back() { stack = stack.slice(0, -1) }

    ColumnLayout {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Services.Theme.px(6)

        // ---- заголовок: приложение / "назад" ---------------------------------
        RowLayout {
            Layout.fillWidth: true
            spacing: Services.Theme.px(8)

            Text {
                visible: root.stack.length > 0
                text: "\uF053"
                font.family: Services.Theme.iconFont
                font.pixelSize: Services.Theme.px(12)
                color: backArea.containsMouse ? Services.Theme.fg : Services.Theme.fgDim
                MouseArea {
                    id: backArea
                    anchors.fill: parent
                    anchors.margins: -Services.Theme.px(6)
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.back()
                }
            }

            IconImage {
                visible: root.stack.length === 0 && root.trayItem !== null
                Layout.preferredWidth: Services.Theme.px(16)
                Layout.preferredHeight: Services.Theme.px(16)
                source: root.trayItem ? root.trayItem.icon : ""
            }

            Text {
                Layout.fillWidth: true
                elide: Text.ElideRight
                color: Services.Theme.fg
                font.pixelSize: Services.Theme.px(12)
                font.bold: true
                text: {
                    if (root.stack.length > 0) return root.stack[root.stack.length - 1].text
                    if (!root.trayItem) return ""
                    return root.trayItem.tooltipTitle || root.trayItem.title || root.trayItem.id
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Services.Theme.track
        }

        // ---- пункты --------------------------------------------------------------
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(flick.contentHeight, root.listMax)

            Flickable {
                id: flick
                anchors.fill: parent
                clip: true
                contentWidth: width
                contentHeight: items.implicitHeight
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: items
                    width: flick.width
                    spacing: Services.Theme.px(1)

                    Repeater {
                        model: opener.children

                        delegate: Item {
                            id: row
                            required property var modelData
                            readonly property bool sep: modelData.isSeparator
                            readonly property bool checkable: modelData.buttonType !== undefined
                                                              && modelData.buttonType !== QsMenuButtonType.None

                            width: items.width
                            height: sep ? Services.Theme.px(9) : Services.Theme.px(30)

                            Rectangle {
                                visible: row.sep
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                height: 1
                                color: Services.Theme.track
                            }

                            Rectangle {
                                visible: !row.sep
                                anchors.fill: parent
                                radius: Services.Theme.px(7)
                                color: hover.hovered && row.modelData.enabled ? Services.Theme.hover : "transparent"
                            }

                            RowLayout {
                                visible: !row.sep
                                anchors.fill: parent
                                anchors.leftMargin: Services.Theme.px(8)
                                anchors.rightMargin: Services.Theme.px(8)
                                spacing: Services.Theme.px(8)
                                opacity: row.modelData.enabled ? 1 : 0.45

                                // отметка для чекбоксов/радио
                                Text {
                                    visible: row.checkable
                                    Layout.preferredWidth: Services.Theme.px(14)
                                    horizontalAlignment: Text.AlignHCenter
                                    font.family: Services.Theme.iconFont
                                    font.pixelSize: Services.Theme.px(11)
                                    color: Services.Theme.accent
                                    text: {
                                        const on = row.modelData.checkState === Qt.Checked
                                        if (row.modelData.buttonType === QsMenuButtonType.RadioButton)
                                            return on ? "\uF111" : "\uF10C"
                                        return on ? "\uF00C" : ""
                                    }
                                }

                                IconImage {
                                    visible: !row.checkable && row.modelData.icon !== ""
                                    Layout.preferredWidth: Services.Theme.px(16)
                                    Layout.preferredHeight: Services.Theme.px(16)
                                    source: row.modelData.icon
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: row.modelData.text
                                    elide: Text.ElideRight
                                    color: Services.Theme.fg
                                    font.pixelSize: Services.Theme.px(12)
                                }

                                Text {
                                    visible: row.modelData.hasChildren
                                    text: "\uF054"
                                    font.family: Services.Theme.iconFont
                                    font.pixelSize: Services.Theme.px(10)
                                    color: Services.Theme.fgDim
                                }
                            }

                            HoverHandler { id: hover }

                            MouseArea {
                                anchors.fill: parent
                                enabled: !row.sep && row.modelData.enabled
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (row.modelData.hasChildren) {
                                        root.open(row.modelData)
                                    } else {
                                        row.modelData.triggered()
                                        root.done()
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
