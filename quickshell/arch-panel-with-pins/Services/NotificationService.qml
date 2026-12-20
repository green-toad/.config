pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

// Сервер уведомлений (замена mako). Регистрирует org.freedesktop.Notifications,
// поэтому mako и прочие демоны уведомлений должны быть выключены.
//
//   popups  - что сейчас показано всплывающими карточками (внутри панели)
//   history - всё, что не закрыто (список в дропдауне-колокольчике)
Singleton {
    id: root

    property bool dnd: false           // "не беспокоить": без всплывающих карточек
    readonly property int maxToasts: 4

    readonly property var history: server.trackedNotifications
    readonly property var historyList: server.trackedNotifications.values.slice().reverse()
    readonly property int count: server.trackedNotifications.values.length

    property var popups: []

    function _isCritical(n) { return n.urgency === NotificationUrgency.Critical }

    function showPopup(n) {
        const rest = popups.filter(x => x !== n)
        popups = [n].concat(rest).slice(0, maxToasts)
    }

    function hidePopup(n) {
        if (popups.indexOf(n) >= 0) popups = popups.filter(x => x !== n)
    }

    function dismiss(n) {
        hidePopup(n)
        n.dismiss()
    }

    function clearAll() {
        const all = server.trackedNotifications.values.slice()
        popups = []
        for (const n of all) n.dismiss()
    }

    function toggleDnd() { dnd = !dnd }

    // сколько показывать карточку, мс; 0 - пока не закроют
    function timeoutFor(n) {
        if (_isCritical(n)) return 0
        const t = n.expireTimeout
        if (t > 0) return Math.min(t * 1000, 30000)
        return n.urgency === NotificationUrgency.Low ? 4000 : 7000
    }

    NotificationServer {
        id: server

        keepOnReload: true
        actionsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: false
        bodyImagesSupported: false
        imageSupported: true
        persistenceSupported: true

        onNotification: n => {
            n.tracked = true
            // закрыто приложением или пользователем - убрать карточку
            n.closed.connect(() => root.hidePopup(n))
            if (!root.dnd || root._isCritical(n))
                root.showPopup(n)
        }
    }

    IpcHandler {
        target: "notifications"

        function toggleDnd(): void { root.toggleDnd() }
        function clear(): void { root.clearAll() }
    }
}
