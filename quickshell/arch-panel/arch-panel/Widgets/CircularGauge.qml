import QtQuick
import QtQuick.Shapes
import "../Services" as Services

// Круговой индикатор с подписью. Цвет кольца меняется с нагрузкой
// (обычный -> предупреждение -> критично); проценты внутри кольца всегда
// контрастны фону (раньше были color2 на color4 - почти невидимы).
Item {
    id: root

    property real value: 0        // 0..1
    property string label: ""
    property string centerText: ""   // вместо процентов (например "—" или "сон")
    property string subLabel: ""     // мелкая строка под подписью
    property color ringColor: Services.Theme.level(value)
    property color trackColor: Services.Theme.track
    property int size: Services.Theme.px(64)
    property int thickness: Services.Theme.px(6)

    implicitWidth: size
    implicitHeight: size + Services.Theme.px(18) + (subLabel.length > 0 ? Services.Theme.px(13) : 0)

    Behavior on value { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

    Shape {
        id: shape
        width: root.size
        height: root.size
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: root.thickness
            strokeColor: root.trackColor
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: root.size / 2
                centerY: root.size / 2
                radiusX: (root.size - root.thickness) / 2
                radiusY: (root.size - root.thickness) / 2
                startAngle: -90
                sweepAngle: 359.999
            }
        }

        ShapePath {
            strokeWidth: root.thickness
            strokeColor: root.ringColor
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: root.size / 2
                centerY: root.size / 2
                radiusX: (root.size - root.thickness) / 2
                radiusY: (root.size - root.thickness) / 2
                startAngle: -90
                sweepAngle: Math.max(0.01, 359.999 * root.value)
            }
        }
    }

    Text {
        anchors.centerIn: shape
        text: root.centerText.length > 0 ? root.centerText : Math.round(root.value * 100) + "%"
        color: Services.Theme.fg
        font.pixelSize: Services.Theme.px(12)
        font.bold: true
    }

    Text {
        id: lbl
        anchors.top: shape.bottom
        anchors.topMargin: Services.Theme.px(2)
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.label
        color: Services.Theme.fgDim
        font.pixelSize: Services.Theme.px(11)
        font.bold: true
    }

    Text {
        visible: root.subLabel.length > 0
        anchors.top: lbl.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.subLabel
        color: Services.Theme.fgMuted
        font.pixelSize: Services.Theme.px(10)
    }
}
