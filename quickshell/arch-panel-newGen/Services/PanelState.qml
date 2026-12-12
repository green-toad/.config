pragma Singleton
import QtQuick
import Quickshell

// Общее состояние, которым делятся виджеты и сама панель.
Singleton {
    // ПКМ по иконке трея: панель открывает дропдаун с меню этого приложения
    signal trayMenuRequested(var item, Item anchor)
    property var trayItem: null
    // дропдаун с меню трея сейчас открыт (выставляет Panel)
    property bool trayMenuVisible: false

    // системный дропдаун открыт (метрики опрашиваются чаще)
    property bool systemOpen: false
    // идёт перетаскивание файла на панель (не закрывать дропдауны)
    property bool dragging: false
}
