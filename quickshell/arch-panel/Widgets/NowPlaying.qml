import QtQuick
import "../Services" as Services

// Что играет сейчас (только широкий режим, когда есть активный плеер).
Item {
    id: root

    property int barHeight: Services.Theme.px(30)
    readonly property var player: Services.Players.active
    readonly property bool playing: player !== null && player.isPlaying

    // фиксированная ширина: смена трека не должна менять размер панели
    width: Services.Theme.px(240) + glyph.width + Services.Theme.px(26)
    height: barHeight

    Text {
        id: glyph
        anchors.left: parent.left
        anchors.leftMargin: Services.Theme.px(10)
        anchors.verticalCenter: parent.verticalCenter
        text: root.playing ? "\uF04B" : "\uF04C"
        font.family: Services.Theme.iconFont
        font.pixelSize: Services.Theme.px(10)
        color: root.playing ? Services.Theme.accent : Services.Theme.fgMuted
    }

    Text {
        id: label
        anchors.left: glyph.right
        anchors.leftMargin: Services.Theme.px(8)
        anchors.verticalCenter: parent.verticalCenter
        width: Services.Theme.px(240)
        elide: Text.ElideRight
        font.pixelSize: Services.Theme.px(12)
        color: root.playing ? Services.Theme.fg : Services.Theme.fgDim
        text: {
            if (!root.player) return ""
            const t = root.player.trackTitle || ""
            const a = root.player.trackArtist || ""
            return a.length > 0 ? a + " — " + t : t
        }
    }
}
