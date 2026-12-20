pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Screen recording state. scripts/record.sh owns gpu-screen-recorder (so a
// quickshell restart never kills a recording) and reports here over IPC:
//
//   quickshell -p ~/.config/quickshell/shell.qml ipc call record started <file> <epoch>
//   quickshell -p ~/.config/quickshell/shell.qml ipc call record stopped <file> <exit code>
//   quickshell -p ~/.config/quickshell/shell.qml ipc call record status
Singleton {
    id: root

    property bool active: false
    property bool arming: false     // "Recording" flash before capture starts (record.sh waits 0.8s)
    property string file: ""
    property real startedAt: 0      // epoch ms
    property int elapsed: 0         // seconds
    property string lastFile: ""
    property bool lastOk: true
    property int stopCount: 0       // bumps on every stop (indicator watches it)

    readonly property string script: Quickshell.shellDir + "/scripts/record.sh"

    function stop() {
        run.command = ["bash", root.script, "stop"];
        run.running = true;
    }

    function openLast() {
        if (root.lastFile === "")
            return;
        run.command = ["xdg-open", root.lastFile];
        run.running = true;
    }

    function fmt(s) {
        const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60, sec = s % 60;
        const mm = h > 0 ? String(m).padStart(2, "0") : String(m);
        return (h > 0 ? h + ":" : "") + mm + ":" + String(sec).padStart(2, "0");
    }

    function markStarted(f, epoch) {
        root.file = f;
        root.startedAt = epoch * 1000;
        root.elapsed = Math.max(0, Math.floor((Date.now() - root.startedAt) / 1000));
        root.active = true;
    }

    Process { id: run }

    Timer { id: armTimer; interval: 550; onTriggered: root.arming = false }

    Timer {
        interval: 1000
        repeat: true
        running: root.active
        onTriggered: root.elapsed = Math.max(0, Math.floor((Date.now() - root.startedAt) / 1000))
    }

    // Pick up a recording that was already running when the shell started.
    Process {
        running: true
        command: ["sh", "-c", "f=\"${XDG_RUNTIME_DIR:-/tmp}/qs-record\"; [ -f \"$f\" ] && kill -0 \"$(sed -n 3p \"$f\")\" 2>/dev/null && cat \"$f\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.trim().split("\n");
                if (l.length >= 2)
                    root.markStarted(l[0], Number(l[1]));
            }
        }
    }

    IpcHandler {
        target: "record"

        function arm(): void {
            root.arming = true;
            armTimer.restart();
        }

        function started(file: string, epoch: string): void {
            root.arming = false;
            root.markStarted(file, Number(epoch));
        }

        function stopped(file: string, code: string): void {
            root.active = false;
            root.lastFile = file;
            root.lastOk = code === "0";
            root.stopCount++;
        }

        function stop(): void {
            root.stop();
        }

        function status(): string {
            return root.active ? "recording " + root.fmt(root.elapsed) + " " + root.file : "idle";
        }
    }
}
