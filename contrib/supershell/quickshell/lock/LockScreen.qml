pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland

// The lock itself: one surface per display, held by the compositor rather than
// by a layer shell.
//
// This is ext-session-lock, which is the difference between a window that covers
// the screen and a session that cannot be got at. If this process dies while it
// is up, the compositor keeps the session locked; a restarted Quickshell takes
// the lock back over (hyprland.lua: allow_session_lock_restore).
//
// Everything drawn is in LockFace.qml. All that is here is the plumbing, and it
// is short on purpose: the one property that matters is `locked`, and the only
// thing in the shell that sets it is Lock.
Scope {
    id: screen

    // Overlay ↔ lock morph layer; hidden once the lock covers every output.
    Variants {
        model: Quickshell.screens

        LockMorphWindow {
            required property var modelData
            screen: modelData
        }
    }

    // Unlock: the morph layer takes over the final frame, then releases.
    Connections {
        target: Lock
        function onStateChanged() {
            if (Lock.state === "won" && Lock.locked)
                LockMorph.leave();
        }
    }

    WlSessionLock {
        id: session

        locked: Lock.locked

        onSecureStateChanged: {
            if (session.secure)
                LockMorph.covered();
        }

        surface: WlSessionLockSurface {
            // Under everything, so a wallpaper that fails to load — or a frame
            // drawn before it has — is black rather than white. The one flash a
            // lock screen must never have is a bright one.
            color: "black"

            // Defaults = the morph's final frame; no intro, so the first
            // frame matches the layer it replaces.
            LockFace {
                anchors.fill: parent
            }
        }
    }
}
