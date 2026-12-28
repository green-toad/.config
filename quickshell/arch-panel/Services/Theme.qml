pragma Singleton
import QtQuick
import Quickshell
import "../"

// Единый источник цветов и размеров.
//
// Colors.qml (палитра, которую генерирует скрипт) не трогаем: Theme строит из
// неё СЕМАНТИЧЕСКИЕ роли и гарантирует читаемость. Раньше проценты в кольцах,
// иконки wifi/bluetooth и значок батареи были нарисованы цветами color2/10/11
// прямо на заливке панели (color4) - контраст ~1.05:1, то есть невидимо.
// ensure() подтягивает цвет до нужного контраста при любой палитре.
Singleton {
    id: root

    Colors { id: pal }
    readonly property var colors: pal

    readonly property string iconFont: "Symbols Nerd Font"

    // размер в пикселях с учётом масштаба экрана (см. Profile.qml)
    function px(n) { return Math.max(1, Math.round(n * Profile.scale)) }

    // ---- контраст (WCAG) ----------------------------------------------
    function lin(v) { return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4) }
    function lum(c) { return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b) }
    function contrast(a, b) {
        const la = lum(a), lb = lum(b)
        return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05)
    }
    // Подтягивает c к контрасту >= min относительно against
    function ensure(c, against, min) {
        let out = c
        const toLight = lum(against) < 0.35
        for (let i = 0; i < 14 && contrast(out, against) < min; i++)
            out = toLight ? Qt.lighter(out, 1.18) : Qt.darker(out, 1.18)
        if (contrast(out, against) >= min) return out
        return toLight ? Qt.rgba(1, 1, 1, 1) : Qt.rgba(0, 0, 0, 1)
    }
    // Читаемый цвет текста поверх заливки c
    function onColor(c) {
        return lum(c) > 0.35 ? Qt.rgba(0.07, 0.04, 0.04, 1) : Qt.rgba(0.96, 0.93, 0.92, 1)
    }

    // ---- поверхности -------------------------------------------------
    readonly property color bg: pal.color4
    readonly property color border: pal.border
    // углублённые участки (треки, поля ввода, плитки)
    readonly property color well: Qt.darker(bg, 1.45)
    readonly property color wellHover: Qt.darker(bg, 1.2)
    // кнопки
    readonly property color control: Qt.lighter(bg, 1.35)
    readonly property color controlHover: Qt.lighter(bg, 1.7)
    readonly property color controlPress: Qt.lighter(bg, 2.0)
    readonly property color track: Qt.darker(bg, 1.7)
    readonly property color selection: Qt.lighter(bg, 1.55)
    readonly property color hover: Qt.rgba(fg.r, fg.g, fg.b, 0.10)

    // ---- текст и акценты (всегда читаемые на bg) ------------------------
    readonly property color fg: ensure(pal.color15, bg, 7)
    readonly property color fgDim: ensure(pal.color7, bg, 4.5)
    readonly property color fgMuted: ensure(pal.color6, bg, 3)
    readonly property color accent: ensure(pal.color14, bg, 4)
    readonly property color onAccent: onColor(accent)

    // ---- статусы ----------------------------------------------------
    readonly property color ok: ensure(Qt.rgba(0.56, 0.75, 0.50, 1), bg, 3.5)
    readonly property color warn: ensure(Qt.rgba(0.90, 0.71, 0.40, 1), bg, 3.5)
    readonly property color crit: ensure(Qt.rgba(0.90, 0.42, 0.46, 1), bg, 3.5)

    // цвет нагрузки: обычный / высокий / критичный
    function level(v) { return v >= 0.9 ? crit : (v >= 0.75 ? warn : accent) }
    function batteryLevel(p) { return p < 0.15 ? crit : (p < 0.3 ? warn : ok) }
}
