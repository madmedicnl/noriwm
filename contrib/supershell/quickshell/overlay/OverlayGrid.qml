pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.Pipewire
import "../theme"
import "../services"
import "../components"
import "tiles"
import "../lock"

// The control-center column (docs/super-overlay-design.md → Main overlay).
// 600 wide, 6 columns × 90, gaps 12. Every tile sits at its rest rect; a
// latched tile morphs itself (it may draw outside its rect). The grid only
// dims / slides the neighbours of the latched tile, per the storyboard.
//
// Latchable tiles (SearchTile, NotificationsTile): root Item at its rest rect, with
//   property bool latched          — this tile is the latched one
//   function handleKey(event): bool — keys while latched (true = handled)
Item {
    id: grid

    readonly property string tile: OverlayState.latched ? OverlayState.tile : ""
    readonly property bool netLatched: tile === "wifi" || tile === "bt"
    readonly property bool searchLatched: tile === "launcher" || tile === "clipboard"
    readonly property bool noticesLatched: tile === "notifications"

    // Launcher block height (bar + results; bar at y0, results at y60).
    readonly property real launcherHeight: search.fullHeight
    // wifi / bt circle centres in grid coords, for the NetCard's origin
    readonly property point wifiCentre: Qt.point(toggles.x + toggles.wifiCentre.x, toggles.y + toggles.wifiCentre.y)
    readonly property point btCentre: Qt.point(toggles.x + toggles.btCentre.x, toggles.y + toggles.btCentre.y)

    // Column x for 1-based column n.
    function colX(n) {
        return (n - 1) * (Theme.col + Theme.gap);
    }

    function handleKey(event) {
        if (searchLatched)
            return search.handleKey(event);
        if (noticesLatched)
            return notices.handleKey(event);
        return false;
    }

    // Neighbour opacity while something else is latched.
    function fadeFor(name) {
        if (tile === "" || tile === name)
            return 1;
        if (netLatched)
            return 1;   // the whole grid recedes instead (Overlay.qml)
        return 0;   // launcher / clipboard / notifications: everything else goes
    }

    height: Math.max(notices.y + notices.height, 252)


    // Shared fade behaviour: enter on the latch curve, exit 200ms ease-in.
    component Fade: NumberAnimation {
        // Launcher/clipboard take over: neighbours vanish at once instead of
        // ghosting through the full-size launcher while it opens.
        duration: OverlayState.leaving ? Theme.latchOut
            : (OverlayState.latched && (OverlayState.tile === "launcher" || OverlayState.tile === "clipboard") ? 1
                : (OverlayState.latched && OverlayState.tile === "notifications" ? 180 : Theme.latchIn))
        easing.type: OverlayState.leaving ? Easing.InCubic : Easing.BezierSpline
        easing.bezierCurve: Theme.latchCurve
    }

    // ─── row 1 ───────────────────────────────────────────────────────

    SearchTile {
        id: search
        x: 0
        y: 0
        width: 48
        height: 48
        z: latched ? 10 : 1
        latched: grid.searchLatched
        opacity: grid.searchLatched ? 1 : grid.fadeFor("search")
        Behavior on opacity {
            enabled: !grid.searchLatched
            Fade {}
        }
    }

    // Dropzones + workspaces slide right and fade while the search bar stretches.
    property real slide: searchLatched ? 120 : 0
    Behavior on slide { Fade {} }

    DropZones {
        id: drops
        // right-aligned: just left of the device batteries / battery / workspaces
        x: devices.x - (devices.width > 0 ? 12 : 0) - width
        y: 0
        width: implicitWidth
        height: 48
        opacity: grid.fadeFor("drops")
        Behavior on opacity {
            enabled: !grid.searchLatched
            Fade {}
        }
    }

    DeviceBatteries {
        id: devices
        x: battery.x - (battery.width > 0 ? 12 : 0) - width
        y: 0
        height: 48
        opacity: grid.fadeFor("battery")
        Behavior on opacity {
            enabled: !grid.searchLatched
            Fade {}
        }
    }

    BatteryPill {
        id: battery
        x: ws.x - (width > 0 ? width + 12 : 0)
        y: 0
        height: 48
        opacity: grid.fadeFor("battery")
        Behavior on opacity {
            enabled: !grid.searchLatched
            Fade {}
        }
    }

    WorkspacePill {
        id: ws
        x: grid.width - width + grid.slide
        y: 0
        height: 48
        opacity: grid.fadeFor("ws")
        Behavior on opacity {
            enabled: !grid.searchLatched
            Fade {}
        }
    }

    // ─── row 2 ───────────────────────────────────────────────────────

    ClockWidget {
        x: grid.colX(1)
        y: 60
        showDate: false
        // the lock morph layer takes this clock over: hide ours at once
        opacity: LockMorph.phase === "in" ? 0 : grid.fadeFor("clock")
        Behavior on opacity {
            enabled: !grid.searchLatched && LockMorph.phase !== "in"
            Fade {}
        }
    }

    GlassLevel {
        x: grid.colX(3)
        y: 60
        width: Theme.col
        height: 192
        readonly property var sink: Pipewire.defaultAudioSink
        readonly property bool muted: sink && sink.audio ? sink.audio.muted : false
        level: sink && sink.audio && !muted ? Math.min(1, sink.audio.volume) : 0
        icon: muted ? "volume-x" : "volume-2"
        onMoved: v => {
            if (!sink || !sink.audio)
                return;
            sink.audio.volume = v;
            sink.audio.muted = v <= 0;
        }
        opacity: grid.fadeFor("volume")
        Behavior on opacity {
            enabled: !grid.searchLatched
            Fade {}
        }
    }

    GlassLevel {
        x: grid.colX(4)
        y: 60
        width: Theme.col
        height: 192
        level: Brightness.known ? Brightness.percent / 100 : 0
        icon: "sun"
        onMoved: v => Brightness.set(v * 100)
        opacity: grid.fadeFor("brightness")
        Behavior on opacity {
            enabled: !grid.searchLatched
            Fade {}
        }
    }

    TogglesTile {
        id: toggles
        x: grid.colX(5)
        y: 60
        width: 192
        height: 192
        opacity: grid.fadeFor("toggles")
        Behavior on opacity {
            enabled: !grid.searchLatched
            Fade {}
        }
    }

    // ─── row 3 ───────────────────────────────────────────────────────

    NotificationsTile {
        id: notices
        x: 0
        y: 264
        width: grid.width
        z: latched ? 10 : 1
        latched: grid.noticesLatched
        opacity: grid.fadeFor("notifications")
        Behavior on opacity {
            enabled: !grid.searchLatched
            Fade {}
        }
    }
}
