import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import "../Services" as Services

// Карточка уведомления: всплывающая (toast) и в истории.
// toast: true -> сама гаснет по таймеру (пока на ней нет курсора) и
// сообщает об этом сигналом expired(); крестик закрывает уведомление совсем.
Rectangle {
    id: root

    required property var notif
    property bool toast: false
    // таймеры идут только когда карточку реально видно
    property bool active: true

    signal expired()

    readonly property bool critical: notif && notif.urgency === NotificationUrgency.Critical
    readonly property var actionList: {
        const out = []
        const list = notif ? notif.actions : []
        for (let i = 0; i < list.length; i++)
            if (list[i].identifier !== "default") out.push(list[i])
        return out
    }
    readonly property var defaultAction: {
        const list = notif ? notif.actions : []
        for (let i = 0; i < list.length; i++)
            if (list[i].identifier === "default") return list[i]
        return null
    }

    readonly property string iconSource: {
        if (!notif) return ""
        if (notif.image && notif.image.length > 0) return notif.image
        const a = notif.appIcon || ""
        if (a.startsWith("/")) return "file://" + a
        if (a.length > 0) {
            const p = Quickshell.iconPath(a, true)
            if (p.length > 0) return p
        }
        if (notif.desktopEntry && notif.desktopEntry.length > 0)
            return Quickshell.iconPath(notif.desktopEntry, true)
        return ""
    }

    implicitHeight: content.implicitHeight + Services.Theme.px(20)
    radius: Services.Theme.px(10)
    color: hover.hovered ? Services.Theme.wellHover : Services.Theme.well
    border.width: critical ? Services.Theme.px(1) : 0
    border.color: Services.Theme.crit
    opacity: 1
    clip: true

    Behavior on color { ColorAnimation { duration: 100 } }

    // плавное исчезновение: сначала гаснет карточка, потом сжимается панель
    function leave() {
        if (fadeOut.running) return
        fadeOut.start()
    }
    NumberAnimation {
        id: fadeOut
        target: root
        property: "opacity"
        to: 0
        duration: 160
        onFinished: root.expired()
    }

    HoverHandler { id: hover }

    Timer {
        id: life
        interval: Services.NotificationService.timeoutFor(root.notif)
        running: root.toast && root.active && !hover.hovered && interval > 0
        onTriggered: root.leave()
    }

    // клик по карточке = действие по умолчанию (если приложение его задало)
    MouseArea {
        anchors.fill: parent
        cursorShape: root.defaultAction ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: {
            if (root.defaultAction) {
                root.defaultAction.invoke()
                Services.NotificationService.dismiss(root.notif)
            }
        }
    }

    ColumnLayout {
        id: content
        anchors.fill: parent
        anchors.margins: Services.Theme.px(10)
        spacing: Services.Theme.px(6)

        RowLayout {
            Layout.fillWidth: true
            spacing: Services.Theme.px(10)

            IconImage {
                visible: root.iconSource.length > 0
                Layout.alignment: Qt.AlignTop
                Layout.preferredWidth: Services.Theme.px(36)
                Layout.preferredHeight: Services.Theme.px(36)
                source: root.iconSource
                asynchronous: true
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Services.Theme.px(1)

                Text {
                    Layout.fillWidth: true
                    text: root.notif ? root.notif.appName : ""
                    visible: text.length > 0
                    elide: Text.ElideRight
                    color: root.critical ? Services.Theme.crit : Services.Theme.fgMuted
                    font.pixelSize: Services.Theme.px(10)
                    font.bold: true
                }
                Text {
                    Layout.fillWidth: true
                    text: root.notif ? root.notif.summary : ""
                    visible: text.length > 0
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    color: Services.Theme.fg
                    font.pixelSize: Services.Theme.px(13)
                    font.bold: true
                }
                Text {
                    Layout.fillWidth: true
                    text: root.notif ? root.notif.body : ""
                    visible: text.length > 0
                    textFormat: Text.StyledText
                    wrapMode: Text.Wrap
                    maximumLineCount: root.toast ? 3 : 4
                    elide: Text.ElideRight
                    color: Services.Theme.fgDim
                    font.pixelSize: Services.Theme.px(12)
                }
            }

            Text {
                Layout.alignment: Qt.AlignTop
                text: "\uF00D"
                font.family: Services.Theme.iconFont
                font.pixelSize: Services.Theme.px(12)
                color: closeArea.containsMouse ? Services.Theme.fg : Services.Theme.fgMuted

                MouseArea {
                    id: closeArea
                    anchors.fill: parent
                    anchors.margins: -Services.Theme.px(6)
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Services.NotificationService.dismiss(root.notif)
                }
            }
        }

        Flow {
            Layout.fillWidth: true
            visible: root.actionList.length > 0
            spacing: Services.Theme.px(6)

            Repeater {
                model: root.actionList

                delegate: Rectangle {
                    required property var modelData
                    width: label.implicitWidth + Services.Theme.px(18)
                    height: Services.Theme.px(24)
                    radius: Services.Theme.px(7)
                    color: act.pressed ? Services.Theme.controlPress
                         : (act.containsMouse ? Services.Theme.controlHover : Services.Theme.control)

                    Text {
                        id: label
                        anchors.centerIn: parent
                        text: parent.modelData.text
                        color: Services.Theme.fg
                        font.pixelSize: Services.Theme.px(11)
                    }
                    MouseArea {
                        id: act
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            parent.modelData.invoke()
                            Services.NotificationService.dismiss(root.notif)
                        }
                    }
                }
            }
        }
    }
}
