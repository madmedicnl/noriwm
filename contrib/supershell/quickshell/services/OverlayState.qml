pragma Singleton

import QtQuick
import Quickshell
import "../theme"

// The super overlay's state machine (docs/super-overlay.md → Modes).
//
//   hidden ──Super down──▶ peek ──Super up──▶ hidden
//      │                     │
//      └──────jump(tile)─────┴──▶ latch ──close / Esc──▶ hidden
//
// Super down/up comes from scripts/super-watch.py (shell.qml). Super+<key>
// actions are niri keybinds calling `quickshell ipc call overlay ...`.
Singleton {
    id: root

    // "hidden" | "peek" | "latch"
    property string mode: "hidden"
    // "" | "launcher" | "clipboard" | "wifi" | "bt" | "notifications"
    property string tile: ""
    // Monitor name the overlay opened on (focused output only).
    property string screenName: ""
    // Set BEFORE `mode` changes: true when closing/hiding, false when opening.
    // Animations pick their curve from this (a binding on `mode`/`latched`
    // itself is still stale when the Behavior starts).
    property bool leaving: false
    // Last tile that was latched, so content can finish its exit morph.
    property string lastTile: ""

    // Wallpaper wheel open: a glass strip on its own surface, 12px under the
    // column as it already is (the overlay itself doesn't move or change).
    property bool wheel: false
    readonly property int wheelH: 140
    // Column height in overlay design px, set by Overlay.qml.
    property real gridHeight: 252
    // Visual y of the column's bottom edge (the overlay is top-centred at
    // Theme.overlayScale).
    function columnBottomY() {
        return Theme.overlayTopPx + gridHeight * Theme.overlayScale;
    }
    function wheelY(screenH) {
        return Math.min(columnBottomY() + 12, screenH - wheelH - 24);
    }
    // Unscaled y used inside Overlay.qml's scaled stage.
    function columnY(screenH) {
        return Math.round(Theme.overlayTopPx / Theme.overlayScale);
    }

    // Super+Y: keep (or bring up) the peek around the wheel; a latched tile
    // morphs back first.
    function openWheel() {
        cancelPeekDelay();
        if (mode === "hidden")
            screenName = focusedScreen();
        leaving = false;
        tile = "";
        mode = "peek";
        wheel = true;
    }

    readonly property bool shown: mode !== "hidden"

    // Wifi / bt card holds the overlay: while latched, and through the close
    // fade after it (the card just fades out with the overlay, the grid
    // doesn't come back first). Cleared once the overlay has faded out
    // (Overlay.qml resets `leaving`).
    readonly property bool netHeld: (mode === "latch" && (tile === "wifi" || tile === "bt"))
        || (leaving && mode === "hidden" && (lastTile === "wifi" || lastTile === "bt"))
    readonly property bool latched: mode === "latch"

    readonly property var tiles: ["launcher", "clipboard", "wifi", "bt", "notifications"]

    // Super alone has to be held this long before the main overlay peeks, so
    // quick Super+<key> chords (workspace switches, focus, ...) never flash it.
    readonly property int peekDelayMs: 500
    Timer {
        id: peekDelay
        interval: root.peekDelayMs
        onTriggered: {
            if (mode !== "hidden")
                return;
            screenName = focusedScreen();
            leaving = false;
            mode = "peek";
        }
    }

    function cancelPeekDelay() {
        peekDelay.stop();
    }

    function latch(name) {
        leaving = false;
        lastTile = name;
        tile = name;
        mode = "latch";
    }

    function focusedScreen() {
        return Hypr.focusedOutput();
    }

    // Super down: wait out the delay before peeking (a quick Super+<key>
    // switch cancels it via release() or cancelPeekDelay()).
    function peek() {
        if (mode !== "hidden")
            return;
        peekDelay.restart();
    }

    // Super up. A latched tile stays open.
    function release() {
        peekDelay.stop();
        if (mode !== "peek")
            return;
        leaving = true;
        mode = "hidden";
    }

    function jump(name) {
        if (tiles.indexOf(name) < 0)
            return;
        cancelPeekDelay();
        if (mode === "hidden")
            screenName = focusedScreen();
        latch(name);
    }

    // Esc / click outside / lock: everything closes.
    function close() {
        cancelPeekDelay();
        leaving = true;
        mode = "hidden";
        tile = "";
    }
}
