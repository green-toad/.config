pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Заметки-"пины": модель + хранение в JSON.
//
// Файл: $XDG_DATA_HOME/arch-panel/pins.json (обычно ~/.local/share/arch-panel/).
// Он ВНЕ папки проекта, поэтому не попадает в репозиторий: на каждом
// устройстве свой набор заметок.
Singleton {
    id: root

    readonly property string dir: {
        const x = Quickshell.env("XDG_DATA_HOME")
        return (x && x.length > 0 ? x : Quickshell.env("HOME") + "/.local/share") + "/arch-panel"
    }
    readonly property string file: dir + "/pins.json"

    readonly property int toneCount: 6

    // Роли модели: pid, posX, posY, noteText, tone, tilt, zi
    // (имена x/y/text не используем - они конфликтуют со свойствами делегата)
    property alias model: pins
    property int topZ: 1
    property string freshPid: ""     // только что созданная заметка (взять фокус)
    property bool loaded: false      // пока файл не прочитан - не пишем (не затрём)
    property bool dirReady: false

    ListModel { id: pins }

    function indexOf(pid) {
        for (let i = 0; i < pins.count; i++)
            if (pins.get(i).pid === pid) return i
        return -1
    }

    // ---- операции ---------------------------------------------------------
    function create() {
        const n = pins.count
        const w = Theme.px(210)
        const pid = Date.now().toString(36) + Math.floor(Math.random() * 1e6).toString(36)
        topZ += 1
        pins.append({
            pid: pid,
            // каскадом под панелью, чтобы новые не ложились ровно друг на друга
            posX: Math.round((Profile.sw - w) / 2 + ((n % 6) - 2.5) * Theme.px(30)),
            posY: Math.round(Theme.px(110) + (n % 6) * Theme.px(26)),
            noteText: "",
            tone: Math.floor(Math.random() * toneCount),
            tilt: Math.round((Math.random() - 0.5) * 44) / 10,
            zi: topZ
        })
        freshPid = pid
        scheduleSave()
    }

    function remove(pid) {
        const i = indexOf(pid)
        if (i < 0) return
        pins.remove(i)
        scheduleSave()
    }

    function setText(pid, t) {
        const i = indexOf(pid)
        if (i < 0) return
        pins.setProperty(i, "noteText", t)
        scheduleSave()
    }

    function setPos(pid, x, y) {
        const i = indexOf(pid)
        if (i < 0) return
        pins.setProperty(i, "posX", Math.round(x))
        pins.setProperty(i, "posY", Math.round(y))
        scheduleSave()
    }

    function raise(pid) {
        const i = indexOf(pid)
        if (i < 0 || pins.get(i).zi === topZ) return
        topZ += 1
        pins.setProperty(i, "zi", topZ)
        scheduleSave()
    }

    function cycleTone(pid) {
        const i = indexOf(pid)
        if (i < 0) return
        pins.setProperty(i, "tone", (pins.get(i).tone + 1) % toneCount)
        scheduleSave()
    }

    // ---- хранение ------------------------------------------------------------
    function scheduleSave() { saveTimer.restart() }

    function saveNow() {
        if (!loaded || !dirReady) { saveTimer.restart(); return }
        const arr = []
        for (let i = 0; i < pins.count; i++) {
            const p = pins.get(i)
            arr.push({ id: p.pid, x: p.posX, y: p.posY, text: p.noteText,
                       tone: p.tone, tilt: p.tilt, z: p.zi })
        }
        fv.setText(JSON.stringify(arr, null, 2))
    }

    function parse(raw) {
        try {
            const arr = JSON.parse(raw)
            if (!Array.isArray(arr)) throw new Error("not an array")
            let maxZ = 1
            for (const p of arr) {
                const z = Number(p.z) || 1
                maxZ = Math.max(maxZ, z)
                pins.append({
                    pid: String(p.id || (Date.now().toString(36) + Math.random().toString(36).slice(2, 6))),
                    posX: Number(p.x) || 0,
                    posY: Number(p.y) || 0,
                    noteText: String(p.text || ""),
                    tone: (Number(p.tone) || 0) % toneCount,
                    tilt: Number(p.tilt) || 0,
                    zi: z
                })
            }
            topZ = maxZ
        } catch (e) {
            // файл повреждён: сохраняем копию, чтобы не потерять при перезаписи
            console.warn("pins.json не читается (" + e + "), копия: pins.json.bad")
            backup.running = true
        }
        loaded = true
    }

    Timer { id: saveTimer; interval: 500; onTriggered: root.saveNow() }

    Process {
        command: ["mkdir", "-p", root.dir]
        running: true
        onExited: root.dirReady = true
    }

    Process {
        id: backup
        command: ["cp", "-f", root.file, root.file + ".bad"]
    }

    FileView {
        id: fv
        path: root.file
        atomicWrites: true
        onLoaded: root.parse(fv.text())
        // файла ещё нет (первый запуск) - начинаем с пустого стола
        onLoadFailed: error => { root.loaded = true }
        onSaveFailed: error => console.warn("не удалось сохранить заметки: " + error)
    }

    IpcHandler {
        target: "pins"

        function add(): void { root.create() }
    }
}
