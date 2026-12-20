pragma ComponentBehavior: Bound

import QtQuick
import "../../theme"
import "../../services"
import "../../components"
import "../launcher"

// Search circle (peek). Latched (launcher / clipboard) it stretches right into
// the 600×48 bar with the results panel below (docs/super-overlay-design.md →
// Launcher / clipboard). Keys are vim-style: launcher opens in search, the
// clipboard in results; Esc steps search → results → close.
Item {
    id: tile

    property bool latched: false
    // Full-size launcher/clipboard is centred: the search circle opens from
    // the centre and grows symmetrically instead of growing from the left.
    readonly property bool centered: latched
        || (OverlayState.leaving && (OverlayState.lastTile === "launcher" || OverlayState.lastTile === "clipboard"))

    // Full launcher block height: bar (48) + gap (12) + results panel target
    // height (contentH, not the animated height) so centring does not drift
    // upward while the panel opens.
    readonly property real fullHeight: results.contentH > 0 ? 60 + results.contentH : 48

    // Which source the bar shows. Kept through the exit morph (tile → "").
    readonly property string kind: {
        const t = OverlayState.latched ? OverlayState.tile : OverlayState.lastTile;
        return t === "clipboard" ? "clipboard" : "launcher";
    }
    // Displayed kind; swaps mid cross-fade when switching while latched.
    property string shown: kind
    property bool searching: true
    property string query: ""
    property int current: 0
    property bool pendingD: false

    readonly property var source: shown === "clipboard" ? clips : apps
    readonly property var rows: source.rows

    AppSource {
        id: apps
        query: tile.shown === "launcher" ? tile.query : ""
    }
    ClipSource {
        id: clips
        query: tile.shown === "clipboard" ? tile.query : ""
    }

    function reset(k) {
        shown = k;
        query = "";
        current = 0;
        pendingD = false;
        searching = k === "launcher";
        if (k === "clipboard")
            clips.refresh();
    }

    function move(d) {
        if (rows.length === 0)
            return;
        current = Math.max(0, Math.min(rows.length - 1, current + d));
    }

    function activate(i) {
        if (i < 0 || i >= rows.length)
            return;
        if (source.activate(rows[i]))
            OverlayState.close();
    }

    function setQuery(q) {
        query = q;
        current = 0;
    }

    function handleKey(event) {
        const k = event.key;
        const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
        const alt = (event.modifiers & (Qt.AltModifier | Qt.MetaModifier)) !== 0;
        const enter = k === Qt.Key_Return || k === Qt.Key_Enter;

        if (k !== Qt.Key_D)
            pendingD = false;

        if (searching) {
            if (k === Qt.Key_Escape) {
                searching = false;
                return true;
            }
            if (enter) {
                activate(current);
                return true;
            }
            if (k === Qt.Key_Down || (ctrl && (k === Qt.Key_J || k === Qt.Key_N))) {
                move(1);
                return true;
            }
            if (k === Qt.Key_Up || (ctrl && (k === Qt.Key_K || k === Qt.Key_P))) {
                move(-1);
                return true;
            }
            if (ctrl && k === Qt.Key_U) {
                setQuery("");
                return true;
            }
            if (k === Qt.Key_Backspace) {
                if (ctrl)
                    setQuery(query.replace(/\S*\s*$/, ""));
                else if (query.length > 0)
                    setQuery(query.slice(0, -1));
                return true;
            }
            if (ctrl && k === Qt.Key_W) {
                setQuery(query.replace(/\S*\s*$/, ""));
                return true;
            }
            const t = event.text;
            if (!ctrl && !alt && t.length > 0 && t.charCodeAt(0) >= 32 && t.charCodeAt(0) !== 127) {
                setQuery(query + t);
                return true;
            }
            return true;
        }

        // results (browse) mode
        if (k === Qt.Key_Escape)
            return false;   // → overlay closes
        if (enter) {
            activate(current);
            return true;
        }
        if (k === Qt.Key_J || k === Qt.Key_Down) {
            move(1);
            return true;
        }
        if (k === Qt.Key_K || k === Qt.Key_Up) {
            move(-1);
            return true;
        }
        if (k === Qt.Key_G) {
            move((event.modifiers & Qt.ShiftModifier) ? rows.length : -rows.length);
            return true;
        }
        if (k === Qt.Key_I || k === Qt.Key_Slash) {
            searching = true;
            return true;
        }
        if (k === Qt.Key_D && shown === "clipboard" && !ctrl) {
            if (pendingD) {
                pendingD = false;
                const row = rows[current];
                if (row) {
                    clips.remove(row);
                    current = Math.min(current, Math.max(0, rows.length - 1));
                }
            } else {
                pendingD = true;
                ddTimer.restart();
            }
            return true;
        }
        return true;
    }

    Timer {
        id: ddTimer
        interval: 600
        onTriggered: tile.pendingD = false
    }

    // ─── morph ───────────────────────────────────────────────────────
    // bar width 48 → 320 @90 → 600 @180 (spring) · panel 0 → full 90..300

    property real barW: 48
    property real listOpen: 0
    property real swap: 1   // content cross-fade (launcher ⇄ clipboard)

    // 0 (circle) … 1 (bar)
    readonly property real p: Math.max(0, Math.min(1, (barW - 48) / 552))

    onLatchedChanged: {
        if (latched) {
            reset(kind);
            exitAnim.stop();
            enterAnim.restart();
            results.replay();
        } else {
            enterAnim.stop();
            swapAnim.stop();
            swap = 1;
            exitAnim.restart();
            pendingD = false;
        }
    }

    onKindChanged: {
        if (latched && kind !== shown) {
            swapAnim.restart();
        }
    }

    ParallelAnimation {
        id: enterAnim
        SequentialAnimation {
            NumberAnimation { target: tile; property: "barW"; to: 320; duration: 90; easing.type: Easing.InQuad }
            NumberAnimation { target: tile; property: "barW"; to: 600; duration: 230; easing.type: Easing.OutBack; easing.overshoot: 1.05 }
        }
        SequentialAnimation {
            PropertyAction { target: tile; property: "listOpen"; value: 0 }
            PauseAnimation { duration: 90 }
            NumberAnimation { target: tile; property: "listOpen"; to: 1; duration: 210; easing.type: Easing.InOutQuad }
        }
    }

    ParallelAnimation {
        id: exitAnim
        NumberAnimation { target: tile; property: "barW"; to: 48; duration: Theme.latchOut; easing.type: Easing.InCubic }
        NumberAnimation { target: tile; property: "listOpen"; to: 0; duration: Theme.latchOut; easing.type: Easing.InCubic }
    }

    SequentialAnimation {
        id: swapAnim
        NumberAnimation { target: tile; property: "swap"; to: 0; duration: 80; easing.type: Easing.InCubic }
        ScriptAction { script: { tile.reset(tile.kind); results.replay(); } }
        NumberAnimation { target: tile; property: "swap"; to: 1; duration: 140; easing.type: Easing.OutCubic }
    }

    // ─── bar ─────────────────────────────────────────────────────────

    GlassTile {
        id: bar
        x: tile.centered ? Math.round((600 - tile.barW) / 2) : 0
        width: tile.barW
        height: 48
        radius: height / 2
        small: true
        fill: !tile.latched && hover.containsMouse ? Theme.mix(Theme.tile, Qt.rgba(1, 1, 1, Theme.tile.a), Theme.glassRaised.a) : Theme.tile
        Behavior on fill { ColorAnimation { duration: Theme.motionFast; easing.type: Easing.OutCubic } }

        // circle: 22 @.90 centred · bar: 20 @.70 at x 16
        Icon {
            readonly property real s: 22 - 2 * tile.p
            x: 13 + 3 * tile.p
            y: (48 - s) / 2
            size: Math.round(s)
            width: s
            height: s
            name: tile.p > 0 && tile.shown === "clipboard" ? "clipboard" : "search"
            color: Theme.withAlpha(Theme.ink, 0.9 - 0.2 * tile.p)
            opacity: tile.p > 0 ? tile.swap : 1
        }

        Item {
            id: field
            x: 56
            width: Math.max(0, bar.width - 56 - 20)
            height: 48
            clip: true
            opacity: Math.max(0, (tile.p - 0.5) * 2) * tile.swap
            visible: opacity > 0

            Text {
                id: queryText
                x: Math.min(0, field.width - implicitWidth - 6)
                anchors.verticalCenter: parent.verticalCenter
                text: tile.query
                font.family: Theme.sans
                font.pixelSize: Theme.textLg
                color: Theme.ink
            }

            Rectangle {
                id: caret
                x: queryText.x + queryText.implicitWidth + (tile.query.length > 0 ? 2 : 0)
                anchors.verticalCenter: parent.verticalCenter
                width: 2
                height: 22
                radius: 1
                color: Theme.ink
                visible: tile.searching && tile.latched
                onVisibleChanged: if (visible) { opacity = 1; blink.restart(); }

                SequentialAnimation on opacity {
                    id: blink
                    running: caret.visible
                    loops: Animation.Infinite
                    PauseAnimation { duration: 500 }
                    NumberAnimation { to: 0; duration: 120 }
                    PauseAnimation { duration: 380 }
                    NumberAnimation { to: 1; duration: 120 }
                }
            }
        }

        MouseArea {
            id: hover
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: tile.latched ? Qt.IBeamCursor : Qt.PointingHandCursor
            onClicked: {
                if (tile.latched)
                    tile.searching = true;
                else
                    OverlayState.jump("launcher");
            }
        }
    }

    // ─── results ─────────────────────────────────────────────────────

    Results {
        id: results
        x: 0
        y: 60
        width: 600
        rows: tile.rows
        thumbs: clips.thumbs
        currentIndex: tile.current
        emphasis: !tile.searching
        open: tile.listOpen
        fade: tile.swap
        onActivated: index => {
            tile.current = index;
            tile.activate(index);
        }
    }
}
