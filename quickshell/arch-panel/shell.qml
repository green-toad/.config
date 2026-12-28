//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1

import QtQuick
import Quickshell
import "Kaomoji" as Kaomoji

// Один процесс qs вместо трёх: панель, рабочий стол (часы + заметки) и
// выбор каомодзи.
ShellRoot {
    id: root

    Panel {
        id: panel
    }

    // часы и заметки на рабочем столе (слой под окнами)
    DesktopLayer {}

    // каомодзи-пикер (qs ipc call kaomoji show_pan / hide_pan)
    Kaomoji.Picker {}
}
