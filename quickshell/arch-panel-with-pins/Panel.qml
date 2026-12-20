import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import "Widgets"
import "Services" as Services
import "DropDownContents"

// Всё живёт в ОДНОМ окне (bar) и рисуется одним силуэтом (NotchShape):
// верхняя "таблетка", из неё разворачиваются лаунчер, дропдауны бара,
// меню приложений трея и всплывающие уведомления.
//
// Конфига нет. Панель сама определяет:
//   - экран  (Services/Profile):  широкий -> всегда развёрнута и крупнее,
//                                 обычный -> компактная таблетка + наведение
//   - железо (Services/Hardware, Modules): какие модули нужны этому устройству
//
// Управление:
//   super+D -> `qs ipc call launcher toggle`
//   `qs ipc call panel reload`         - заново определить железо
//   `qs ipc call notifications toggleDnd | clear`
//   ARCH_PANEL_MODE=wide|compact, ARCH_PANEL_SCALE=1.3 - ручное переопределение
Scope {
    id: shell

    readonly property var colors: Services.Theme.colors
    function px(n) { return Services.Theme.px(n) }

    // --- размеры -----------------------------------------------------------
    readonly property int barHeight: px(30)
    readonly property int collapsedPadding: px(18)
    readonly property int launcherWidth: px(500)
    readonly property int launcherHeight: px(320)
    readonly property int toastWidth: px(380)

    readonly property int outerRadius: px(14)
    readonly property int notchRadius: px(20)
    readonly property int dropdownRadius: px(14)
    readonly property int ddMargins: px(10)

    // Полная ширина зависит от содержимого зон: левая и правая прижаты к краям,
    // центральная - по центру
    readonly property real zonesNeed: 2 * Math.max(leftZone.width, rightZone.width)
                                      + centerZone.width + px(64)
    // В широком режиме ширина фиксирована долей экрана (не "дышит" от
    // содержимого); содержимое учитывается только если иначе не влезает.
    readonly property real wideBase: Math.max(px(1000), Math.min(Services.Profile.sw * 0.6,
                                                                  Services.Profile.sw - px(80)))
    readonly property real fullWidth: Services.Profile.wide
        ? Math.max(wideBase, zonesNeed)
        : Math.max(px(800), zonesNeed)

    readonly property real collapsedWidth: Math.max(centerZone.width + collapsedPadding * 2, px(40))

    // Состояние наведения (только компактный режим)
    property bool expanded: false
    // Развёрнутая панель: широкий экран - всегда, иначе - по наведению
    readonly property bool isFull: Services.Profile.wide || expanded

    // Лаунчер
    property bool launcherWanted: false
    readonly property bool launcherShown: launcherWanted || launcherPopup.animHeight > 0.5
    property bool hoverGuard: false

    // Уведомления: показываем, пока не открыто ничего другого
    readonly property bool toastWanted: Services.NotificationService.popups.length > 0
                                        && !anyDdExpanded && !launcherShown
    readonly property bool toastShown: toastWanted || toastPopup.animHeight > 0.5

    // --- дропдауны бара ------------------------------------------------------
    property var ddItems: []

    function dropdown(name) {
        for (const d of ddItems) {
            if (d.ddName === name) return d
        }
        return null
    }

    readonly property real maxDdHeight: {
        let m = 0
        for (const d of ddItems) m = Math.max(m, d.dropdownHeight)
        return m
    }
    readonly property real maxDdAnim: {
        let m = 0
        for (const d of ddItems) m = Math.max(m, d.animHeight)
        return m
    }
    readonly property bool anyDdExpanded: {
        for (const d of ddItems) {
            if (d.expanded) return true
        }
        return false
    }

    // Нельзя сворачиваться, пока открыт любой дропдаун
    readonly property bool busy: anyDdExpanded
    onBusyChanged: if (!busy) collapseTimer.restart()

    Timer {
        id: collapseTimer
        interval: 350
        // в широком режиме панель не сворачивается никогда
        onTriggered: if (!Services.Profile.wide && !rootHover.hovered && !shell.busy)
            shell.expanded = false
    }

    // Курсор ушёл с панели совсем - закрыть открытые дропдауны бара
    Timer {
        id: leaveTimer
        interval: 600
        onTriggered: {
            if (Services.PanelState.dragging) return
            if (!shell.launcherWanted) shell.closeBarDropdowns()
            collapseTimer.restart()
        }
    }

    function openBarDropdown(name, anchorItem, zone) {
        if (shell.hoverGuard) return
        const target = dropdown(name)
        if (!target) return
        for (const d of ddItems) {
            if (d !== target) d.requestHardClose()
        }

        // Дропдаун выравнивается по иконке (левый край, либо правый - для
        // иконок во второй половине панели). Считаем по итоговой ширине:
        // правая зона прижата к правому краю, центральная - по центру.
        // Уже открытый дропдаун не двигаем (иначе он "прыгает" при переходе
        // между иконками, ведущими в одно и то же меню)
        if (target.expanded || target.animHeight > 1) {
            target.requestOpen()
            return
        }

        const p = anchorItem.mapToItem(barRoot, 0, 0)
        const delta = shell.fullWidth - barRoot.width
        const shift = zone === "right" ? delta : (zone === "center" ? delta / 2 : 0)
        const ax = p.x + shift
        let x = (ax + anchorItem.width / 2 < shell.fullWidth / 2)
                ? ax : ax + anchorItem.width - target.dropdownWidth
        x = Math.max(0, Math.min(x, shell.fullWidth - target.dropdownWidth))
        // Прилипание к краю: если между дропдауном и краем панели остаётся
        // меньше, чем нужно скруглённому углу + вогнутому переходу, то
        // прижимаем вплотную. Тогда боковая стенка идёт ровно, а угол бара
        // разворачивается вместе с дропдауном, а не остаётся "ухом".
        const snap = shell.outerRadius + shell.notchRadius
        if (x < snap) x = 0
        else if (shell.fullWidth - (x + target.dropdownWidth) < snap)
            x = shell.fullWidth - target.dropdownWidth
        target.dropdownX = Math.round(x)

        target.requestOpen()
    }

    function closeBarDropdowns() {
        for (const d of ddItems) d.requestHardClose()
    }

    function openLauncher() {
        if (launcherWanted) return
        closeBarDropdowns()
        launcherWanted = true
        hoverGuard = true
        hoverGuardTimer.restart()
        // сначала бар растягивается до ширины лаунчера, затем он падает вниз
        launcherOpenTimer.interval = barRoot.width >= launcherWidth - 1 ? 1 : 140
        launcherOpenTimer.restart()
    }
    function closeLauncher() {
        launcherWanted = false
        launcherOpenTimer.stop()
        launcherPopup.requestHardClose()
    }
    function toggleLauncher() {
        if (launcherWanted) closeLauncher()
        else openLauncher()
    }

    Timer {
        id: launcherOpenTimer
        onTriggered: if (shell.launcherWanted) launcherPopup.requestOpen()
    }
    Timer {
        id: hoverGuardTimer
        interval: 450
        onTriggered: shell.hoverGuard = false
    }

    IpcHandler {
        target: "launcher"

        function toggle(): void { shell.toggleLauncher() }
        function open(): void { shell.openLauncher() }
        function close(): void { shell.closeLauncher() }
    }

    IpcHandler {
        target: "panel"

        // заново определить железо (подключили кабель, поменяли карту...)
        function reload(): void { Services.Hardware.probe() }
    }

    // ПКМ по иконке трея -> меню приложения в дропдауне панели
    Connections {
        target: Services.PanelState
        function onTrayMenuRequested(item, anchor) {
            Services.PanelState.trayItem = item
            shell.openBarDropdown("traymenu", anchor, "right")
        }
    }

    // профиль экрана берётся с экрана, на котором висит панель
    Binding {
        target: Services.Profile
        property: "screen"
        value: bar.screen
    }

    PanelWindow {
        id: bar

        anchors.top: true
        margins.top: shell.px(6)

        // Окно всегда максимальной ширины (по центру, т.к. якорь только сверху):
        // ресайзить Wayland-поверхность на каждом кадре анимации - дорого.
        // Сворачивается/разворачивается только видимая часть (barRoot),
        // а mask отдаёт события лишь ей.
        implicitWidth: shell.fullWidth
        implicitHeight: shell.barHeight + Math.max(shell.maxDdHeight, shell.launcherHeight,
                                                    toastPopup.dropdownHeight)

        color: "transparent"

        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.exclusiveZone: shell.barHeight
        WlrLayershell.namespace: "arch-panel"
        WlrLayershell.keyboardFocus: shell.launcherWanted
            ? WlrKeyboardFocus.Exclusive
            : WlrKeyboardFocus.OnDemand

        exclusionMode: ExclusionMode.Normal

        mask: Region { item: barRoot }
        HyprlandWindow.visibleMask: Region { item: barRoot }

        Item {
            id: barRoot
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter

            // полная ширина: широкий экран всегда / компактный при наведении;
            // с лаунчером или уведомлением - не уже их; иначе таблетка
            width: shell.isFull ? shell.fullWidth
                 : Math.max(shell.collapsedWidth,
                            shell.launcherShown ? shell.launcherWidth : 0,
                            shell.toastShown ? shell.toastWidth : 0)
            height: shell.barHeight + Math.max(shell.maxDdAnim, launcherPopup.animHeight,
                                                toastPopup.animHeight, 0)

            Behavior on width {
                enabled: !Services.Profile.wide
                NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
            }

            // курсор на панели (включая дропдауны под полоской)
            HoverHandler {
                id: rootHover
                onHoveredChanged: {
                    if (hovered) leaveTimer.stop()
                    else leaveTimer.restart()
                }
            }

            // Разворачивает панель только наведение на саму верхнюю полоску,
            // а не на лаунчер/дропдауны под ней
            Item {
                id: topStrip
                width: parent.width
                height: shell.barHeight

                HoverHandler {
                    id: barHover
                    onHoveredChanged: {
                        if (Services.Profile.wide) return
                        if (hovered) {
                            collapseTimer.stop()
                            shell.expanded = true
                        } else {
                            collapseTimer.restart()
                        }
                    }
                }
            }

            NotchShape {
                id: shellShape
                anchors.top: parent.top
                anchors.left: parent.left

                barWidth: barRoot.width
                barHeight: shell.barHeight
                outerRadius: shell.outerRadius
                notchRadius: shell.notchRadius
                dropdownRadius: shell.dropdownRadius

                z: -1

                dropdowns: {
                    const list = [
                        { x: launcherPopup.dropdownX, width: launcherPopup.dropdownWidth, height: launcherPopup.animHeight },
                        { x: toastPopup.dropdownX, width: toastPopup.dropdownWidth, height: toastPopup.animHeight }
                    ]
                    for (const d of shell.ddItems)
                        list.push({ x: d.dropdownX, width: d.dropdownWidth, height: d.animHeight })
                    return list
                }

                fillColor: Services.Theme.bg
                strokeColor: Services.Theme.border
                strokeWidth: 1
            }

            // ---------------------------------------------------- зоны бара
            // Левая и правая зоны видны только в развёрнутой панели.
            BarZone {
                id: leftZone
                zone: "left"
                model: Services.Modules.zones.left
                barHeight: shell.barHeight
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.leftMargin: shell.px(6)

                opacity: shell.isFull ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 160 } }

                onOpenDropdown: (name, item, z) => shell.openBarDropdown(name, item, z)
            }

            // Центральная зона видна всегда - от её ширины считается
            // размер свёрнутой таблетки.
            BarZone {
                id: centerZone
                zone: "center"
                model: Services.Modules.zones.center
                barHeight: shell.barHeight
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter

                onOpenDropdown: (name, item, z) => shell.openBarDropdown(name, item, z)
            }

            BarZone {
                id: rightZone
                zone: "right"
                model: Services.Modules.zones.right
                barHeight: shell.barHeight
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.rightMargin: shell.px(12)

                opacity: shell.isFull ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: 160 } }

                onOpenDropdown: (name, item, z) => shell.openBarDropdown(name, item, z)
            }

            // Лаунчер: центрирован под таблеткой. Ширина бара = ширина лаунчера -
            // боковые стороны сливаются с баром без выемок; если бар шире
            // (панель развёрнута) - появляются обычные выемки.
            DropDown {
                id: launcherPopup
                originY: shell.barHeight
                contentMargins: shell.ddMargins
                dropdownWidth: Math.min(shell.launcherWidth, barRoot.width)
                dropdownX: Math.round((barRoot.width - dropdownWidth) / 2)
                dropdownHeight: shell.launcherHeight
                closeDelay: 0

                closeOnHoverLeave: false
                hoverOpens: false
                raiseOnOpen: false

                backgroundColor: Services.Theme.bg
                cornerRadius: shell.dropdownRadius

                onExpandedChanged: if (!expanded) shell.launcherWanted = false

                AppLauncherContent {
                    anchors.fill: parent
                    colors: shell.colors
                    onAppLaunched: launcherPopup.requestClose()
                }
            }

            // Дропдауны бара. Какие иконки их открывают - решают модули.
            Repeater {
                id: ddRepeater
                model: ["system", "wifi", "bluetooth", "audio", "calendar", "notifications", "traymenu"]

                onItemAdded: (index, item) => shell.ddItems = shell.ddItems.concat([item])
                onItemRemoved: (index, item) => shell.ddItems = shell.ddItems.filter(d => d !== item)

                delegate: DropDown {
                    id: dd
                    required property string modelData

                    readonly property string ddName: modelData

                    backgroundColor: Services.Theme.bg
                    borderColor: Services.Theme.border
                    cornerRadius: shell.dropdownRadius
                    contentMargins: shell.ddMargins
                    takeFocus: false
                    showBorder: launcherPopup.animHeight > 1

                    originY: shell.barHeight
                    dropdownWidth: {
                        switch (dd.ddName) {
                            case "system": return shell.px(Services.Profile.wide ? 520 : 360)
                            case "calendar": return shell.px(320)
                            case "notifications": return shell.px(380)
                            case "traymenu": return shell.px(260)
                            default: return shell.px(340)
                        }
                    }
                    // высота - по содержимому (у каждого content задан implicitHeight)
                    dropdownHeight: (view.item ? view.item.implicitHeight : 0) + contentMargins * 2
                    closeDelay: {
                        switch (dd.ddName) {
                            case "system": return 800
                            case "traymenu": return 500
                            case "notifications": return 350
                            case "calendar": return 250
                            default: return 10
                        }
                    }

                    onExpandedChanged: if (dd.ddName === "traymenu")
                        Services.PanelState.trayMenuVisible = expanded

                    Loader {
                        id: view
                        anchors.fill: parent
                        sourceComponent: {
                            switch (dd.ddName) {
                                case "system": return systemComp
                                case "wifi": return wifiComp
                                case "bluetooth": return bluetoothComp
                                case "calendar": return calendarComp
                                case "notifications": return notificationsComp
                                case "traymenu": return trayMenuComp
                                default: return audioComp
                            }
                        }
                    }

                    Component { id: systemComp; SystemDropdownContent { colors: shell.colors } }
                    Component { id: wifiComp; WifiDropdownContent { colors: shell.colors } }
                    Component { id: bluetoothComp; BluetoothDropdownContent { colors: shell.colors } }
                    Component { id: audioComp; AudioDropdownContent { colors: shell.colors } }
                    Component { id: calendarComp; CalendarDropdownContent { colors: shell.colors } }
                    Component { id: notificationsComp; NotificationsDropdownContent { colors: shell.colors } }
                    Component {
                        id: trayMenuComp
                        TrayMenuDropdownContent {
                            colors: shell.colors
                            onDone: dd.requestClose()
                        }
                    }
                }
            }

            // Всплывающие уведомления: тоже часть панели. В развёрнутой панели
            // висят справа (под часами), в узкой таблетке - на всю её ширину.
            DropDown {
                id: toastPopup
                originY: shell.barHeight
                contentMargins: shell.ddMargins
                expanded: shell.toastWanted

                closeOnHoverLeave: false
                hoverOpens: false
                raiseOnOpen: false
                takeFocus: false

                backgroundColor: Services.Theme.bg
                borderColor: Services.Theme.border
                cornerRadius: shell.dropdownRadius
                showBorder: launcherPopup.animHeight > 1

                dropdownWidth: Math.min(shell.toastWidth, barRoot.width)
                // вплотную к правому краю: стенка ровная, без "уха" в углу
                dropdownX: Math.max(0, Math.round(barRoot.width - dropdownWidth))
                dropdownHeight: toastContent.implicitHeight + contentMargins * 2

                ToastStackContent {
                    id: toastContent
                    anchors.fill: parent
                    active: toastPopup.expanded
                }
            }
        }
    }
}
