import QtQuick
import QtQuick.Effects
import "../../theme"
import "../../components"

// Notification row: hairline on top, glyph (icon or 18px image), title/body,
// time. Not boxed; `selected` = glassRaised pill bleeding 12px left/right.
Item {
    id: root

    property string icon: "bell"
    property url image: ""
    property string title: ""
    property string body: ""
    property string time: ""
    property bool selected: false
    property bool topLine: true
    signal clicked
    signal dismissRequested

    implicitWidth: 360
    implicitHeight: col.implicitHeight + 26

    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: -12
        anchors.rightMargin: -12
        // concentric with the panel: tile radius − 12px inset
        radius: Theme.radiusWidget - 12
        color: Theme.glassRaised
        opacity: root.selected ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.motionFast; easing.type: Easing.OutCubic } }
    }

    Rectangle {
        visible: root.topLine && !root.selected
        width: parent.width
        height: 1
        color: Theme.line
    }

    Item {
        id: glyph
        x: 0
        y: 13 + 2
        width: 18
        height: 18

        Icon {
            visible: root.image.toString() === ""
            anchors.fill: parent
            name: root.icon
            size: 18
            color: Theme.withAlpha(Theme.ink, 0.85)
        }

        Image {
            id: img
            visible: root.image.toString() !== ""
            anchors.fill: parent
            source: root.image
            sourceSize: Qt.size(36, 36)
            fillMode: Image.PreserveAspectCrop
            smooth: true
            layer.enabled: visible
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: imgMask
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
            }
        }

        Rectangle {
            id: imgMask
            anchors.fill: parent
            radius: 5
            visible: false
            layer.enabled: true
        }
    }

    Column {
        id: col
        anchors.left: glyph.right
        anchors.leftMargin: 14
        anchors.right: timeText.left
        anchors.rightMargin: 14
        y: 13
        spacing: 2

        Text {
            width: parent.width
            text: root.title
            font.family: Theme.sans
            font.pixelSize: Theme.textSm
            font.weight: Font.DemiBold
            color: Theme.ink
            elide: Text.ElideRight
        }

        Text {
            width: parent.width
            visible: text !== ""
            text: root.body
            font.family: Theme.sans
            font.pixelSize: Theme.textSm
            color: Theme.inkMuted
            elide: Text.ElideRight
            maximumLineCount: 1
        }
    }

    Text {
        id: timeText
        anchors.right: parent.right
        y: 13 + 2
        text: root.time
        font.family: Theme.sans
        font.pixelSize: Theme.textXs
        font.features: { "tnum": 1 }
        color: Theme.inkFaint
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => mouse.button === Qt.RightButton ? root.dismissRequested() : root.clicked()
    }
}
