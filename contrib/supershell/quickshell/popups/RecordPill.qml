pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import "../components"
import "../theme"
import "../services"

// Screen recording indicator: small glass pill, top centre. A layer surface
// can't be left out of the capture, so it stays off screen while recording:
// start → [● Recording] flash that is gone before capture begins (record.sh
// waits); recording → only while Super is held: [● 0:42 ■], click stops;
// stop → [✓ Saved 0:42] after the file is written (click opens it), fades.
PanelWindow {
    id: root

    property string phase: "idle"   // idle | arm | rec | saved
    property int savedSecs: 0

    readonly property bool hovered: hover.hovered
    readonly property real shown: phase === "arm" || phase === "saved" || (phase === "rec" && OverlayState.shown) ? 1 : 0

    readonly property int pillH: 36
    readonly property int pad: 40   // shadow room

    Connections {
        target: Recorder
        function onArmingChanged() {
            if (Recorder.arming) {
                savedTimer.stop();
                root.phase = "arm";
            } else if (root.phase === "arm") {
                root.phase = Recorder.active ? "rec" : "idle";
            }
        }
        function onActiveChanged() {
            if (Recorder.active && root.phase !== "saved")
                root.phase = "rec";
        }
        function onStopCountChanged() {
            root.savedSecs = Recorder.elapsed;
            root.phase = "saved";
            savedTimer.restart();
        }
    }

    Component.onCompleted: if (Recorder.active) phase = "rec"

    Timer {
        id: savedTimer
        interval: 3000
        onTriggered: if (!root.hovered) root.phase = "idle"; else restart()
    }

    visible: pill.opacity > 0
    color: "transparent"
    anchors { top: true }
    implicitWidth: 240 + pad * 2
    implicitHeight: pillH + 10 + pad
    exclusionMode: ExclusionMode.Ignore
    mask: Region { item: pill }

    WlrLayershell.namespace: "quickshell-record"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    GlassTile {
        id: pill
        small: true
        radius: height / 2
        height: root.pillH
        width: content.implicitWidth + 28
        x: (root.width - width) / 2
        y: 10 + (1 - root.shown) * -14
        opacity: root.shown
        scale: 0.94 + 0.06 * root.shown

        Behavior on width { NumberAnimation { duration: Theme.motionBase; easing.type: Theme.motionMorph } }
        Behavior on y { NumberAnimation { duration: root.shown > 0 ? Theme.motionBase : Theme.motionExit; easing.type: root.shown > 0 ? Theme.motionEnter : Theme.motionLeave } }
        Behavior on opacity { NumberAnimation { duration: root.shown > 0 ? Theme.motionBase : Theme.motionExit; easing.type: root.shown > 0 ? Theme.motionEnter : Theme.motionLeave } }
        Behavior on scale { NumberAnimation { duration: Theme.motionBase; easing.type: Theme.motionEnter } }

        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler {
            onTapped: root.phase === "rec" ? Recorder.stop() : Recorder.openLast()
        }

        Item {
            anchors.fill: parent
            clip: true

            Row {
                id: content
                anchors.verticalCenter: parent.verticalCenter
                x: 14
                spacing: 10

                // ● recording dot (pulses) / ✓ / !
                Item {
                    width: root.phase === "saved" ? 16 : 10
                    height: 16
                    anchors.verticalCenter: parent.verticalCenter

                    Rectangle {
                        id: dot
                        visible: root.phase !== "saved"
                        anchors.centerIn: parent
                        width: 10
                        height: 10
                        radius: 5
                        color: Theme.danger
                        SequentialAnimation on opacity {
                            running: root.phase === "rec" || root.phase === "arm"
                            loops: Animation.Infinite
                            NumberAnimation { to: 0.35; duration: 900; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 1; duration: 900; easing.type: Easing.InOutSine }
                            onRunningChanged: if (!running) dot.opacity = 1
                        }
                    }

                    Icon {
                        visible: root.phase === "saved"
                        anchors.centerIn: parent
                        name: Recorder.lastOk ? "check" : "circle-alert"
                        size: 16
                        color: Recorder.lastOk ? Theme.ink : Theme.danger
                    }
                }

                Text {
                    visible: root.phase === "saved" || root.phase === "arm"
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.phase === "arm" ? "Recording" : Recorder.lastOk ? "Saved" : "Failed"
                    font.family: Theme.sans
                    font.pixelSize: Theme.textSm
                    font.weight: Font.Medium
                    color: Theme.ink
                }

                Text {
                    visible: root.phase !== "arm"
                    anchors.verticalCenter: parent.verticalCenter
                    text: Recorder.fmt(root.phase === "saved" ? root.savedSecs : Recorder.elapsed)
                    font.family: Theme.mono
                    font.pixelSize: Theme.textSm
                    font.features: { "tnum": 1 }
                    color: root.phase === "saved" ? Theme.inkMuted : Theme.ink
                }

                // ■ stop
                Rectangle {
                    visible: root.phase === "rec"
                    anchors.verticalCenter: parent.verticalCenter
                    width: 10
                    height: 10
                    radius: 3
                    color: root.hovered ? Theme.ink : Theme.inkMuted
                    Behavior on color { ColorAnim {} }
                }
            }
        }
    }
}
