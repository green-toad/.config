pragma Singleton
import QtQuick
import Quickshell

// Состав панели и правила "нужен ли модуль этому устройству".
// Порядок зон задан здесь; что реально показывать - решает available().
Singleton {
    id: root

    readonly property var zones: ({
        left:   ["logo", "network", "bluetooth", "audio", "nowplaying"],
        center: ["workspaces"],
        right:  ["tray", "notifications", "pin", "battery", "clock"]
    })

    // Wi-Fi нужен, если есть адаптер и (это ноутбук, либо кабеля нет, либо
    // wifi и так подключён). ПК на проводе значок wifi и список сетей не видит.
    readonly property bool wifiShown: WifiService.available
        && (Hardware.isLaptop || !Hardware.wiredLink || WifiService.connected)
    // Проводной значок - вместо wifi, когда wifi скрыт
    readonly property bool ethShown: Hardware.wiredHw && !wifiShown

    function available(name) {
        switch (name) {
            case "network":    return wifiShown || ethShown
            case "bluetooth":  return BluetoothService.available
            case "battery":    return BatteryService.available
            case "nowplaying": return Profile.wide && Players.active !== null
            default:           return true
        }
    }

    // какой дропдаун открывает модуль по наведению
    function dropdownFor(name) {
        switch (name) {
            case "logo": case "battery": return "system"
            case "network":       return wifiShown ? "wifi" : ""
            case "bluetooth":     return "bluetooth"
            case "audio": case "nowplaying": return "audio"
            case "clock":         return "calendar"
            case "notifications": return "notifications"
            default:              return ""
        }
    }
}
