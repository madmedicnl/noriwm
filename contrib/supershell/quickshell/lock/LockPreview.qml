import QtQuick
import Quickshell
import Quickshell.Wayland
import "../theme"
import "../services"

// The lock face without the lock (no PAM, no keyboard, no WlSessionLock):
// overlay→lock morph, typing, submit (pulse), wrong, typing, won, unlock
// reverse; then quits. Never calls Lock.lock().
//
// Must run from the config root (qmlscanner won't resolve ../ imports otherwise):
//   cd ~/.config/quickshell && sed 's|^import "\.\./theme"|import "theme"\nimport "lock"|; s|^import "\.\./|import "|' \
//     lock/LockPreview.qml > _lp.qml && quickshell -p "$PWD/_lp.qml"; rm _lp.qml
// Note: this pulls in the real Notifications (a second notification server); the
// scratch harness used while building this stubbed it out.
ShellRoot {
    PanelWindow {
        color: "transparent"

        WlrLayershell.namespace: "quickshell-lock-preview"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        mask: Region {}

        anchors { top: true; left: true; right: true; bottom: true }

        LockFace {
            id: face
            anchors.fill: parent
            live: false
            t: 0
            wallpaper: Quickshell.env("QS_LOCK_WALL") || Wallpapers.current
        }

        SequentialAnimation {
            running: true

            ScriptAction { script: Lock.reset() }
            PauseAnimation { duration: 800 }
            NumberAnimation { target: face; property: "t"; to: 1; duration: 340; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.latchCurve }
            PauseAnimation { duration: 900 }
            ScriptAction { script: Lock.buffer = "1" }
            PauseAnimation { duration: 250 }
            ScriptAction { script: Lock.buffer = "12" }
            PauseAnimation { duration: 250 }
            ScriptAction { script: Lock.buffer = "123" }
            PauseAnimation { duration: 250 }
            ScriptAction { script: { Lock.buffer = "1234"; Lock.state = "checking"; } }
            PauseAnimation { duration: 1200 }
            ScriptAction { script: { Lock.buffer = ""; Lock.state = "failed"; } }
            PauseAnimation { duration: 1400 }
            ScriptAction { script: Lock.buffer = "4" }
            PauseAnimation { duration: 250 }
            ScriptAction { script: Lock.buffer = "43" }
            PauseAnimation { duration: 250 }
            ScriptAction { script: Lock.buffer = "432" }
            PauseAnimation { duration: 250 }
            ScriptAction { script: { Lock.buffer = "4321"; Lock.state = "checking"; } }
            PauseAnimation { duration: 250 }
            ScriptAction { script: { Lock.buffer = ""; Lock.state = "won"; } }
            PauseAnimation { duration: 100 }
            ParallelAnimation {
                NumberAnimation { target: face; property: "ui"; to: 0; duration: 90; easing.type: Easing.OutCubic }
                NumberAnimation { target: face; property: "out"; to: 1; duration: 300; easing.type: Easing.OutCubic }
            }
            PauseAnimation { duration: 600 }
            ScriptAction { script: Qt.quit() }
        }
    }
}
