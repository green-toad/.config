pragma Singleton
import QtQuick
import Quickshell

// Профиль экрана: заменяет ручной конфиг.
//
//   wide    - большой/широкий экран: панель всегда развёрнута, крупнее,
//             с дополнительной информацией прямо в баре
//   compact - ноутбук и т.п.: компактная таблетка, разворачивается по наведению
//
// Размеры берутся из ЛОГИЧЕСКОГО разрешения (после масштабирования
// композитора). Переопределить можно переменными окружения:
//   ARCH_PANEL_MODE=wide|compact   ARCH_PANEL_SCALE=1.25
Singleton {
    id: root

    // выставляет Panel.qml (экран окна панели). Бывает null на миг при
    // пробуждении монитора/переподключении - поэтому запоминаем последний
    // нормальный экран, иначе панель на секунду становилась "компактной"
    // и сворачивалась.
    property var screen: null
    property var _known: null

    onScreenChanged: if (screen && screen.width > 0) _known = screen

    // до того как окно получило экран - берём первый из списка
    readonly property var _src: _known ? _known
        : (screen ? screen : (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null))

    readonly property real sw: _src && _src.width > 0 ? _src.width : 1920
    readonly property real sh: _src && _src.height > 0 ? _src.height : 1080
    readonly property real aspect: sw / sh

    readonly property string forcedMode: String(Quickshell.env("ARCH_PANEL_MODE") || "").toLowerCase()
    readonly property real forcedScale: parseFloat(Quickshell.env("ARCH_PANEL_SCALE") || "")

    // ультрашироке (21:9 и шире) или просто очень большой экран
    readonly property bool wide: forcedMode === "wide" ? true
                               : forcedMode === "compact" ? false
                               : (aspect >= 1.9 || sw >= 2400)
    readonly property string mode: wide ? "wide" : "compact"

    // 1920x1080 -> 1.0, 2560x1440 -> ~1.28, 3440x1440 -> ~1.44
    readonly property real scale: {
        if (!isNaN(forcedScale) && forcedScale > 0.4) return forcedScale
        const raw = Math.sqrt((sw * sh) / (1920 * 1080))
        const s = Math.pow(raw, 0.85)
        return Math.round(Math.max(0.9, Math.min(1.7, s)) * 20) / 20
    }
}
