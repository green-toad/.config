import QtQuick
import "../Widgets"
import "../Services" as Services

// Всплывающие уведомления: стопка карточек внутри дропдауна панели.
Item {
    id: root

    property var colors
    // дропдаун раскрыт - таймеры карточек идут
    property bool active: false

    implicitHeight: stack.implicitHeight

    Column {
        id: stack
        width: parent.width
        spacing: Services.Theme.px(6)

        Repeater {
            model: Services.NotificationService.popups
            delegate: NotificationCard {
                required property var modelData
                width: stack.width
                notif: modelData
                toast: true
                active: root.active
                onExpired: Services.NotificationService.hidePopup(modelData)
            }
        }
    }
}
