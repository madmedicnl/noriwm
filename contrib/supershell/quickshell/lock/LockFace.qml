pragma ComponentBehavior: Bound

import QtQuick
import QtMultimedia
import Quickshell
import "../components"
import "../theme"
import "../services"

// Lockscreen: the (live) wallpaper, untouched, and the overlay's ClockWidget
// (barely bigger) in the centre. Nothing else until you type: then a glass
// pill of 4 PIN dots rises under the clock. Auth lives in Lock.
//
// The same face draws the overlay→lock morph (LockMorph drives `t` on a layer
// window) and the session-lock surface (defaults = the final frame, no
// intro), so the handoff between the two is pixel-identical.
Item {
    id: face

    // False on the morph layer / in previews (no keyboard).
    property bool live: true
    property string wallpaper: Wallpapers.current

    // Morph progress: 0 = start (clock in its overlay slot / layer clear) → 1 = lock.
    property real t: 1
    // Unlock progress: 0 = lock → 1 = gone (clock sinks + fades, layer fades).
    property real out: 0
    // PIN pill / dots opacity (hidden while morphing in, first out on unlock).
    property real ui: 1
    // Morph starts from the overlay's clock slot; else the clock is already
    // centred and just fades / settles in.
    property bool fromSlot: true

    // ─── geometry ────────────────────────────────────────────────────

    readonly property real cx: Math.round(width / 2)
    readonly property real cy: Math.round(height / 2)

    readonly property int lockSize: 224
    // Overlay slot of the ClockWidget (OverlayGrid col 1, row y 60), in
    // screen coordinates after the overlay's 50% top-centre scale.
    readonly property real overlayClockSize: 192 * Theme.overlayScale
    readonly property real slotX: Math.round((width - Theme.overlayWidth * Theme.overlayScale) / 2)
    readonly property real slotY: Theme.overlayTopPx + 60 * Theme.overlayScale

    function lerp(a, b) {
        return a + (b - a) * face.t;
    }

    // ─── state ───────────────────────────────────────────────────────

    readonly property int filled: Lock.state === "waiting" ? Math.min(Lock.buffer.length, Lock.pinLength) : Lock.pinLength
    property bool wrong: false
    property bool wrongOut: false
    property bool pulsing: false

    Component.onCompleted: {
        if (face.live)
            field.forceActiveFocus();
    }

    // A lock surface is recreated when the display turns back on; keep the
    // field focused so keys never go nowhere.
    Timer {
        running: face.live
        interval: 500
        repeat: true
        onTriggered: {
            if (!field.activeFocus) {
                console.log("lock: field lost focus, taking it back");
                field.forceActiveFocus();
            }
        }
    }

    // ─── wallpaper layer ─────────────────────────────────────────────
    // Videos first show their cached thumbnail frame (a Video would start
    // black, and the lock surface's first frame must already be final); on
    // the live lock surface the video then fades in over it once its first
    // frame lands. Shown as-is: no blur, no dimming.

    readonly property string paperSource: {
        const p = face.wallpaper;
        if (p.length === 0)
            return "";
        return Wallpapers.isVideo(p) ? Wallpapers.preview(p) : "file://" + p;
    }

    readonly property real layerP: face.t * (1 - face.out)

    Item {
        id: layerRoot
        anchors.fill: parent
        opacity: face.layerP
        visible: opacity > 0
        // settles in from a touch closer; drifts away on unlock
        scale: 1.05 - 0.05 * face.t + 0.03 * face.out

        Item {
            id: paperBox
            anchors.fill: parent

            Image {
                id: paper
                anchors.fill: parent
                source: face.paperSource
                fillMode: Image.PreserveAspectCrop
                // Full-size decode, no sourceSize: one cache key whatever the
                // surface size at creation. The morph layer decodes in the
                // background; the lock surface then hits the cache synchronously.
                asynchronous: !face.live
                cache: true
            }

            Loader {
                anchors.fill: parent
                active: face.live && Wallpapers.isVideo(face.wallpaper)
                sourceComponent: Item {
                    id: vid
                    property bool shown: false
                    opacity: vid.shown ? 1 : 0
                    Behavior on opacity {
                        NumberAnimation { duration: 450; easing.type: Easing.OutCubic }
                    }

                    MediaPlayer {
                        id: player
                        source: Wallpapers.url(face.wallpaper)
                        loops: MediaPlayer.Infinite
                        videoOutput: out
                        // Paused while the display is off, so nothing decodes in the dark.
                        readonly property bool dark: Lock.displayOff
                        onDarkChanged: dark ? player.pause() : player.play()
                        Component.onCompleted: if (!dark) player.play()
                        onErrorOccurred: (error, msg) => console.log("lock: video failed:", msg)
                    }

                    VideoOutput {
                        id: out
                        anchors.fill: parent
                        fillMode: VideoOutput.PreserveAspectCrop
                    }

                    Connections {
                        target: out.videoSink
                        enabled: !vid.shown
                        function onVideoFrameChanged() {
                            vid.shown = true;
                        }
                    }
                }
            }
        }

    }

    // ─── clock ───────────────────────────────────────────────────────

    readonly property real clockSize: Math.round(face.fromSlot ? face.lerp(face.overlayClockSize, face.lockSize) : face.lockSize)

    ClockWidget {
        id: clockTile
        size: face.clockSize
        x: Math.round(face.fromSlot ? face.lerp(face.slotX, face.cx - face.lockSize / 2) : face.cx - face.lockSize / 2)
        y: Math.round(face.fromSlot ? face.lerp(face.slotY, face.cy - face.lockSize / 2) : face.cy - face.lockSize / 2)
        // from idle: fade + settle in place; unlock: sink + fade
        opacity: (face.fromSlot ? 1 : Math.min(1, face.t * 1.6)) * (1 - face.out)
        scale: (face.fromSlot ? 1 : 0.94 + 0.06 * face.t) * (1 - 0.06 * face.out)
        visible: opacity > 0
    }

    // ─── PIN pill (only while typing) ────────────────────────────────

    readonly property bool typing: face.filled > 0 || face.wrong || Lock.state === "checking"
    property real pinP: typing ? 1 : 0
    Behavior on pinP {
        NumberAnimation {
            duration: face.typing ? 200 : 160
            easing.type: face.typing ? Easing.OutBack : Easing.OutCubic
            easing.overshoot: 1.3
        }
    }

    GlassTile {
        id: pill

        width: 168
        height: 52
        x: face.cx - width / 2
        y: face.cy + face.lockSize / 2 + 28 + 10 * (1 - face.pinP)
        radius: Theme.radiusFull
        small: true
        opacity: Math.min(1, face.pinP) * face.ui
        visible: opacity > 0
        scale: 0.9 + 0.1 * face.pinP
        borderColor: face.wrong ? Theme.withAlpha(Theme.danger, 0.55) : Theme.line
        Behavior on borderColor { ColorAnimation { duration: face.wrong ? 80 : 200; easing.type: Easing.OutCubic } }

        property real shakeP: 0
        transform: Translate {
            x: {
                // 0 → −10 → +10 → −6 → +4 → 0 at even keyframes.
                const k = [0, -10, 10, -6, 4, 0];
                const s = pill.shakeP * 5, i = Math.min(4, Math.floor(s));
                return k[i] + (k[i + 1] - k[i]) * (s - i);
            }
        }

        Row {
            id: dots
            anchors.centerIn: parent
            spacing: 16

            Repeater {
                model: Lock.pinLength

                Rectangle {
                    id: slot
                    required property int index
                    readonly property bool on: slot.index < face.filled

                    width: 10
                    height: 10
                    radius: 5
                    color: face.wrong ? Theme.danger : slot.on ? Theme.activeFill : Qt.rgba(1, 1, 1, 0.18)
                    Behavior on color {
                        ColorAnimation {
                            duration: face.wrong ? 80 : face.wrongOut ? 200 : slot.on ? 160 : 100
                            easing.type: Easing.OutCubic
                        }
                    }

                    onOnChanged: {
                        if (slot.on && Lock.state === "waiting")
                            pop.restart();
                    }

                    NumberAnimation {
                        id: pop
                        target: slot
                        property: "scale"
                        from: 0.6
                        to: 1
                        duration: 160
                        easing.type: Easing.OutBack
                        easing.overshoot: 1.7
                    }
                }
            }
        }
    }

    // Submitting: PAM slower than 300ms → dots pulse.
    Timer {
        running: Lock.state === "checking"
        interval: 300
        onTriggered: face.pulsing = true
    }

    Connections {
        target: Lock
        function onStateChanged() {
            if (Lock.state !== "checking")
                face.pulsing = false;
            if (Lock.state === "failed" && face.visible)
                wrongAnim.restart();
        }
    }

    SequentialAnimation {
        running: face.pulsing
        loops: Animation.Infinite
        NumberAnimation { target: dots; property: "opacity"; to: 0.55; duration: 300; easing.type: Easing.InOutSine }
        NumberAnimation { target: dots; property: "opacity"; to: 1; duration: 300; easing.type: Easing.InOutSine }
        onRunningChanged: {
            if (!running)
                dots.opacity = 1;
        }
    }

    // Wrong: red + shake 320ms, hold 400ms, back to empty slots in 200ms.
    SequentialAnimation {
        id: wrongAnim
        ScriptAction { script: { face.wrongOut = false; face.wrong = true; pill.shakeP = 0; } }
        NumberAnimation {
            target: pill
            property: "shakeP"
            from: 0
            to: 1
            duration: 320
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.36, 0.07, 0.19, 0.97, 1, 1]
        }
        PauseAnimation { duration: 400 }
        ScriptAction { script: face.endWrong() }
    }

    function endWrong() {
        wrongAnim.stop();
        pill.shakeP = 0;
        if (!face.wrong)
            return;
        face.wrongOut = true;
        face.wrong = false;
        field.text = "";
        Lock.recover();
        wrongOutTimer.restart();
    }

    Timer {
        id: wrongOutTimer
        interval: 220
        onTriggered: face.wrongOut = false
    }

    // ─── keyboard ────────────────────────────────────────────────────
    // A real (invisible) text field so layouts/dead keys behave.

    MouseArea {
        anchors.fill: parent
        enabled: face.live
        acceptedButtons: Qt.AllButtons
        hoverEnabled: true
        onPositionChanged: field.forceActiveFocus()
        onPressed: field.forceActiveFocus()
    }

    TextInput {
        id: field

        width: 0
        height: 0
        opacity: 0

        focus: face.live
        echoMode: TextInput.NoEcho
        activeFocusOnPress: false
        selectByMouse: false
        // Open during the wrong hold: typing cancels it.
        readOnly: !face.live || (Lock.state !== "waiting" && Lock.state !== "failed")

        onTextChanged: {
            if (!face.live)
                return;
            if (Lock.state === "failed") {
                if (field.text.length === 0)
                    return;
                const typed = field.text;
                face.endWrong();
                field.text = typed;
            }
            if (Lock.state !== "waiting")
                return;
            Lock.buffer = field.text;
            if (field.text.length >= Lock.pinLength)
                Lock.submit();
        }

        Keys.onPressed: event => {
            switch (event.key) {
            case Qt.Key_Return:
            case Qt.Key_Enter:
                Lock.submit();
                break;
            case Qt.Key_Escape:
                field.text = "";
                break;
            case Qt.Key_U:
                if (!(event.modifiers & Qt.ControlModifier))
                    return;
                field.text = "";
                break;
            default:
                return;
            }
            event.accepted = true;
        }

        // The field is the last thing holding the characters once PAM answers.
        Connections {
            target: Lock
            function onBufferChanged() {
                if (Lock.buffer.length === 0)
                    field.text = "";
            }
        }
    }
}
