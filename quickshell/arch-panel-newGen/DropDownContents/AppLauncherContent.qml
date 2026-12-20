import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import "../Services" as Services

Item {
    id: root

    property var colors

    signal appLaunched()

    property string searchText: ""

    // ------------------------------------------------------------------
    // Переводчик: "tr: текст" - перевести (кириллица -> en, иначе -> ru),
    // "tr:de текст" - перевести на указанный язык. Единственный пункт списка -
    // результат; Enter / клик копирует его в буфер (нужен wl-clipboard).
    // ------------------------------------------------------------------
    readonly property var knownLangs: ["en", "ru", "fi", "de", "fr", "es", "it", "pt", "uk", "pl",
        "sv", "no", "da", "nl", "cs", "ja", "zh", "ko", "tr", "ar", "el", "hu", "ro", "bg", "et", "lv", "lt"]

    // null - обычный поиск; иначе { text, lang }
    function parseTr(str) {
        var m = /^tr:\s*([\s\S]*)$/i.exec(str)
        if (!m) return null
        var rest = m[1], lang = ""
        var l = /^([a-z]{2})\s+([\s\S]+)$/i.exec(rest)
        if (l && root.knownLangs.indexOf(l[1].toLowerCase()) >= 0) {
            lang = l[1].toLowerCase()
            rest = l[2]
        }
        rest = rest.trim()
        if (lang === "") lang = /[а-яёіїєґ]/i.test(rest) ? "en" : "ru"
        return { text: rest, lang: lang }
    }

    readonly property var trQuery: parseTr(root.searchText)

    property string trResult: ""
    property string trDetected: ""
    property string trError: ""
    property bool trBusy: false
    property bool trDirty: false
    property string trLang: ""

    onSearchTextChanged: {
        var q = parseTr(root.searchText)
        if (q !== null && q.text.length > 0) {
            trBusy = true
            trError = ""
            trDebounce.restart()
        } else {
            trDebounce.stop()
            trBusy = false
            trResult = ""
            trError = ""
        }
    }

    function startTranslate() {
        if (trProc.running) { trDirty = true; return }
        var q = parseTr(root.searchText)
        if (q === null || q.text.length === 0) { trBusy = false; return }
        trDirty = false
        trLang = q.lang
        trBusy = true
        trProc.command = ["curl", "-s", "--max-time", "8", "-G",
            "https://translate.googleapis.com/translate_a/single",
            "-d", "client=gtx", "-d", "sl=auto", "-d", "tl=" + q.lang, "-d", "dt=t",
            "--data-urlencode", "q=" + q.text]
        trProc.running = true
    }

    function onTranslated(out) {
        try {
            var data = JSON.parse(out)
            var parts = []
            for (var i = 0; i < data[0].length; i++)
                if (data[0][i][0]) parts.push(data[0][i][0])
            trResult = parts.join("")
            trDetected = data[2] || ""
            trError = trResult.length === 0 ? "пустой ответ" : ""
        } catch (e) {
            trResult = ""
            trError = "нет ответа от сервиса (проверьте сеть)"
        }
        trBusy = trDirty
    }

    Timer { id: trDebounce; interval: 400; onTriggered: root.startTranslate() }

    Process {
        id: trProc
        stdout: StdioCollector { onStreamFinished: root.onTranslated(text) }
        onExited: (code, status) => {
            if (code !== 0) { root.trError = "не удалось связаться с сервисом"; root.trBusy = false }
            if (root.trDirty) root.startTranslate()
        }
    }

    Process { id: copyProc }

    property var filteredApps: {
        // ---- режим перевода: один пункт ----
        if (root.trQuery !== null) {
            var q0 = root.trQuery, nm, sb
            if (q0.text.length === 0) {
                nm = "Введите текст для перевода"
                sb = "tr: текст  ·  tr:de текст - на другой язык"
            } else if (root.trError.length > 0 && !root.trBusy) {
                nm = "Не удалось перевести"
                sb = root.trError
            } else if (root.trResult.length === 0) {
                nm = "Перевожу…"
                sb = "→ " + q0.lang
            } else {
                nm = root.trResult
                sb = (root.trDetected ? root.trDetected + " " : "") + "→ " + root.trLang
                     + (root.trBusy ? "  ·  обновляю…" : "  ·  Enter - скопировать")
            }
            return [{ translate: true, ready: root.trResult.length > 0 && !root.trBusy,
                      name: nm, genericName: sb, icon: "" }]
        }

        var q = root.searchText.toLowerCase().trim()
        var all = DesktopEntries.applications.values
        if (q.length === 0)
            return all
        var out = []
        for (var i = 0; i < all.length; i++) {
            var e = all[i]
            var hay = ((e.name || "") + " " + (e.genericName || "") + " " +
                       (e.comment || "") + " " + (e.keywords || []).join(" ")).toLowerCase()
            if (hay.indexOf(q) !== -1)
                out.push(e)
        }
        return out
    }

    onFilteredAppsChanged: appList.currentIndex = filteredApps.length > 0 ? 0 : -1

    function launch(entry) {
        if (!entry)
            return
        if (entry.translate === true) {
            if (!entry.ready) return
            copyProc.command = ["wl-copy", "--", root.trResult]
            copyProc.running = true
            root.appLaunched()
            return
        }
        entry.execute()
        root.appLaunched()
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Services.Theme.px(8)

        ListView {
            id: appList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: root.filteredApps
            highlightMoveDuration: 200

            delegate: Rectangle {
                width: appList.width
                height: modelData.translate === true
                        ? Math.max(Services.Theme.px(44), row.implicitHeight + Services.Theme.px(16))
                        : Services.Theme.px(44)
                radius: Services.Theme.px(8)
                color: ListView.isCurrentItem ? Services.Theme.selection : "transparent"

                RowLayout {
                    id: row
                    anchors.fill: parent
                    anchors.margins: Services.Theme.px(8)
                    spacing: Services.Theme.px(10)

                    Text {
                        visible: modelData.translate === true
                        Layout.preferredWidth: Services.Theme.px(24)
                        horizontalAlignment: Text.AlignHCenter
                        text: "\uF1AB"
                        font.family: Services.Theme.iconFont
                        font.pixelSize: Services.Theme.px(18)
                        color: Services.Theme.accent
                    }

                    IconImage {
                        visible: modelData.translate !== true
                        Layout.preferredWidth: Services.Theme.px(24)
                        Layout.preferredHeight: Services.Theme.px(24)
                        source: modelData.icon ? Quickshell.iconPath(modelData.icon) : ""
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0

                        Text {
                            Layout.fillWidth: true
                            text: modelData.name
                            color: Services.Theme.fg
                            font.pixelSize: Services.Theme.px(14)
                            elide: Text.ElideRight
                            wrapMode: modelData.translate === true ? Text.Wrap : Text.NoWrap
                            maximumLineCount: modelData.translate === true ? 8 : 1
                        }
                        Text {
                            Layout.fillWidth: true
                            visible: text.length > 0
                            text: modelData.genericName
                            color: Services.Theme.fgDim
                            font.pixelSize: Services.Theme.px(11)
                            elide: Text.ElideRight
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: appList.currentIndex = index
                    onClicked: root.launch(modelData)
                }
            }
        }

        TextField {
            id: searchField
            Layout.fillWidth: true
            focus: true
            placeholderText: "\uf002 Search  ·  tr: перевод"
            font.family: "Symbols Nerd Font"
            font.pixelSize: Services.Theme.px(13)

            color: Services.Theme.fg
            placeholderTextColor: Services.Theme.fgMuted
            selectionColor: Services.Theme.selection
            selectedTextColor: Services.Theme.fg

            background: Rectangle {
                implicitHeight: Services.Theme.px(36)
                radius: Services.Theme.px(11)
                color: Services.Theme.well
                border.color: Services.Theme.track
                border.width: 1
            }

            onTextChanged: root.searchText = text
            onAccepted: root.launch(root.filteredApps[appList.currentIndex])

            onActiveFocusChanged: if (activeFocus) text = ""

            Keys.onDownPressed: appList.currentIndex =
                Math.min(appList.currentIndex + 1, root.filteredApps.length - 1)
            Keys.onUpPressed: appList.currentIndex =
                Math.max(appList.currentIndex - 1, 0)
        }
    }
}
