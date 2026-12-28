import QtQuick
import QtQuick.Layouts
import Quickshell
import "../Services" as Services

// Календарь: месяц с номерами недель (ISO), колесо мыши / стрелки листают
// месяцы, клик по заголовку возвращает на сегодня. Первый день недели - по
// локали системы.
Item {
    id: root

    property var colors

    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property date today: clock.date

    property int viewYear: today.getFullYear()
    property int viewMonth: today.getMonth()      // 0..11
    readonly property int firstDow: Qt.locale().firstDayOfWeek   // 0 = воскресенье

    readonly property real gap: Services.Theme.px(2)
    readonly property real cellW: (width - 7 * gap) / 8
    readonly property real cellH: Services.Theme.px(30)

    implicitHeight: col.implicitHeight

    onVisibleChanged: if (visible) goToday()

    function goToday() {
        viewYear = today.getFullYear()
        viewMonth = today.getMonth()
    }

    function shift(delta) {
        const d = new Date(viewYear, viewMonth + delta, 1)
        viewYear = d.getFullYear()
        viewMonth = d.getMonth()
    }

    function isoWeek(d) {
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()))
        const n = t.getUTCDay() || 7
        t.setUTCDate(t.getUTCDate() + 4 - n)
        const y0 = new Date(Date.UTC(t.getUTCFullYear(), 0, 1))
        return Math.ceil(((t - y0) / 86400000 + 1) / 7)
    }

    // 6 недель x (номер недели + 7 дней)
    function buildCells(year, month, now, fdow) {
        const first = new Date(year, month, 1)
        const offset = (first.getDay() - fdow + 7) % 7
        const out = []
        for (let w = 0; w < 6; w++) {
            const rowStart = new Date(year, month, 1 - offset + w * 7)
            out.push({ kind: "week", text: String(isoWeek(new Date(rowStart.getFullYear(), rowStart.getMonth(), rowStart.getDate() + 3))) })
            for (let i = 0; i < 7; i++) {
                const d = new Date(rowStart.getFullYear(), rowStart.getMonth(), rowStart.getDate() + i)
                out.push({
                    kind: "day",
                    text: String(d.getDate()),
                    inMonth: d.getMonth() === month,
                    weekend: d.getDay() === 0 || d.getDay() === 6,
                    isToday: d.getFullYear() === now.getFullYear() && d.getMonth() === now.getMonth()
                             && d.getDate() === now.getDate()
                })
            }
        }
        return out
    }

    readonly property var cells: buildCells(viewYear, viewMonth, today, firstDow)

    readonly property string monthTitle: {
        const n = Qt.locale().standaloneMonthName(viewMonth, Locale.LongFormat)
        return n.charAt(0).toUpperCase() + n.slice(1) + " " + viewYear
    }

    WheelHandler {
        onWheel: event => root.shift(event.angleDelta.y > 0 ? -1 : 1)
    }

    ColumnLayout {
        id: col
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Services.Theme.px(6)

        // ---- заголовок ------------------------------------------------------
        RowLayout {
            Layout.fillWidth: true

            component NavButton: Rectangle {
                property string glyph
                signal clicked()
                implicitWidth: Services.Theme.px(28)
                implicitHeight: Services.Theme.px(28)
                radius: Services.Theme.px(8)
                color: nav.containsMouse ? Services.Theme.controlHover : Services.Theme.control
                Text {
                    anchors.centerIn: parent
                    text: parent.glyph
                    font.family: Services.Theme.iconFont
                    font.pixelSize: Services.Theme.px(11)
                    color: Services.Theme.fg
                }
                MouseArea {
                    id: nav
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: parent.clicked()
                }
            }

            NavButton { glyph: "\uF053"; onClicked: root.shift(-1) }

            Text {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                text: root.monthTitle
                color: Services.Theme.fg
                font.pixelSize: Services.Theme.px(14)
                font.bold: true

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.goToday()
                }
            }

            NavButton { glyph: "\uF054"; onClicked: root.shift(1) }
        }

        // ---- дни недели + сетка -------------------------------------------------
        GridLayout {
            Layout.fillWidth: true
            columns: 8
            columnSpacing: root.gap
            rowSpacing: root.gap

            Text {
                Layout.preferredWidth: root.cellW
                horizontalAlignment: Text.AlignHCenter
                text: "№"
                color: Services.Theme.fgMuted
                font.pixelSize: Services.Theme.px(10)
            }
            Repeater {
                model: 7
                delegate: Text {
                    required property int index
                    readonly property int dow: (root.firstDow + index) % 7
                    Layout.preferredWidth: root.cellW
                    horizontalAlignment: Text.AlignHCenter
                    text: Qt.locale().dayName(dow, Locale.ShortFormat)
                    color: (dow === 0 || dow === 6) ? Services.Theme.accent : Services.Theme.fgDim
                    font.pixelSize: Services.Theme.px(10)
                    font.bold: true
                }
            }

            Repeater {
                model: root.cells
                delegate: Item {
                    id: cell
                    required property var modelData
                    readonly property bool isDay: modelData.kind === "day"

                    Layout.preferredWidth: root.cellW
                    Layout.preferredHeight: root.cellH

                    Rectangle {
                        anchors.centerIn: parent
                        width: Math.min(parent.width, parent.height)
                        height: width
                        radius: width / 2
                        visible: cell.isDay && (cell.modelData.isToday || dayHover.hovered)
                        color: cell.modelData.isToday ? Services.Theme.accent : Services.Theme.hover
                    }

                    Text {
                        anchors.centerIn: parent
                        text: cell.modelData.text
                        font.pixelSize: Services.Theme.px(cell.isDay ? 12 : 10)
                        font.bold: cell.isDay && cell.modelData.isToday
                        color: {
                            if (!cell.isDay) return Services.Theme.fgMuted
                            if (cell.modelData.isToday) return Services.Theme.onAccent
                            if (!cell.modelData.inMonth) return Services.Theme.fgMuted
                            return cell.modelData.weekend ? Services.Theme.accent : Services.Theme.fg
                        }
                        opacity: cell.isDay && !cell.modelData.inMonth ? 0.6 : 1
                    }

                    HoverHandler { id: dayHover }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Services.Theme.track
        }

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: {
                const s = Qt.locale().toString(root.today, "dddd, d MMMM yyyy")
                return s.charAt(0).toUpperCase() + s.slice(1) + "  ·  неделя " + root.isoWeek(root.today)
            }
            color: Services.Theme.fgDim
            font.pixelSize: Services.Theme.px(11)
        }
    }
}
