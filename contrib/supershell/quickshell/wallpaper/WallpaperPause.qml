import QtQuick
import Quickshell
import Quickshell.Niri
import "../services"

// Pauses video wallpapers while the focused workspace has windows, so motion
// only plays on an empty desktop. Driven by the niri workspace/window models.
Scope {
    id: root

    property bool covered: false

    function refresh() {
        const workspaces = Niri.workspaces ? Niri.workspaces.values : [];
        const focused = workspaces.find(w => w.focused) || workspaces.find(w => w.active);
        if (!focused) {
            root.covered = false;
            return;
        }
        const windows = Niri.windows ? Niri.windows.values : [];
        root.covered = windows.some(w => w.workspaceId === focused.id);
    }

    onCoveredChanged: Wallpapers.paused = covered

    Connections {
        target: Niri

        function onWorkspacesUpdated() {
            root.refresh();
        }

        function onWindowsUpdated() {
            root.refresh();
        }
    }

    // Fallback poll in case an event is missed.
    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }

    Component.onCompleted: {
        root.refresh();
        Wallpapers.paused = root.covered;
    }
}
