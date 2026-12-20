//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1

import QtQuick
import Quickshell

ShellRoot {
    id: root

    Panel {
        id: panel
    }

    // заметки на рабочем столе (слой под окнами)
    PinsLayer {}
}
