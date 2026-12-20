pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Keep-awake state. One logind inhibitor blocks hypridle (idle) and lid-close
// suspend (handle-lid-switch).
//
//   quickshell -p ~/.config/quickshell/shell.qml ipc call overlay toggle caffeine
Singleton {
    id: root

    property bool enabled: false

    function toggle() {
        root.enabled = !root.enabled;
    }

    Process {
        command: ["systemd-inhibit", "--what=idle:handle-lid-switch", "--who=Quickshell caffeine", "--why=Caffeine mode is active", "sleep", "infinity"]
        running: root.enabled
    }
}
