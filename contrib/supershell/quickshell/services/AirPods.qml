pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth

// AirPods battery via librepods (nixpkgs). AirPods only report battery over
// Apple's own protocol, which librepods speaks. It has no API, so we run it
// with debug logging and read the raw battery packets it prints:
//   04000400 0400 <n> then n × [component level status 01]
//   component 02 = right, 04 = left, 08 = case
//   status 01 = charging, 02 = on battery, 04 = not connected
// Shown only while the AirPods librepods found are connected.
Singleton {
    id: root

    property string address: ""
    property var parts: ({})   // "left" / "right" / "case" → { level, charging }

    readonly property bool connected: address !== "" && Bluetooth.devices.values.some(d => d && d.address === address && d.connected)

    function part(name) {
        const p = connected ? parts[name] : undefined;
        return p ?? { level: 0, charging: false };
    }
    readonly property var left: part("left")
    readonly property var right: part("right")
    readonly property var casePart: part("case")
    readonly property bool available: left.level > 0 || right.level > 0 || casePart.level > 0

    function parse(line) {
        let m = line.match(/AirPods:\s+"([0-9A-F:]{17})"/i);
        if (m) {
            address = m[1].toUpperCase();
            return;
        }
        m = line.match(/Received:\s+"040004000400([0-9a-f]+)"/i);
        if (!m)
            return;
        const hex = m[1];
        const n = parseInt(hex.substr(0, 2), 16);
        const names = { 2: "right", 4: "left", 8: "case" };
        const next = Object.assign({}, parts);
        for (let i = 0; i < n; i++) {
            const o = 2 + i * 10;
            if (o + 8 > hex.length)
                break;
            const name = names[parseInt(hex.substr(o, 2), 16)];
            if (!name)
                continue;
            const level = parseInt(hex.substr(o + 4, 2), 16);
            const status = parseInt(hex.substr(o + 6, 2), 16);
            next[name] = status === 4 || level > 100 ? { level: 0, charging: false } : { level: level, charging: status === 1 };
        }
        parts = next;
    }

    // It outlives a shell restart (and a 2nd copy just pops its window), so
    // replace any old one.
    Process {
        id: proc
        running: true
        command: ["sh", "-c", "pkill -x .librepods-wrap; pkill -x librepods; while pgrep -x 'librepods|.librepods-wrap' >/dev/null; do sleep 0.2; done; exec librepods --hide --debug"]
        environment: ({
                QT_LOGGING_RULES: "*.debug=true;qt.*.debug=false",
                QT_FORCE_STDERR_LOGGING: "1"
            })
        stdout: SplitParser { onRead: line => root.parse(line) }
        stderr: SplitParser { onRead: line => root.parse(line) }
        onExited: {
            root.parts = {};
            restart.start();
        }
    }
    Timer {
        id: restart
        interval: 10000
        onTriggered: proc.running = true
    }
}
