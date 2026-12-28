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
            console.log("[translate] ввод: " + JSON.stringify(root.searchText)
                        + " -> текст=" + JSON.stringify(q.text) + ", язык=" + q.lang
                        + " (запрос через 400 мс после паузы)")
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

    // ------------------------------------------------------------------
    // Сервисы перевода по очереди: если один недоступен (в логах это было
    // curl 35 / TLS eof до translate.googleapis.com - соединение режется по
    // пути), пробуем следующий. Сработавший запоминаем и в следующий раз
    // начинаем с него. У каждого - свой хост, поэтому блокировка одного не
    // мешает остальным.
    // ------------------------------------------------------------------
    readonly property string httpMarker: "__HTTP_CODE__"

    function cyr(t) { return /[а-яёіїєґ]/i.test(t) }

    readonly property var providers: [
        {
            name: "google",
            build: function (q) {
                return ["-G", "https://translate.googleapis.com/translate_a/single",
                        "-d", "client=gtx", "-d", "sl=auto", "-d", "tl=" + q.lang, "-d", "dt=t",
                        "--data-urlencode", "q=" + q.text]
            },
            parse: function (body) {
                var d = JSON.parse(body), parts = []
                for (var i = 0; i < d[0].length; i++)
                    if (d[0][i][0]) parts.push(d[0][i][0])
                return { text: parts.join(""), src: d[2] || "" }
            }
        },
        {
            name: "mymemory",
            build: function (q) {
                // MyMemory требует язык источника; "Autodetect" - если не угадали
                var sl = root.cyr(q.text) ? "ru" : (q.lang === "ru" ? "en" : "Autodetect")
                return ["-G", "https://api.mymemory.translated.net/get",
                        "--data-urlencode", "q=" + q.text,
                        "--data-urlencode", "langpair=" + sl + "|" + q.lang]
            },
            parse: function (body) {
                var d = JSON.parse(body)
                var t = d.responseData ? String(d.responseData.translatedText || "") : ""
                if (Number(d.responseStatus) !== 200 || /MYMEMORY WARNING|INVALID/i.test(t))
                    throw new Error("MyMemory: " + (d.responseDetails || t || "статус " + d.responseStatus))
                return { text: t, src: "" }
            }
        },
        {
            name: "lingva",
            build: function (q) {
                return ["https://lingva.ml/api/v1/auto/" + q.lang + "/" + encodeURIComponent(q.text)]
            },
            parse: function (body) {
                var d = JSON.parse(body)
                return { text: String(d.translation || ""), src: "" }
            }
        }
    ]

    property int trGood: 0            // индекс сервиса, сработавшего в прошлый раз
    property var trChain: []          // порядок сервисов для текущего запроса
    property int trAttempt: 0
    property var trFails: []
    property var trQ: null
    property string trVia: ""
    property double trStarted: 0
    // процесс curl сообщает о конце двумя событиями (stdout закрыт, процесс
    // завершён) - решаем, когда пришли оба
    property string trBody: ""
    property int trExit: -1
    property bool trGotBody: false
    property bool trGotExit: false

    function startTranslate() {
        if (trProc.running) { trDirty = true; return }
        var q = parseTr(root.searchText)
        if (q === null || q.text.length === 0) { trBusy = false; return }
        trDirty = false
        trLang = q.lang
        trBusy = true
        trQ = q
        trFails = []
        // начинаем с последнего удачного
        var chain = [trGood]
        for (var i = 0; i < providers.length; i++)
            if (i !== trGood) chain.push(i)
        trChain = chain
        trAttempt = 0
        runAttempt()
    }

    function runAttempt() {
        var p = providers[trChain[trAttempt]]
        // -S: причина ошибки в stderr; -w: приписать HTTP-код в конец вывода
        var cmd = ["curl", "-s", "-S", "--connect-timeout", "4", "--max-time", "8"]
            .concat(p.build(trQ))
            .concat(["-w", "\n" + root.httpMarker + "%{http_code}"])
        trGotBody = false
        trGotExit = false
        trBody = ""
        trStarted = Date.now()
        trProc.command = cmd
        console.log("[translate] попытка " + (trAttempt + 1) + "/" + trChain.length
                    + " [" + p.name + "]: " + cmd.map(function (a) { return JSON.stringify(a) }).join(" "))
        trProc.running = true
    }

    function maybeFinish() {
        if (!trGotBody || !trGotExit) return
        var p = providers[trChain[trAttempt]]

        // тело + HTTP-код, приписанный curl'ом
        var body = trBody, http = ""
        var k = trBody.lastIndexOf(root.httpMarker)
        if (k >= 0) {
            body = trBody.substring(0, k).replace(/\n$/, "")
            http = trBody.substring(k + root.httpMarker.length).trim()
        }
        console.log("[translate] [" + p.name + "] ответ: curl=" + trExit + ", HTTP " + (http || "?") + ", "
                    + (Date.now() - trStarted) + " мс, " + body.length + " байт; начало: "
                    + JSON.stringify(body.substring(0, 160)))

        var res = null, why = ""
        if (trExit !== 0) {
            var hint = {6: "DNS", 7: "нет соединения", 28: "таймаут", 35: "TLS", 56: "обрыв", 60: "сертификат"}[trExit]
            why = "curl " + trExit + (hint ? " (" + hint + ")" : "")
        } else {
            try {
                res = p.parse(body)
                if (!res.text) { res = null; why = "пустой ответ, HTTP " + http }
            } catch (e) {
                res = null
                why = "ответ не разобран, HTTP " + http + " (" + e + ")"
            }
        }

        if (res) {
            trGood = trChain[trAttempt]
            trResult = res.text
            trDetected = res.src
            trVia = p.name
            trError = ""
            console.log("[translate] [" + p.name + "] результат: " + JSON.stringify(res.text))
            trBusy = trDirty
            if (trDirty) startTranslate()
            return
        }

        console.warn("[translate] [" + p.name + "] не удалось: " + why)
        trFails = trFails.concat([p.name + ": " + why])
        if (trAttempt + 1 < trChain.length) {
            trAttempt++
            runAttempt()
            return
        }
        trResult = ""
        trError = trFails.join("; ")
        console.warn("[translate] все сервисы недоступны: " + trError)
        trBusy = false
        if (trDirty) startTranslate()
    }

    Timer { id: trDebounce; interval: 400; onTriggered: root.startTranslate() }

    Process {
        id: trProc
        stdout: StdioCollector {
            onStreamFinished: { root.trBody = text; root.trGotBody = true; root.maybeFinish() }
        }
        stderr: StdioCollector { id: trErr }
        onExited: (code, status) => {
            if (trErr.text.length > 0)
                console.log("[translate] stderr: " + trErr.text.trim())
            root.trExit = code
            root.trGotExit = true
            root.maybeFinish()
        }
    }

    Process {
        id: copyProc
        stderr: StdioCollector { id: copyErr }
        onExited: (code, status) => console.log("[translate] wl-copy завершился: код=" + code
            + (copyErr.text.length > 0 ? ", stderr: " + copyErr.text.trim() : ""))
    }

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
                     + (root.trVia !== "google" && root.trVia !== "" ? "  ·  " + root.trVia : "")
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
            console.log("[translate] копирую в буфер: " + JSON.stringify(root.trResult))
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
