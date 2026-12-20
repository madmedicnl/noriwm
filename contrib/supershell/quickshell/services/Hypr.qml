pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Niri

// Workspace state for the overlay's workspace dots, backed by niri/noriwm IPC
// (file keeps its upstream name so the overlay components stay unchanged).
//
// Niri lists every configured workspace, so "live" means occupied, focused or
// active: the first five always get a dot, anything beyond that appears while
// it is in use and drops off again when it empties.
Singleton {
    id: root

    property int focusedWorkspace: -1

    readonly property int persistentWorkspaces: 5

    property var workspaceIds: [1, 2, 3, 4, 5]

    // Workspace idx values currently occupied (or focused/active).
    property var liveIds: []

    function isOccupied(id) {
        return root.liveIds.indexOf(id) !== -1;
    }

    function rebuildWorkspaces() {
        const values = Niri.workspaces ? Niri.workspaces.values : [];
        const live = [];
        let focused = -1;
        let active = -1;

        for (const workspace of values) {
            const idx = workspace.idx;
            if (workspace.occupied || workspace.focused || workspace.active)
                live.push(idx);
            if (workspace.focused && focused < 0)
                focused = idx;
            if (workspace.active && active < 0)
                active = idx;
        }
        if (focused < 0)
            focused = active;

        const ids = [];
        for (let id = 1; id <= root.persistentWorkspaces; id++)
            ids.push(id);
        for (const id of live) {
            if (ids.indexOf(id) === -1)
                ids.push(id);
        }
        if (focused > 0 && ids.indexOf(focused) === -1)
            ids.push(focused);

        ids.sort((a, b) => a - b);
        live.sort((a, b) => a - b);

        root.focusedWorkspace = focused;
        root.liveIds = live;
        root.workspaceIds = ids;
    }

    function focusWorkspace(id) {
        Niri.dispatch(["focus-workspace", String(id)]);
    }

    function focusedOutput() {
        const values = Niri.workspaces ? Niri.workspaces.values : [];
        const workspace = values.find(w => w.focused) || values.find(w => w.active);
        if (workspace && workspace.output)
            return workspace.output;
        const screens = Quickshell.screens;
        return screens.length > 0 ? screens[0].name : "";
    }

    Connections {
        target: Niri

        function onWorkspacesUpdated() {
            root.rebuildWorkspaces();
        }

        function onWindowsUpdated() {
            root.rebuildWorkspaces();
        }
    }

    Component.onCompleted: {
        Niri.refreshWorkspaces();
        Niri.refreshWindows();
        root.rebuildWorkspaces();
    }
}
