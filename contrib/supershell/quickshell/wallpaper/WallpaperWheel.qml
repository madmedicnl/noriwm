pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import "../components"
import "../services"
import "../theme"

// Wallpaper wheel. Super+Y opens a glass carousel strip (own surface; the
// overlay's peek is dismissed when Super is released, leaving the wheel
// focused so the compositor's Super+arrow/HJKL binds do not swallow them).
// Arrows or j/k or scroll turn it (endless); Enter applies, Esc reverts.
// Turning swaps the real desktop wallpaper layer live.
//
// Phases: closed → open → cancel | apply → closed.
Scope {
    id: menu

    property string phase: "closed"
    readonly property bool open: phase === "open"
    property bool rendered: false

    // Turned notches, unbounded (the wheel has no ends); files are taken modulo.
    property int index: 0

    readonly property int count: Wallpapers.files.length

    readonly property int file: count > 0 ? ((index % count) + count) % count : -1
    readonly property string focused: file >= 0 ? Wallpapers.files[file] : ""

    function shortest(delta, whole) {
        return whole > 0 ? delta - whole * Math.round(delta / whole) : 0;
    }

    // ─── geometry ───────────────────────────────────────────────────
    // Strip 600×140 (r40, padding 16) → cards 192×108 r24 (concentric),
    // focus ring 4px outside r28. One card step = 204px.

    readonly property int stripW: Theme.overlayWidth
    readonly property int stripH: OverlayState.wheelH
    readonly property int cardWidth: 192
    readonly property int cardHeight: 108
    readonly property int cardRadius: 24
    readonly property int pitch: 204
    readonly property int reach: 3   // cards kept either side (7 delegates)

    // Every card's place derives from this one animated value.
    property real pos: index
    Behavior on pos {
        enabled: menu.open
        NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
    }

    // Open / close progress of the strip.
    property real appear: open ? 1 : 0
    Behavior on appear {
        NumberAnimation {
            duration: menu.open ? 220 : 130
            easing.type: menu.open ? Easing.OutCubic : Easing.InCubic
        }
    }

    // ─── open / close ────────────────────────────────────────────────

    function goTo(fileIndex) {
        if (count === 0 || fileIndex < 0)
            return;
        index += shortest(fileIndex - file, count);
    }

    function syncToLive() {
        const live = Wallpapers.files.indexOf(Wallpapers.current);
        goTo(live >= 0 ? live : 0);
    }

    function show() {
        if (open)
            return;

        finish.stop();
        Wallpapers.refresh();
        syncToLive();
        original = Wallpapers.current;

        rendered = true;
        phase = "open";
    }

    // Esc / click outside: cards swing out, desktop goes back to what it was.
    function hide() {
        if (!open)
            return;
        previewDelay.stop();
        Wallpapers.cancel();
        phase = "cancel";
        finish.restart();
    }

    // What was on the desktop when the wheel opened; Esc goes back to it.
    property string original: ""

    // Super up (shell.qml): the desktop already shows it, so persist it and
    // let the strip fade out.
    function applyFocused() {
        if (!open)
            return;

        previewDelay.stop();
        const chosen = focused;
        if (chosen.length > 0 && !Wallpapers.applying && !Wallpapers.isCurrent(chosen))
            Wallpapers.apply(chosen);
        else
            Wallpapers.cancel();

        phase = "apply";
        finish.restart();
    }

    // Super up while the wheel stays open: just keep focus on the strip.
    function releaseSuper() {
        Qt.callLater(function() {
            if (menu.open)
                strip.forceActiveFocus();
        });
    }

    function unrender() {
        phase = "closed";
        rendered = false;
        OverlayState.wheel = false;
    }

    // After the fade-out.
    Timer {
        id: finish
        interval: 150
        onTriggered: menu.unrender()
    }

    Connections {
        target: Wallpapers

        function onFilesChanged() {
            if (menu.open)
                menu.syncToLive();
        }
    }

    function turn(delta) {
        if (count > 0)
            index += delta;
    }

    // ─── live preview (the real desktop) ─────────────────────────────

    onOpenChanged: if (open) Qt.callLater(function() {
        if (window.visible)
            strip.forceActiveFocus();
    })

    Connections {
        target: OverlayState

        function onModeChanged() {
            if (menu.open)
                Qt.callLater(function() {
                    if (menu.open)
                        strip.forceActiveFocus();
                });
        }
    }

    onFocusedChanged: if (open) previewDelay.restart()

    Timer {
        id: previewDelay
        interval: 90
        onTriggered: Wallpapers.show(menu.focused)
    }

    // ─── the surface ─────────────────────────────────────────────────

    PanelWindow {
        id: window

        // Same monitor as the overlay it sits in.
        screen: {
            const name = OverlayState.screenName;
            const list = Quickshell.screens;
            for (let i = 0; i < list.length; i++)
                if (list[i].name === name)
                    return list[i];
            return list.length > 0 ? list[0] : null;
        }

        visible: menu.rendered
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore

        WlrLayershell.namespace: "quickshell-wallpaper"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: menu.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        anchors {
            top: true
            left: true
            right: true
            bottom: true
        }

        // Only the strip takes the pointer; the overlay around it stays live.
        mask: Region {
            item: strip
        }

        onVisibleChanged: if (visible && menu.open) Qt.callLater(function() {
            if (menu.open)
                strip.forceActiveFocus();
        })


        GlassTile {
            id: strip

            width: menu.stripW
            height: menu.stripH
            x: Math.round((window.width - width) / 2)
            y: OverlayState.wheelY(window.height) + 8 * (1 - menu.appear)
            radius: Theme.radiusWidget
            clipContent: true
            opacity: menu.appear
            scale: 0.97 + 0.03 * menu.appear
            focus: true

            Keys.onPressed: event => {
                if (!menu.open)
                    return;
                switch (event.key) {
                case Qt.Key_Escape:
                    menu.hide();
                    break;
                // j/k + up/down: j = previous (left), k = next (right)
                case Qt.Key_J:
                case Qt.Key_Down:
                case Qt.Key_Left:
                    menu.turn(-1);
                    break;
                case Qt.Key_K:
                case Qt.Key_Up:
                case Qt.Key_Right:
                    menu.turn(1);
                    break;
                case Qt.Key_Home:
                    menu.goTo(0);
                    break;
                case Qt.Key_End:
                    menu.goTo(menu.count - 1);
                    break;
                case Qt.Key_Return:
                case Qt.Key_Enter:
                    menu.applyFocused();
                    break;
                default:
                    return;
                }
                event.accepted = true;
            }

            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad

                property real accumulated: 0

                onWheel: event => {
                    if (!menu.open)
                        return;
                    accumulated += event.angleDelta.y + event.angleDelta.x;
                    while (accumulated >= 120) {
                        accumulated -= 120;
                        menu.turn(-1);
                    }
                    while (accumulated <= -120) {
                        accumulated += 120;
                        menu.turn(1);
                    }
                }
            }

            Item {
                anchors.fill: parent
                enabled: menu.open && !Wallpapers.applying

                Repeater {
                    model: menu.count > 0 ? menu.reach * 2 + 1 : 0

                    delegate: Card {
                        required property int index
                        lane: index
                    }
                }
            }

            // Focus ring, fixed in the middle; cards glide through it.
            Rectangle {
                width: menu.cardWidth + 8
                height: menu.cardHeight + 8
                anchors.centerIn: parent
                radius: menu.cardRadius + 4
                color: "transparent"
                border.width: 2
                border.color: Theme.activeFill
                antialiasing: true
                z: 50
                opacity: Math.max(0, menu.appear * 1.4 - 0.4)
            }
        }
    }

    // ─── one wallpaper in the strip ──────────────────────────────────
    // Delegate `lane` (0..6) shows the slot n ≡ lane (mod 7) nearest `pos`,
    // so a card only changes picture while it's out of sight at the edge.

    component Card: Item {
        id: card

        property int lane: 0
        readonly property int lanes: menu.reach * 2 + 1
        readonly property int n: card.lane + card.lanes * Math.round((menu.pos - card.lane) / card.lanes)
        readonly property real d: card.n - menu.pos
        readonly property real ad: Math.abs(card.d)
        readonly property int fileIndex: menu.count > 0 ? ((card.n % menu.count) + menu.count) % menu.count : -1
        readonly property string path: card.fileIndex >= 0 ? Wallpapers.files[card.fileIndex] : ""

        width: menu.cardWidth
        height: menu.cardHeight
        // opens from a little further out, closer cards first
        x: (menu.stripW - width) / 2 + card.d * menu.pitch + Math.sign(card.d) * (1 - menu.appear) * 24
        y: (menu.stripH - height) / 2
        scale: 1 - 0.14 * Math.min(1, card.ad)
        opacity: card.ad <= 1 ? 1 - 0.4 * card.ad : Math.max(0, 0.6 * (2.1 - card.ad) / 1.1)
        visible: opacity > 0.01
        z: 10 - card.ad

        ClippingRectangle {
            anchors.fill: parent
            radius: menu.cardRadius
            antialiasing: true
            color: Theme.glassRaised

            Image {
                anchors.fill: parent
                source: card.path ? Wallpapers.preview(card.path) : ""
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: 400
                asynchronous: true
                cache: true
                smooth: true
                mipmap: true

                opacity: status === Image.Ready ? 1 : 0
                Behavior on opacity { FadeAnim {} }
            }
        }

        // Hairline.
        Rectangle {
            anchors.fill: parent
            radius: menu.cardRadius
            color: "transparent"
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.12)
            antialiasing: true
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor

            onClicked: {
                if (card.ad < 0.5)
                    menu.applyFocused();
                else
                    menu.index += Math.round(card.d);
            }
        }
    }
}
