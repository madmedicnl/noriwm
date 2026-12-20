import QtQuick
import QtQuick.Shapes
import Quickshell.Services.UPower
import "../../theme"
import "../../components"

// Battery: 48 glass circle (like search / dropzones). A ring around the
// inside is the gauge; a vertical battery glyph in the middle fills with the
// charge (a bolt instead while plugged in). Charging = the ring breathes,
// low (≤15%) = danger. Hidden (0 wide) with no battery.
// With `icon` set it shows a peripheral (UPower device, e.g. AirPods): that
// icon replaces the battery glyph.
GlassTile {
    id: pill

    property var device: UPower.displayDevice
    property string icon: ""
    readonly property bool peripheral: icon !== ""
    readonly property var battery: device
    readonly property bool present: !!battery && (peripheral ? battery.percentage > 0 : (battery.isLaptopBattery !== false && battery.isPresent))
    readonly property int percent: {
        if (!present)
            return 0;
        const raw = battery.percentage;
        return Math.round(raw <= 1 ? raw * 100 : raw);
    }
    readonly property bool charging: present && (battery.state === UPowerDeviceState.Charging || battery.state === UPowerDeviceState.PendingCharge || battery.state === UPowerDeviceState.FullyCharged)
    readonly property bool low: !charging && percent <= 15

    visible: present
    radius: height / 2
    small: true
    implicitWidth: present ? 48 : 0
    width: implicitWidth

    property real level: percent / 100
    Behavior on level { NumberAnimation { duration: Theme.motionBase; easing.type: Easing.OutCubic } }

    readonly property color tint: low ? Theme.danger : Theme.activeFill
    readonly property real r: width / 2 - 6

    Shape {
        id: gauge
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        // track
        ShapePath {
            strokeWidth: 2.5
            strokeColor: Qt.rgba(1, 1, 1, 0.14)
            fillColor: "transparent"
            PathAngleArc {
                centerX: pill.width / 2
                centerY: pill.height / 2
                radiusX: pill.r
                radiusY: pill.r
                startAngle: 0
                sweepAngle: 360
            }
        }

        // charge, clockwise from the top
        ShapePath {
            strokeWidth: 2.5
            strokeColor: pill.tint
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: pill.width / 2
                centerY: pill.height / 2
                radiusX: pill.r
                radiusY: pill.r
                startAngle: -90
                sweepAngle: 360 * Math.max(0, Math.min(1, pill.level))
            }
        }

        SequentialAnimation on opacity {
            running: pill.charging
            loops: Animation.Infinite
            onRunningChanged: if (!running) gauge.opacity = 1
            NumberAnimation { to: 0.5; duration: 1100; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1; duration: 1100; easing.type: Easing.InOutSine }
        }
    }

    // Vertical battery glyph: outline + nub. Inside: the charge fill, or a
    // bolt while plugged in.
    Icon {
        visible: pill.peripheral
        anchors.centerIn: parent
        name: pill.icon
        size: 18
        color: pill.low ? Theme.danger : Theme.withAlpha(Theme.ink, 0.9)
    }

    Item {
        id: glyph
        visible: !pill.peripheral
        anchors.centerIn: parent
        anchors.verticalCenterOffset: 1
        width: 12
        height: 18
        readonly property color ink: pill.low ? Theme.danger : Theme.withAlpha(Theme.ink, 0.9)

        // nub
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: body.top
            width: 5
            height: 2
            radius: 1
            color: glyph.ink
        }

        Rectangle {
            id: body
            anchors.fill: parent
            radius: 3.5
            color: "transparent"
            border.width: 1.5
            border.color: glyph.ink
            antialiasing: true

            Rectangle {
                visible: !pill.charging
                readonly property real inner: body.height - 6
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 3
                width: body.width - 6
                height: Math.max(pill.level > 0 ? 1.5 : 0, inner * Math.max(0, Math.min(1, pill.level)))
                radius: 1
                color: pill.low ? Theme.danger : Theme.activeFill
            }

            Shape {
                id: bolt
                visible: pill.charging
                anchors.centerIn: parent
                width: 7
                height: 12
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeWidth: -1
                    fillColor: Theme.activeFill
                    startX: 4.6; startY: 0
                    PathLine { x: 0; y: 7 }
                    PathLine { x: 3.1; y: 7 }
                    PathLine { x: 2.4; y: 12 }
                    PathLine { x: 7; y: 4.8 }
                    PathLine { x: 3.9; y: 4.8 }
                    PathLine { x: 4.6; y: 0 }
                }
            }
        }
    }
}
