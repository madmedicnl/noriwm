import QtQuick
import "../theme"

// Compact 28px button (toast actions). tone: "ghost" (raised) | "primary"
// (white). Icon-only when label is empty → square.
Rectangle {
    id: button

    signal clicked

    property string label: ""
    property string icon: ""
    property string tone: "ghost"
    property int iconSize: 15

    readonly property bool primary: tone === "primary"
    readonly property color fg: primary ? Theme.onActive : Theme.ink

    implicitHeight: 28
    implicitWidth: label === "" ? 28 : Math.max(28, content.implicitWidth + 24)
    radius: Theme.radiusSm
    opacity: enabled ? 1 : 0.4
    color: {
        if (primary)
            return mouse.pressed ? Theme.mix(Theme.activeFill, Theme.ground, 0.15) : Theme.activeFill;
        return mouse.pressed ? Theme.raisedHover : (mouse.containsMouse ? Theme.mix(Theme.raised, Theme.raisedHover, 0.6) : Theme.raised);
    }
    Behavior on color { ColorAnim {} }
    Behavior on opacity { Anim {} }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 6

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.icon !== ""
            name: button.icon
            size: button.iconSize
            color: button.fg
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: button.label !== ""
            text: button.label
            font.family: Theme.sans
            font.pixelSize: Theme.textXs
            font.weight: Font.Medium
            color: button.fg
            Behavior on color { ColorAnim {} }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
