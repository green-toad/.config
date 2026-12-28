import QtQuick
import "../Services" as Services

// Иконка бара (только рисует; наведение обрабатывает BarWidget).
Item {
    id: icon

    property int barHeight: Services.Theme.px(30)
    property string glyph: ""
    property int glyphSize: 14
    property color glyphColor: Services.Theme.fgDim

    width: Services.Theme.px(46)
    height: barHeight

    Text {
        anchors.centerIn: parent
        text: icon.glyph
        font.family: Services.Theme.iconFont
        font.pixelSize: Services.Theme.px(icon.glyphSize)
        color: icon.glyphColor
    }
}
