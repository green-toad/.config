import QtQuick
import QtQuick.Effects
import "../Services" as Services

// Одна заметка ("пин"): бумажка с булавкой.
//   - тащить за верхнюю полоску (или булавку)
//   - писать - клик по тексту; заметка растёт вместе с текстом
//   - кружок слева - сменить цвет, крестик справа - удалить
// Анимации: появление с отскоком, "подъём" и качание при перетаскивании,
// выпрямление при наведении/редактировании, прыжок булавки при начале
// ввода, плавный рост, перелив цвета.
Item {
    id: note

    // роли модели (Services/PinService)
    required property string pid
    required property real posX
    required property real posY
    required property string noteText
    required property int tone
    required property real tilt
    required property int zi

    property Item layerItem: null    // полотно, по которому тащим

    readonly property var papers: ["#fff2a8", "#ffc8d6", "#c8f0d2", "#c6e2ff", "#e1d2ff", "#ffd8b0"]
    readonly property var pinColors: ["#d94f3d", "#d6477a", "#2f9e63", "#3b82c4", "#7b57c9", "#d98a1f"]
    readonly property color paper: papers[tone % papers.length]
    readonly property color pinColor: pinColors[tone % pinColors.length]
    readonly property color nextPaper: papers[(tone + 1) % papers.length]
    readonly property color ink: "#3a3427"

    readonly property real pad: Services.Theme.px(12)
    readonly property real headerH: Services.Theme.px(24)
    // запас вокруг (тень, наклон, булавка) - для области ввода окна
    readonly property real boundsPad: Services.Theme.px(34)

    readonly property bool active: hover.hovered || edit.activeFocus || drag.active

    width: Services.Theme.px(210)
    height: card.height
    z: zi

    // вешаем за булавку: поворот и масштаб от верхней середины
    transformOrigin: Item.Top

    property real appear: 0          // 0..1 (с отскоком), появление/удаление
    property real lift: drag.active ? 1 : 0
    property real swing: 0           // качание от скорости перетаскивания
    property real straighten: active ? 1 : 0

    Behavior on lift { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
    Behavior on straighten { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
    Behavior on swing { SpringAnimation { spring: 2.6; damping: 0.2 } }

    rotation: tilt * (1 - 0.75 * straighten) + swing
    scale: (0.55 + 0.45 * appear) * (1 + 0.05 * lift)
    opacity: Math.min(1, appear * 2.2)

    // ---- качание при движении ------------------------------------------------
    property real lastX: 0
    onXChanged: {
        const dx = x - lastX
        lastX = x
        if (drag.active) {
            swing = Math.max(-9, Math.min(9, dx * 1.1))
            calm.restart()
        }
    }
    Timer { id: calm; interval: 90; onTriggered: note.swing = 0 }

    // ---- жизненный цикл ----------------------------------------------------------
    NumberAnimation {
        id: spawn
        target: note
        property: "appear"
        from: 0
        to: 1
        duration: 440
        easing.type: Easing.OutBack
        easing.overshoot: 1.7
    }
    NumberAnimation {
        id: dismiss
        target: note
        property: "appear"
        to: 0
        duration: 230
        easing.type: Easing.InBack
        onFinished: Services.PinService.remove(note.pid)
    }
    function discard() {
        spawn.stop()
        dismiss.start()
    }

    // Размер полотна. При старте окно ещё не получило размер экрана (0x0):
    // раньше заметки в этот момент "прижимались" к левому верхнему углу.
    readonly property real sceneW: layerItem && layerItem.width > 0 ? layerItem.width : 0
    readonly property real sceneH: layerItem && layerItem.height > 0 ? layerItem.height : 0

    // Вернуть заметку на экран, если она оказалась за краем (например,
    // экран стал меньше). Работает только при известном размере и ничего не
    // пишет в файл: сохранённые координаты меняются лишь после перетаскивания.
    function keepOnScreen() {
        if (sceneW <= 0 || sceneH <= 0 || drag.active) return
        const nx = Math.max(0, Math.min(x, sceneW - width))
        const ny = Math.max(Services.Theme.px(8), Math.min(y, sceneH - card.height))
        if (nx !== x) x = nx
        if (ny !== y) y = ny
    }

    onSceneWChanged: keepOnScreen()
    onSceneHChanged: keepOnScreen()

    Component.onCompleted: {
        // позиция - ровно та, что сохранена
        x = posX
        y = posY
        keepOnScreen()
        lastX = x
        edit.text = noteText
        edit.ready = true
        spawn.start()
        if (Services.PinService.freshPid === pid) {
            Services.PinService.freshPid = ""
            edit.forceActiveFocus()
        }
    }

    HoverHandler { id: hover }

    TapHandler {
        onPressedChanged: if (pressed) Services.PinService.raise(note.pid)
    }

    // ======================================================== бумага
    Rectangle {
        id: card
        width: parent.width
        height: Math.max(Services.Theme.px(120),
                         note.headerH + note.pad * 0.7 + edit.implicitHeight + note.pad * 1.4)
        radius: Services.Theme.px(3)
        color: note.paper
        clip: true

        Behavior on color { ColorAnimation { duration: 240 } }
        Behavior on height { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }

        layer.enabled: true
        layer.smooth: true
        layer.effect: MultiEffect {
            autoPaddingEnabled: true
            shadowEnabled: true
            shadowColor: "#000000"
            shadowOpacity: 0.26 + 0.14 * note.lift
            shadowBlur: 0.55 + 0.45 * note.lift
            shadowVerticalOffset: Services.Theme.px(3) + Services.Theme.px(9) * note.lift
            shadowHorizontalOffset: Services.Theme.px(1)
        }

        // верхняя полоска
        Rectangle {
            id: header
            width: parent.width
            height: note.headerH
            color: Qt.darker(note.paper, 1.07)
            Behavior on color { ColorAnimation { duration: 240 } }

            // индикатор редактирования: линия "прорастает" слева направо
            Rectangle {
                anchors.bottom: parent.bottom
                height: Services.Theme.px(2)
                width: edit.activeFocus ? parent.width : 0
                color: note.pinColor
                opacity: 0.85
                Behavior on width { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
            }
        }

        // загнутый уголок
        Rectangle {
            width: Services.Theme.px(20)
            height: width
            rotation: 45
            x: parent.width - width / 2
            y: parent.height - height / 2
            color: Qt.darker(note.paper, 1.14)
            Behavior on color { ColorAnimation { duration: 240 } }
        }

        TextEdit {
            id: edit
            property bool ready: false

            x: note.pad
            y: note.headerH + note.pad * 0.7
            width: card.width - note.pad * 2
            wrapMode: TextEdit.Wrap
            textFormat: TextEdit.PlainText
            font.pixelSize: Services.Theme.px(13)
            color: note.ink
            selectByMouse: true
            selectionColor: Qt.rgba(0, 0, 0, 0.2)
            selectedTextColor: note.ink

            onTextChanged: if (ready) Services.PinService.setText(note.pid, text)

            Keys.onEscapePressed: {
                edit.focus = false
                if (note.layerItem) note.layerItem.forceActiveFocus()
            }

            Text {
                visible: edit.text.length === 0 && !edit.activeFocus
                width: parent.width
                text: "Заметка…"
                font: edit.font
                color: note.ink
                opacity: 0.4
            }
        }
    }

    // ======================================================= булавка
    Item {
        id: pinHead
        width: Services.Theme.px(17)
        height: width
        anchors.horizontalCenter: parent.horizontalCenter
        property real hop: 0     // прыжок при начале ввода (px вверх)
        y: -Services.Theme.px(6) - Services.Theme.px(5) * note.lift - hop
        z: 2
        scale: 1 + 0.12 * note.lift

        SequentialAnimation {
            id: pinHop
            NumberAnimation { target: pinHead; property: "hop"; to: Services.Theme.px(8); duration: 110; easing.type: Easing.OutQuad }
            NumberAnimation { target: pinHead; property: "hop"; to: 0; duration: 260; easing.type: Easing.OutBounce }
        }

        Rectangle {   // тень булавки
            x: Services.Theme.px(1)
            y: Services.Theme.px(3)
            width: parent.width
            height: width
            radius: width / 2
            color: "#000000"
            opacity: 0.28
        }
        Rectangle {
            anchors.fill: parent
            radius: width / 2
            color: note.pinColor
            border.width: 1
            border.color: Qt.darker(note.pinColor, 1.35)
            Behavior on color { ColorAnimation { duration: 240 } }

            Rectangle {   // блик
                x: parent.width * 0.2
                y: parent.height * 0.16
                width: parent.width * 0.34
                height: width
                radius: width / 2
                color: "#ffffff"
                opacity: 0.6
            }
        }
    }

    Connections {
        target: edit
        function onActiveFocusChanged() { if (edit.activeFocus) pinHop.restart() }
    }

    // ===================================== перетаскивание (полоска + булавка)
    Item {
        id: dragZone
        x: 0
        y: -Services.Theme.px(12)
        width: note.width
        height: note.headerH + Services.Theme.px(12)
        z: 1

        DragHandler {
            id: drag
            target: note
            cursorShape: Qt.ClosedHandCursor
            xAxis.minimum: 0
            xAxis.maximum: Math.max(0, (note.sceneW > 0 ? note.sceneW : 1920) - note.width)
            yAxis.minimum: Services.Theme.px(8)
            yAxis.maximum: Math.max(0, (note.sceneH > 0 ? note.sceneH : 1080) - card.height)

            onActiveChanged: {
                if (active) {
                    Services.PinService.raise(note.pid)
                } else {
                    note.swing = 0
                    Services.PinService.setPos(note.pid, note.x, note.y)
                }
            }
        }

        HoverHandler { cursorShape: Qt.OpenHandCursor }
    }

    // ===================================== кнопки (поверх зоны перетаскивания)
    Item {
        z: 3
        x: 0
        y: 0
        width: note.width
        height: note.headerH
        opacity: note.active ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 160 } }

        // смена цвета: кружок показывает, какой цвет будет следующим
        Rectangle {
            id: toneDot
            x: Services.Theme.px(7)
            anchors.verticalCenter: parent.verticalCenter
            width: Services.Theme.px(13)
            height: width
            radius: width / 2
            color: note.nextPaper
            border.width: 1
            border.color: Qt.darker(note.nextPaper, 1.4)
            scale: toneArea.containsMouse ? 1.25 : 1
            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }

            MouseArea {
                id: toneArea
                anchors.fill: parent
                anchors.margins: -Services.Theme.px(4)
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Services.PinService.cycleTone(note.pid)
            }
        }

        // удаление
        Text {
            id: closeGlyph
            anchors.right: parent.right
            anchors.rightMargin: Services.Theme.px(8)
            anchors.verticalCenter: parent.verticalCenter
            text: "\uF00D"
            font.family: Services.Theme.iconFont
            font.pixelSize: Services.Theme.px(12)
            color: note.ink
            opacity: closeArea.containsMouse ? 1 : 0.5
            scale: closeArea.containsMouse ? 1.2 : 1
            Behavior on opacity { NumberAnimation { duration: 120 } }
            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }

            MouseArea {
                id: closeArea
                anchors.fill: parent
                anchors.margins: -Services.Theme.px(6)
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: note.discard()
            }
        }
    }
}
