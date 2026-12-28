pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower

// Батарея через UPower. У "displayDevice" (составное устройство) флаг
// isLaptopBattery всегда false, поэтому берём displayDevice, если он реально
// присутствует, иначе ищем первую настоящую батарею среди устройств.
// На ПК батареи нет -> available == false -> все модули батареи скрываются.
Singleton {
    id: root

    readonly property var device: {
        const d = UPower.displayDevice
        if (d && d.ready && d.isPresent && d.type === UPowerDeviceType.Battery)
            return d
        const list = UPower.devices.values
        for (let i = 0; i < list.length; i++) {
            if (list[i].isLaptopBattery) return list[i]
        }
        return null
    }

    readonly property bool available: device !== null
    // 0..1 (на случай, если сервис отдаст 0..100 - нормализуем)
    readonly property real percent: {
        if (!device) return 0
        const p = device.percentage
        return Math.max(0, Math.min(1, p > 1 ? p / 100 : p))
    }
    readonly property bool charging: device
        ? (device.state === UPowerDeviceState.Charging
           || device.state === UPowerDeviceState.FullyCharged)
        : false
    readonly property bool full: device ? device.state === UPowerDeviceState.FullyCharged : false

    // секунд до разряда / до полной зарядки (0 - неизвестно)
    readonly property real secondsLeft: {
        if (!device) return 0
        const s = charging ? device.timeToFull : device.timeToEmpty
        return s > 0 ? s : 0
    }
    function fmtLeft() {
        const s = secondsLeft
        if (s <= 0) return ""
        const h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60)
        return h > 0 ? h + " ч " + m + " м" : m + " м"
    }

    // F244..F240 - от пустой до полной
    function glyph() {
        if (charging) return "\uF0E7"
        const p = percent
        return p > 0.85 ? "\uF240" : p > 0.6 ? "\uF241" : p > 0.35 ? "\uF242" : p > 0.12 ? "\uF243" : "\uF244"
    }
}
