pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import "../components"
import "../theme"
import "../services"

// Volume / brightness OSD: the super overlay's own GlassLevel tile (90×192),
// display only, at the right edge, vertically centred. Slides in on change,
// fades out. Never while the overlay is up: it already shows these tiles.
PanelWindow {
    id: root

    readonly property var audio: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.audio : null

    property string kind: "volume"
    property real value: 0      // 0..1+ (volume may exceed 1)
    property bool muted: false
    property bool ready: false  // ignore the initial read
    property real shown: 0      // 0 hidden → 1 shown

    // same icons as the overlay's tiles
    readonly property string icon: kind === "brightness" ? "sun" : muted ? "volume-x" : "volume-2"

    function pop(k, v, m) {
        if (!ready || OverlayState.shown)
            return;
        kind = k;
        value = v;
        muted = m;
        shown = 1;
        hideTimer.restart();
    }

    Connections {
        target: OverlayState
        function onShownChanged() {
            if (OverlayState.shown) {
                hideTimer.stop();
                root.shown = 0;
            }
        }
    }

    readonly property int margin: 24
    readonly property int pad: 64   // room for the tile's shadow

    visible: shown > 0
    color: "transparent"
    anchors { right: true }
    implicitWidth: 90 + margin + pad
    implicitHeight: 192 + pad * 2
    exclusionMode: ExclusionMode.Ignore
    mask: Region {}

    WlrLayershell.namespace: "quickshell-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Behavior on shown {
        NumberAnimation {
            duration: root.shown > 0.5 ? Theme.motionBase : Theme.motionExit
            easing.type: root.shown > 0.5 && hideTimer.running ? Easing.OutCubic : Easing.InCubic
        }
    }

    Timer { interval: 1500; running: true; onTriggered: root.ready = true }
    Timer { id: hideTimer; interval: 1400; onTriggered: root.shown = 0 }

    Connections {
        target: root.audio
        function onVolumeChanged() { root.pop("volume", root.audio.volume, root.audio.muted); }
        function onMutedChanged() { root.pop("volume", root.audio.volume, root.audio.muted); }
    }

    Connections {
        target: Brightness
        function onPercentChanged() { root.pop("brightness", Brightness.percent / 100, false); }
    }

    GlassLevel {
        x: root.pad + (1 - root.shown) * 28
        y: root.pad
        width: 90
        height: 192
        opacity: root.shown
        scale: 0.96 + 0.04 * root.shown
        enabled: false
        level: root.muted ? 0 : Math.min(1, root.value)
        icon: root.icon
    }
}
