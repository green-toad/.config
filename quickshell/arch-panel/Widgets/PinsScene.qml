import QtQuick
import "../Services" as Services

// Полотно с заметками (внутри окна рабочего стола DesktopLayer).
// `bounds` - габариты области под заметками: только она принимает клики мыши.
Item {
    id: scene

    focus: true

    property int tick: 0
    readonly property var bounds: {
        tick
        const n = rep.count
        let x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9, any = false
        for (let i = 0; i < n; i++) {
            const it = rep.itemAt(i)
            if (!it) continue
            any = true
            const p = it.boundsPad
            x0 = Math.min(x0, it.x - p)
            y0 = Math.min(y0, it.y - p)
            x1 = Math.max(x1, it.x + it.width + p)
            y1 = Math.max(y1, it.y + it.height + p)
        }
        if (!any) return { x: 0, y: 0, w: 0, h: 0 }
        x0 = Math.max(0, x0)
        y0 = Math.max(0, y0)
        return { x: Math.round(x0), y: Math.round(y0),
                 w: Math.round(Math.max(0, x1 - x0)), h: Math.round(Math.max(0, y1 - y0)) }
    }

    Repeater {
        id: rep
        model: Services.PinService.model

        onItemAdded: scene.tick++
        onItemRemoved: scene.tick++

        delegate: PinNote {
            layerItem: scene
        }
    }
}
