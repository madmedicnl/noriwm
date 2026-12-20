import QtQuick
import Quickshell
import Quickshell.Wayland

// One per screen: the morph layer (LockMorph). Above everything, no input.
// Stays mapped at 1×1 while idle: mapping a fresh layer surface takes
// 300ms+, a resize lands next frame.
PanelWindow {
    id: win

    color: "transparent"

    WlrLayershell.namespace: "quickshell-lock-morph"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    mask: Region {}

    anchors { top: true; left: true }
    implicitWidth: LockMorph.shown ? win.screen.width : 1
    implicitHeight: LockMorph.shown ? win.screen.height : 1

    // First frame drawn at full size → the lock may be released.
    Connections {
        target: face.Window.window
        function onFrameSwapped() {
            if (LockMorph.awaitingFrame && win.height === win.screen.height)
                LockMorph.presented();
        }
    }

    LockFace {
        id: face
        width: win.screen.width
        height: win.screen.height
        visible: LockMorph.shown
        live: false
        t: LockMorph.t
        ui: LockMorph.ui
        out: LockMorph.out
        fromSlot: LockMorph.fromOverlay
    }
}
