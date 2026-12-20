pragma Singleton

import QtQuick
import Quickshell
import "../services"
import "../theme"

// Overlay ↔ lock morph (docs/super-overlay-design.md → "Lockscreen").
// LockMorphWindow (a layer surface, in LockScreen) draws a LockFace with these
// values; the session lock surface draws the same face at its final frame.
//
//   start()   300ms morph in, then Lock.lock(). Always locks: if the morph
//             stalls, a fallback locks anyway.
//   (unlock)  LockScreen calls leave() on "won": the layer draws the final
//             frame under the lock, then Lock.release() and the reveal.
Singleton {
    id: root

    // "idle" | "in" | "held" | "out"
    property string phase: "idle"
    readonly property bool shown: phase !== "idle"
    readonly property bool leaving: phase === "out"

    property real t: 0
    property real ui: 0
    property real out: 0
    property bool fromOverlay: false

    // Call BEFORE closing the overlay (it reads whether the overlay is up).
    function start() {
        if (Lock.locked)
            return;
        if (root.phase === "in")
            return;
        outAnim.stop();
        releaseTimer.stop();
        root.fromOverlay = OverlayState.shown;
        Lock.reset();
        root.t = 0;
        root.ui = 1;
        root.out = 0;
        root.phase = "in";
        inAnim.restart();
        fallback.restart();
    }

    // Session lock confirmed (all outputs covered). The layer stays up under
    // the lock at its final frame: unlocking then reveals a surface that is
    // already on screen (re-growing it from 1×1 at unlock flashed the bare
    // desktop for a frame).
    function covered() {
        if (root.phase === "held" || root.phase === "in") {
            inAnim.stop();
            root.t = 1;
            root.phase = "held";
        }
    }

    function leave() {
        if (root.phase === "out")
            return;
        inAnim.stop();
        if (root.phase === "held") {
            // already drawn under the lock: release straight away
            root.t = 1;
            root.ui = 1;
            root.out = 0;
            root.phase = "out";
            root.doRelease();
            return;
        }
        root.t = 1;
        root.ui = 1;
        root.out = 0;
        root.phase = "out";
        // Release once the layer has drawn the final frame behind the lock
        // (LockMorphWindow → presented()); the timer releases regardless.
        root.awaitingFrame = true;
        releaseTimer.restart();
    }

    property bool awaitingFrame: false

    function presented() {
        if (!root.awaitingFrame)
            return;
        releaseTimer.stop();
        root.doRelease();
    }

    function doRelease() {
        root.awaitingFrame = false;
        Lock.release();
        outAnim.restart();
    }

    // Clock glides from its overlay slot to the centre while the blurred
    // wallpaper fades / settles in behind it.
    NumberAnimation {
        id: inAnim
        target: root
        property: "t"
        from: 0
        to: 1
        duration: 340
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.latchCurve
        onFinished: {
            root.phase = "held";
            Lock.lock();
        }
    }

    // Lock no matter what; the layer never stays up on its own.
    Timer {
        id: fallback
        interval: 800
        onTriggered: {
            if (!Lock.locked) {
                console.log("lock: morph stalled, locking directly");
                Lock.lock();
            }
            hideTimer.restart();
        }
    }

    Timer {
        id: hideTimer
        interval: 1500
        onTriggered: root.covered()
    }

    Timer {
        id: releaseTimer
        interval: 400
        onTriggered: root.doRelease()
    }

    // Unlock reveal: pin pill out first, then the clock sinks + fades while
    // the lock layer dissolves (and drifts) off the desktop.
    SequentialAnimation {
        id: outAnim
        ParallelAnimation {
            NumberAnimation { target: root; property: "ui"; to: 0; duration: 90; easing.type: Easing.OutCubic }
            NumberAnimation { target: root; property: "out"; to: 1; duration: 300; easing.type: Easing.OutCubic }
        }
        ScriptAction { script: root.phase = "idle" }
    }
}
