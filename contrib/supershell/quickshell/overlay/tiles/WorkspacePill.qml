pragma ComponentBehavior: Bound

import QtQuick
import "../../theme"
import "../../services"
import "../../components"

// Workspace dots in a glass pill: active = white elongated pill, occupied =
// grey, empty = faint. Width hugs the dots. Click a dot to switch.
GlassTile {
    id: pill

    radius: height / 2
    small: true
    implicitWidth: dots.width + 40
    width: implicitWidth
    Behavior on width { SizeAnim {} }

    Row {
        id: dots
        anchors.centerIn: parent
        spacing: 10

        Repeater {
            model: Hypr.workspaceIds

            WorkspaceDot {
                id: dot
                required property int modelData
                dotState: modelData === Hypr.focusedWorkspace ? "active" : Hypr.isOccupied(modelData) ? "occupied" : "empty"

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -6
                    onClicked: Hypr.focusWorkspace(dot.modelData)
                }
            }
        }
    }
}
