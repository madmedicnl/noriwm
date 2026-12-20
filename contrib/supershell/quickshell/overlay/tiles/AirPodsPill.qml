pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import "../../theme"
import "../../services"
import "../../components"

// AirPods in one glass pill: a mini ring gauge each for left, right and the
// case; a charging part's ring breathes. A part reading 0% (bud out of range, case
// shut / away) is left out. Hidden (0 wide) without AirPods.
GlassTile {
    id: pill

    visible: AirPods.available
    radius: height / 2
    small: true
    implicitWidth: AirPods.available ? parts.width + 24 : 0   // one ring = a 48 circle
    width: implicitWidth
    Behavior on width { SizeAnim {} }

    component Part: Row {
        id: part
        property string label
        property var info
        readonly property int level: info.level
        readonly property bool charging: info.charging
        readonly property bool low: !charging && level <= 15
        readonly property color ink: low ? Theme.danger : Theme.withAlpha(Theme.ink, 0.9)

        visible: level > 0

        Item {
            width: 24
            height: 24
            anchors.verticalCenter: parent.verticalCenter

            property real lv: part.level / 100
            Behavior on lv { NumberAnimation { duration: Theme.motionBase; easing.type: Easing.OutCubic } }
            id: ring

            Shape {
                id: gauge
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                // charging = the ring breathes (like the laptop battery)
                SequentialAnimation on opacity {
                    running: part.charging
                    loops: Animation.Infinite
                    onRunningChanged: if (!running) gauge.opacity = 1
                    NumberAnimation { to: 0.5; duration: 1100; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1; duration: 1100; easing.type: Easing.InOutSine }
                }
                ShapePath {
                    strokeWidth: 2
                    strokeColor: Qt.rgba(1, 1, 1, 0.14)
                    fillColor: "transparent"
                    PathAngleArc { centerX: 12; centerY: 12; radiusX: 10.5; radiusY: 10.5; startAngle: 0; sweepAngle: 360 }
                }
                ShapePath {
                    strokeWidth: 2
                    strokeColor: part.low ? Theme.danger : Theme.activeFill
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: 12; centerY: 12; radiusX: 10.5; radiusY: 10.5; startAngle: -90; sweepAngle: 360 * Math.max(0, Math.min(1, ring.lv)) }
                }
            }

            // tabler airpods-l / airpods-r / device-airpods-case
            Icon {
                anchors.centerIn: parent
                name: part.label === "L" ? "airpods-l" : part.label === "R" ? "airpods-r" : "device-airpods-case"
                size: 14
                strokeWidth: 2.2
                color: part.ink
            }
        }
    }

    Row {
        id: parts
        anchors.centerIn: parent
        spacing: 8

        Part { label: "L"; info: AirPods.left }
        Part { label: "R"; info: AirPods.right }
        Part { label: "case"; info: AirPods.casePart }
    }
}
