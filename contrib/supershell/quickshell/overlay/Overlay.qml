pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import "../theme"
import "../services"
import "net"

// The super overlay window (docs/super-overlay.md, docs/super-overlay-design.md).
// One layer surface on the focused monitor. Peek = no keyboard; latch =
// Exclusive keyboard. The tile grid lives in OverlayGrid.qml, the wifi / bt
// card in net/NetCard.qml.
PanelWindow {
    id: win

    // Fade state: content opacity animates; the window stays mapped until the
    // fade-out finishes so tiles can play their exit morph.
    property real reveal: OverlayState.shown ? 1 : 0

    // The app launcher (and clipboard, which shares the search surface) is
    // its own thing: full size (100%) and centred on screen instead of the
    // 50% top-centred dashboard. Keep the full-size mode through the close
    // fade so the bar collapses in place.
    readonly property bool launcherMode: (OverlayState.latched && (OverlayState.tile === "launcher" || OverlayState.tile === "clipboard"))
        || (OverlayState.leaving && OverlayState.mode === "hidden" && (OverlayState.lastTile === "launcher" || OverlayState.lastTile === "clipboard"))
    // Wifi / bt card open: the rest of the overlay steps back and fades out
    // completely; the card takes over, like the launcher (0..1).
    property real recede: OverlayState.netHeld ? 1 : 0
    Behavior on recede {
        // Snaps while the overlay is (re)appearing: opening straight into
        // the card never flashes the grid, a later open never starts
        // receded. Animates only while the overlay is fully up.
        enabled: win.reveal > 0.99
        NumberAnimation {
            duration: OverlayState.leaving || win.recede > 0.5 ? Theme.latchOut : 320
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.latchCurve
        }
    }
    readonly property real recedeScale: 1 - 0.08 * recede
    // Open: rises from 8px below. Close: sinks 6px. One block, no stagger.
    readonly property real travel: (1 - reveal) * (OverlayState.shown ? 8 : 6)
    readonly property bool mapped: OverlayState.shown || fadeOut.running || reveal > 0.001
    // Fully faded out: the close is over. Clearing `leaving` releases
    // OverlayState.netHeld, so the next open grows the wifi / bt card again.
    onMappedChanged: if (!mapped && !OverlayState.shown) OverlayState.leaving = false

    screen: {
        const name = OverlayState.screenName;
        const list = Quickshell.screens;
        for (let i = 0; i < list.length; i++)
            if (list[i].name === name)
                return list[i];
        return list.length > 0 ? list[0] : null;
    }

    visible: mapped
    color: "transparent"
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-overlay"
    WlrLayershell.keyboardFocus: OverlayState.latched ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    // The whole screen takes the pointer in every mode: nothing (clicks,
    // hover, scroll) leaks to the windows behind. Latch: a click outside closes.
    mask: Region {
        item: fullArea
    }

    Behavior on reveal {
        // Fast so Super-holds while switching workspaces never feel like a
        // flash. In: the column rises 8px into place (120ms). Out: sinks
        // 6px and fades (90ms).
        NumberAnimation {
            id: fadeOut
            duration: OverlayState.shown ? 120 : OverlayState.latched || OverlayState.leaving ? 120 : 90
            easing.type: OverlayState.shown ? Easing.OutCubic : Easing.InQuad
        }
    }

    // ─── focus backdrop ──────────────────────────────────────────────
    // Dim + vignette only, no compositor blur: a full-screen Hyprland blur
    // re-renders every frame of the fade and stutters on quick closes. Kept
    // under the layer rule's ignore_alpha (.6) even with tile shadows on
    // top, so only the tiles get blurred.
    Item {
        id: backdrop
        anchors.fill: parent
        // lighter while the wheel previews wallpapers on the desktop
        property real k: OverlayState.wheel ? 0.35 : 1
        Behavior on k { NumberAnimation { duration: Theme.motionBase; easing.type: Easing.OutCubic } }
        opacity: win.reveal * k

        Rectangle {
            anchors.fill: parent
            color: Theme.withAlpha(Theme.ground, 0.26)
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.GeometryRenderer
            ShapePath {
                strokeWidth: -1
                fillGradient: RadialGradient {
                    centerX: win.width / 2
                    centerY: win.launcherMode ? win.height / 2 : Theme.overlayTopPx + 160 * Theme.overlayScale
                    centerRadius: Math.max(win.width, win.height) * 0.75
                    focalX: centerX
                    focalY: centerY
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 0.3; color: "transparent" }
                    GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.24) }
                }
                PathRectangle {
                    width: win.width
                    height: win.height
                }
            }
        }
    }

    Item {
        id: fullArea
        anchors.fill: parent

        MouseArea {
            anchors.fill: parent
            enabled: OverlayState.latched
            onClicked: OverlayState.close()
        }
    }

    FocusScope {
        id: keys
        anchors.fill: parent
        focus: true

        Keys.onPressed: event => {
            if (!OverlayState.latched)
                return;
            if (netCard.handleKey(event) || grid.handleKey(event)) {
                event.accepted = true;
                return;
            }
            if (event.key === Qt.Key_Escape) {
                OverlayState.close();
                event.accepted = true;
            }
        }

        // The whole dashboard is laid out in 1920×1080 design coordinates
        // and scaled 50% around the top-centre so the column sits top-centred.
        // The launcher/clipboard instead animates to 100% and centres on screen.
        Item {
            id: stage
            anchors.fill: parent
            transform: Scale {
                origin.x: stage.width / 2
                origin.y: 0
                xScale: win.launcherMode ? 1 : Theme.overlayScale
                yScale: xScale
                // Only animate the 50% → 100% morph when coming from a visible
                // peek; opening the launcher directly starts already at 100%.
                Behavior on xScale {
                    enabled: win.reveal > 0.99
                    NumberAnimation { duration: Theme.latchIn; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.latchCurve }
                }
                Behavior on yScale {
                    enabled: win.reveal > 0.99
                    NumberAnimation { duration: Theme.latchIn; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.latchCurve }
                }
            }

            OverlayGrid {
                id: grid
                x: Math.round((win.width - Theme.overlayWidth) / 2)
                y: win.launcherMode
                    ? Math.round((win.height - grid.launcherHeight) / 2)
                    : OverlayState.columnY(win.height)
                // Only glides when notifications come / go while fully open. Not
                // during the open: the fresh window starts at height 0, and this
                // used to slide the column down from the top of the screen.
                Behavior on y {
                    enabled: win.reveal > 0.99 && win.height > 0
                    NumberAnimation { duration: Theme.motionBase; easing.type: Easing.OutCubic }
                }
                width: Theme.overlayWidth
                opacity: win.reveal * (1 - win.recede)
                // bottom-up on open, sinks on close: short travel + a hair of scale
                scale: 0.985 + 0.015 * win.reveal
                transform: [
                    // wifi / bt card: the grid steps back and goes
                    Scale {
                        origin.x: grid.width / 2
                        origin.y: grid.height / 2
                        xScale: win.recedeScale
                        yScale: win.recedeScale
                    },
                    Translate { y: win.travel }
                ]
                focus: true
            }

            // Wifi / bluetooth card: takes the overlay over (top of the column,
            // like the launcher). Grows out of its toggle circle (positions
            // follow the grid's recede scale).
            NetCard {
                id: netCard
                anchors.fill: parent
                finalX: Math.round((win.width - cardW) / 2)
                finalY: grid.y
                function at(pt) {
                    const s = win.recedeScale;
                    return Qt.point(grid.x + grid.width / 2 + (pt.x - grid.width / 2) * s, grid.y + grid.height / 2 + (pt.y - grid.height / 2) * s);
                }
                animate: win.reveal > 0.99 || OverlayState.netHeld
                wifiOrigin: at(grid.wifiCentre)
                btOrigin: at(grid.btCentre)
                opacity: win.reveal
                transform: Translate { y: win.travel }
            }
        }
    }

    Binding {
        target: OverlayState
        property: "gridHeight"
        value: grid.height
    }

    // Date below the dashboard, outside the 50% stage so it stays readable;
    // hidden for the full-size launcher and the wallpaper wheel.
    SystemClock {
        id: overlayDateClock
        precision: SystemClock.Minutes
    }

    Text {
        id: overlayDate
        readonly property string formatted: {
            const d = overlayDateClock.date;
            const days = ["zondag", "maandag", "dinsdag", "woensdag", "donderdag", "vrijdag", "zaterdag"];
            const months = ["januari", "februari", "maart", "april", "mei", "juni", "juli", "augustus", "september", "oktober", "november", "december"];
            const s = days[d.getDay()] + " " + d.getDate() + " " + months[d.getMonth()];
            return s.charAt(0).toUpperCase() + s.slice(1);
        }
        anchors.horizontalCenter: parent.horizontalCenter
        y: Theme.overlayTopPx + OverlayState.gridHeight * Theme.overlayScale + 14
        text: overlayDate.formatted
        visible: opacity > 0.01
        opacity: win.reveal * (!win.launcherMode && !OverlayState.netHeld && !OverlayState.wheel ? 1 : 0)
        font.family: Theme.sans
        font.pixelSize: 16
        font.weight: Font.DemiBold
        font.letterSpacing: 0.5
        color: Theme.withAlpha(Theme.ink, 0.82)
        transform: Translate { y: win.travel }
    }

    // Keyboard focus follows the latch so tiles get keys right away.
    Connections {
        target: OverlayState
        function onModeChanged() {
            if (OverlayState.latched)
                keys.forceActiveFocus();
        }
    }
}
