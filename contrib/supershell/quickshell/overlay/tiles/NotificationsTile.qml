pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "../../theme"
import "../../services"
import "../../components"

// One notifications panel. Peek: header + the newest 3 rows. Latched
// (super+N): the panel slides up to the top of the overlay and grows to list
// everything (docs/super-overlay-design.md → Latched states → Notifications).
// The root keeps its peek rect; the panel draws above it while latched.
Item {
    id: tile

    property bool latched: false
    readonly property int peekRows: 3

    // Morph progress 0 (peek) → 1 (latched); y + height share it.
    property real p: latched ? 1 : 0
    Behavior on p {
        NumberAnimation {
            // Curve from OverlayState.leaving: `latched` is stale when this starts.
            duration: OverlayState.leaving ? Theme.latchOut : Theme.latchIn
            easing.type: OverlayState.leaving ? Easing.InCubic : Easing.BezierSpline
            easing.bezierCurve: Theme.latchCurve
        }
    }

    function lerp(a, b) {
        return a + (b - a) * tile.p;
    }

    // Rows 4+ only show latched: fade in 180–300ms, out quickly on exit.
    property real older: 0
    SequentialAnimation {
        id: olderIn
        PauseAnimation { duration: 180 }
        NumberAnimation { target: tile; property: "older"; to: 1; duration: 120; easing.type: Easing.OutCubic }
    }
    NumberAnimation {
        id: olderOut
        target: tile
        property: "older"
        to: 0
        duration: 120
        easing.type: Easing.InCubic
    }

    onLatchedChanged: {
        lastD = 0;
        if (latched) {
            olderOut.stop();
            olderIn.restart();
            list.currentIndex = 0;
        } else {
            olderIn.stop();
            olderOut.restart();
            scroll.to = list.originY;
            scroll.restart();
        }
    }

    // ─── keys ────────────────────────────────────────────────────────

    property real lastD: 0

    function current() {
        const i = list.currentIndex;
        return i >= 0 && i < Notifications.log.length ? Notifications.log[i] : null;
    }

    function move(d) {
        if (list.count === 0)
            return;
        list.currentIndex = Math.max(0, Math.min(list.count - 1, list.currentIndex + d));
        ensureVisible();
    }

    function ensureVisible() {
        const it = list.itemAtIndex(list.currentIndex);
        if (!it) {
            list.positionViewAtIndex(list.currentIndex, ListView.Contain);
            return;
        }
        let target = list.contentY;
        if (it.y < target)
            target = it.y;
        else if (it.y + it.height > target + list.height)
            target = it.y + it.height - list.height;
        if (target === list.contentY)
            return;
        scroll.to = target;
        scroll.restart();
    }

    function activate(n) {
        const action = Notifications.defaultAction(n);
        if (!action)
            return;
        Notifications.invoke(n, action);
        OverlayState.close();
    }

    function handleKey(event) {
        const k = event.key;
        const shift = event.modifiers & Qt.ShiftModifier;

        if (k === Qt.Key_D && shift) {
            lastD = 0;
            Notifications.clear();
            return true;
        }
        if (k === Qt.Key_D) {
            const t = Date.now();
            if (t - lastD < 500) {
                lastD = 0;
                const n = current();
                if (n)
                    Notifications.dismiss(n);
            } else {
                lastD = t;
            }
            return true;
        }
        lastD = 0;

        if (k === Qt.Key_J || k === Qt.Key_Down) {
            move(1);
            return true;
        }
        if (k === Qt.Key_K || k === Qt.Key_Up) {
            move(-1);
            return true;
        }
        if (k === Qt.Key_Return || k === Qt.Key_Enter) {
            activate(current());
            return true;
        }
        return false;
    }

    // ─── ages ────────────────────────────────────────────────────────

    // Ticks the "2m" ages while the overlay is up.
    property real now: Date.now()
    Timer {
        interval: 30000
        running: OverlayState.shown
        repeat: true
        triggeredOnStart: true
        onTriggered: tile.now = Date.now()
    }

    // ─── geometry ────────────────────────────────────────────────────

    readonly property bool any: list.count > 0
    // Peek: padding 18 24 6, header 16 + 10. Latched: padding 18 24 8,
    // header padding 4 0 12 around an 18px title.
    readonly property real peekTop: 18 + (any ? 26 : 16)
    readonly property real latchTop: 18 + 4 + latchTitle.implicitHeight + (any ? 12 : 0)
    readonly property real winH: Window.window ? Window.window.height : 1080
    readonly property real available: winH - OverlayState.columnY(winH) - 40

    // Height of the newest 3 rows (peek), measured from the delegates.
    property real peekListH: 0
    function measurePeek() {
        const n = Math.min(tile.peekRows, list.count);
        let h = 0;
        for (let i = 0; i < n; i++) {
            const it = list.itemAtIndex(i);
            if (it)
                h += it.height;
        }
        peekListH = h;
    }

    readonly property real latchListH: Math.max(0, Math.min(list.contentHeight, available - latchTop - 8))
    readonly property real peekH: peekTop + peekListH + 6

    // Latched list height, gliding when rows arrive / go while latched.
    property real latchListA: latchListH
    Behavior on latchListA {
        enabled: tile.latched && tile.p === 1
        NumberAnimation { duration: 240; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.latchCurve }
    }

    // No notifications → no panel in peek (latched still shows the header).
    readonly property bool present: any || latched || p > 0
    height: present ? peekH : 0

    GlassTile {
        id: body
        width: parent.width
        opacity: tile.present ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Theme.motionFast; easing.type: Easing.OutCubic } }
        y: -264 * tile.p
        height: tile.lerp(tile.peekTop, tile.latchTop) + tile.lerp(tile.peekListH, tile.latchListA) + tile.lerp(6, 8)

        // Clicks on the panel's own background must not close the overlay.
        MouseArea {
            anchors.fill: parent
            enabled: tile.latched
        }

        Item {
            id: header
            x: 24
            y: tile.lerp(18, 22)
            width: parent.width - 48
            height: title.implicitHeight

            Text {
                id: title
                text: "Notifications"
                color: Theme.ink
                font.family: Theme.sans
                font.pixelSize: Math.round(tile.lerp(Theme.textSm, Theme.textLg))
                font.weight: Font.DemiBold
                font.letterSpacing: tile.lerp(0, -0.01 * Theme.textLg)
            }
            Text {
                anchors.right: parent.right
                anchors.baseline: title.baseline
                text: Notifications.count
                color: Theme.inkFaint
                font.family: Theme.sans
                font.pixelSize: Math.round(tile.lerp(Theme.textXs, Theme.textSm))
                font.features: { "tnum": 1 }
                visible: Notifications.count > 0
            }
        }

        // Metrics of the latched title, for the latched layout.
        Text {
            id: latchTitle
            visible: false
            text: "Notifications"
            font.family: Theme.sans
            font.pixelSize: Theme.textLg
            font.weight: Font.DemiBold
        }

        // 12px wider than the column on each side so the selected row's pill
        // can bleed out without being clipped.
        ListView {
            id: list
            x: 12
            y: tile.lerp(tile.peekTop, tile.latchTop)
            width: parent.width - 24
            height: tile.lerp(tile.peekListH, tile.latchListA)
            clip: true
            interactive: tile.latched
            boundsBehavior: Flickable.StopAtBounds
            cacheBuffer: 2000
            currentIndex: 0
            highlightFollowsCurrentItem: false

            model: ScriptModel {
                values: Notifications.log
            }

            onCountChanged: {
                Qt.callLater(tile.measurePeek);
                if (currentIndex >= count)
                    currentIndex = count - 1;
                else if (currentIndex < 0 && count > 0)
                    currentIndex = 0;
            }

            NumberAnimation {
                id: scroll
                target: list
                property: "contentY"
                duration: OverlayState.leaving ? Theme.latchOut : 200
                easing.type: OverlayState.leaving ? Easing.InCubic : Easing.OutCubic
            }

            add: Transition {
                enabled: tile.latched
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 240; easing.type: Easing.OutCubic }
                NumberAnimation { property: "x"; from: -16; to: 0; duration: 240; easing.type: Easing.OutCubic }
            }
            remove: Transition {
                enabled: tile.latched
                NumberAnimation { property: "opacity"; to: 0; duration: 180; easing.type: Easing.InCubic }
                NumberAnimation { property: "x"; to: 24; duration: 180; easing.type: Easing.InCubic }
            }
            displaced: Transition {
                enabled: tile.latched
                NumberAnimation { properties: "x,y"; duration: 240; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.latchCurve }
                NumberAnimation { property: "opacity"; to: 1; duration: 120 }
            }

            delegate: Item {
                id: slot

                required property var modelData
                required property int index

                width: list.width
                height: row.height

                onHeightChanged: Qt.callLater(tile.measurePeek)
                Component.onCompleted: Qt.callLater(tile.measurePeek)

                NotificationRow {
                    id: row
                    x: 12
                    width: slot.width - 24
                    height: implicitHeight
                    opacity: slot.index < tile.peekRows ? 1 : tile.older
                    selected: tile.latched && slot.index === list.currentIndex
                    icon: Notifications.iconFor(slot.modelData)
                    title: Notifications.summaryOf(slot.modelData)
                    body: Notifications.bodyOf(slot.modelData)
                    time: Notifications.ageOf(slot.modelData, tile.now)
                    onClicked: {
                        if (tile.latched)
                            tile.activate(slot.modelData);
                        else
                            Notifications.invoke(slot.modelData, Notifications.defaultAction(slot.modelData));
                    }
                    onDismissRequested: Notifications.dismiss(slot.modelData)
                }
            }
        }
    }
}
