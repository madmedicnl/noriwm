import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import "../theme"

// List row. regular (launcher/clipboard): h56, chip or thumb lead,
// title + sub. compact (wifi/bt): h40 pill, bare icon, title only.
// selected = glassRaised bg, hover = glassRaised @ .5. `busy` spins
// loader-circle in place of the lead icon; `dim` fades the text.
Item {
    id: root

    property string size: "regular"   // regular | compact
    property string lead: "icon"      // icon | thumb
    property string icon: ""
    property url thumb: ""
    property string title: ""
    property string sub: ""
    property string meta: ""
    property string trailIcon: ""
    property bool selected: false
    property bool busy: false
    property bool dim: false
    // regular rows: match the container (outer radius − padding)
    property real radius: compact ? height / 2 : Theme.radiusPanel - 8
    signal clicked

    readonly property bool compact: size === "compact"
    readonly property bool hovered: mouse.containsMouse

    implicitWidth: 320
    implicitHeight: compact ? 40 : 56

    Rectangle {
        anchors.fill: parent
        radius: Math.min(root.radius, height / 2)
        color: Theme.glassRaised
        opacity: root.selected ? 1 : root.hovered ? 0.5 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.motionFast; easing.type: Easing.OutCubic } }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: root.compact ? 12 : 10
        anchors.rightMargin: root.compact ? 12 : 14
        spacing: root.compact ? 10 : 14

        // lead
        Item {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: root.compact ? 18 : root.lead === "thumb" ? 52 : 36
            implicitHeight: root.compact ? 18 : root.lead === "thumb" ? 38 : 36

            Rectangle {
                anchors.fill: parent
                visible: !root.compact && root.lead !== "thumb"
                radius: width / 2
                color: Theme.glassRaised
            }

            Icon {
                id: leadIcon
                visible: root.compact || root.lead !== "thumb"
                anchors.centerIn: parent
                name: root.busy ? "loader-circle" : root.icon
                size: root.compact ? 18 : 20
                color: root.dim ? Theme.inkFaint : root.compact ? Theme.withAlpha(Theme.ink, 0.85) : Theme.ink
                RotationAnimator on rotation {
                    running: root.busy && leadIcon.visible
                    from: 0
                    to: 360
                    duration: 900
                    loops: Animation.Infinite
                    onRunningChanged: if (!running) leadIcon.rotation = 0
                }
            }

            Image {
                id: thumbImg
                visible: !root.compact && root.lead === "thumb"
                anchors.fill: parent
                source: visible ? root.thumb : ""
                sourceSize: Qt.size(104, 76)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                smooth: true
                layer.enabled: visible
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: thumbMask
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1.0
                }
            }

            Rectangle {
                id: thumbMask
                anchors.fill: parent
                radius: 9
                visible: false
                layer.enabled: true
            }
        }

        // text
        Column {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 1

            Text {
                width: parent.width
                text: root.title
                font.family: Theme.sans
                font.pixelSize: Theme.textSm
                font.weight: root.compact ? Font.Medium : Font.DemiBold
                color: root.dim ? Theme.inkFaint : Theme.ink
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                visible: !root.compact && text !== ""
                text: root.sub
                font.family: Theme.sans
                font.pixelSize: Theme.textXs
                color: root.dim ? Theme.inkFaint : Theme.inkMuted
                elide: Text.ElideRight
            }
        }

        Text {
            Layout.alignment: Qt.AlignVCenter
            visible: text !== ""
            text: root.meta
            font.family: Theme.sans
            font.pixelSize: Theme.textXs
            font.features: { "tnum": 1 }
            color: Theme.inkFaint
        }

        Icon {
            Layout.alignment: Qt.AlignVCenter
            visible: root.trailIcon !== ""
            name: root.trailIcon
            size: 16
            color: Theme.withAlpha(Theme.ink, 0.6)
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
}
