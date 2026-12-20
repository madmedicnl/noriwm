import QtQuick
import "../../theme"

// Workspace dot: active = 24×8 white, occupied .45, empty .14.
Rectangle {
    id: root

    property string dotState: "empty"   // active | occupied | empty

    width: dotState === "active" ? 24 : 8
    height: 8
    radius: 4
    color: dotState === "active" ? Theme.activeFill : dotState === "occupied" ? Qt.rgba(1, 1, 1, 0.45) : Qt.rgba(1, 1, 1, 0.14)

    Behavior on width { NumberAnimation { duration: Theme.motionBase; easing.type: Easing.OutCubic } }
    Behavior on color { ColorAnimation { duration: Theme.motionBase; easing.type: Easing.OutCubic } }
}
