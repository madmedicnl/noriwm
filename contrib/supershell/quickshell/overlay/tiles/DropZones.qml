pragma ComponentBehavior: Bound

import QtQuick
import "../../theme"
import "../../services"
import "../../components"

// Taildrop targets: one icon-only DropZone circle per online peer; hugs them.
// Peek only (the window's input mask covers the grid; keyboard stays
// ungrabbed): drag files over a zone → hover, drop → flash + send. The send
// lives in the Taildrop service, so it survives the overlay closing.
Item {
    id: zones

    readonly property var peers: Taildrop.peers

    Connections {
        target: OverlayState
        function onShownChanged() {
            if (OverlayState.shown)
                Taildrop.refresh();
        }
    }

    implicitWidth: row.implicitWidth

    Row {
        id: row
        height: parent.height
        spacing: Theme.gap

        Repeater {
            model: zones.peers

            DropZone {
                id: zone
                required property var modelData
                required property int index

                property bool dragOver: false
                property bool flashing: false

                width: 48
                height: zones.height
                icon: modelData.icon
                name: modelData.name
                zoneState: flashing ? "done" : dragOver ? "hover" : "idle"
                progress: Taildrop.sending && Taildrop.sendingTo === modelData.address ? Math.max(0, Taildrop.progress) : -1
                onFlashFinished: flashing = false

                DropArea {
                    anchors.fill: parent
                    keys: ["text/uri-list"]
                    onEntered: drag => {
                        if (!drag.hasUrls || Taildrop.sending) {
                            drag.accepted = false;
                            return;
                        }
                        drag.accept(Qt.CopyAction);
                        zone.dragOver = true;
                    }
                    onExited: zone.dragOver = false
                    onDropped: drop => {
                        zone.dragOver = false;
                        if (!drop.hasUrls || !Taildrop.send(zone.modelData, drop.urls))
                            return;
                        drop.accept(Qt.CopyAction);
                        zone.flashing = true;
                    }
                }
            }
        }
    }
}
