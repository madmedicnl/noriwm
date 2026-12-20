pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Backlight level of the built-in panel, via brightnessctl. The brightness
// keys (hyprland.lua) change it outside the shell and then call
// `ipc call osd brightness` → refresh(), so the OSD shows at once.
Singleton {
    id: root

    property int percent: 0
    property bool known: false

    function refresh() {
        if (!readProcess.running)
            readProcess.running = true;
    }

    // Absolute level (0..100) from the overlay's level tile. Linear, so it
    // matches what -m reads back. Drags coalesce into one write at a time.
    property int pending: -1

    function set(value) {
        root.percent = Math.max(1, Math.min(100, Math.round(value)));
        root.pending = root.percent;
        if (!writeProcess.running)
            root.flush();
    }

    function flush() {
        if (root.pending < 0)
            return;
        writeProcess.exec(["brightnessctl", "-c", "backlight", "-n2", "set", root.pending + "%"]);
        root.pending = -1;
    }

    Process {
        id: readProcess

        command: ["brightnessctl", "-c", "backlight", "-m"]

        stdout: StdioCollector {
            waitForEnd: true

            onStreamFinished: {
                // device,class,current,percent%,max
                const fields = text.trim().split(",");
                if (fields.length < 4)
                    return;
                const parsed = parseInt(fields[3].replace("%", ""), 10);
                if (isNaN(parsed))
                    return;
                root.percent = parsed;
                root.known = true;
            }
        }
    }

    Process {
        id: writeProcess
        onRunningChanged: if (!running) root.flush()
    }

    // Also changed by hypridle and other tools: polled as a fallback.
    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
