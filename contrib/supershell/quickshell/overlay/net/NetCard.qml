pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Networking
import "../../theme"
import "../../services"
import "../../components"

// Wifi / bluetooth card (latch "wifi" | "bt"). Takes the overlay over like
// the launcher: the rest fades out (Overlay.qml) and this card grows out of
// the toggle circle it belongs to — 64 circle (r32) → 380 card (r32), so the corners
// never change. Header: icon chip, title, on/off switch; then the list.
// Padding 12 + 40px pill rows (r20) = concentric with r32.
Item {
    id: card

    // Toggle-circle centres in window coords (from OverlayGrid / TogglesTile).
    property point wifiOrigin: Qt.point(0, 0)
    property point btOrigin: Qt.point(0, 0)
    // Final top-left, set by Overlay.qml.
    property real finalX: 0
    property real finalY: 0

    readonly property bool open: OverlayState.latched && (OverlayState.tile === "wifi" || OverlayState.tile === "bt")
    // Which list; kept after unlatch so the exit morph still shows it.
    property string kind: "wifi"
    onOpenChanged: if (open) kind = OverlayState.tile
    Connections {
        target: OverlayState
        function onTileChanged() {
            if (card.open)
                card.kind = OverlayState.tile;
        }
    }

    function handleKey(event) {
        if (!open)
            return false;
        return kind === "bt" ? btList.handleKey(event) : wifiList.handleKey(event);
    }

    readonly property bool btOn: BluetoothService.adapter ? BluetoothService.adapter.enabled : false
    readonly property bool on: kind === "bt" ? btOn : Networking.wifiEnabled
    function toggle() {
        if (kind === "bt") {
            if (BluetoothService.adapter)
                BluetoothService.adapter.enabled = !btOn;
        } else {
            Networking.wifiEnabled = !Networking.wifiEnabled;
        }
    }

    // ─── morph ───────────────────────────────────────────────────────

    // Overlay.qml: false while the overlay fades in, so a reopen snaps.
    property bool animate: true
    // Held through the overlay's close fade (no shrink back to the circle).
    property real p: OverlayState.netHeld ? 1 : 0
    Behavior on p {
        enabled: card.animate
        NumberAnimation {
            // Curve from OverlayState.leaving: `open` is stale when this starts.
            duration: OverlayState.leaving || !card.open ? Theme.latchOut : 320
            easing.type: OverlayState.leaving || !card.open ? Easing.InCubic : Easing.BezierSpline
            easing.bezierCurve: Theme.latchCurve
        }
    }
    readonly property real ms: p * Theme.latchIn
    function lerp(a, b) {
        return a + (b - a) * card.p;
    }

    readonly property int cardW: 380
    readonly property int pad: 12
    readonly property int headH: 48
    readonly property real listTop: pad + headH + 9
    property real listH: kind === "bt" ? btList.implicitHeight : wifiList.implicitHeight
    Behavior on listH { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    readonly property real cardH: listTop + listH + pad

    readonly property point origin: kind === "bt" ? btOrigin : wifiOrigin

    visible: p > 0.001

    GlassTile {
        id: body
        readonly property real w: card.lerp(64, card.cardW)
        readonly property real h: card.lerp(64, card.cardH)
        x: card.lerp(card.origin.x - 32, card.finalX)
        y: card.lerp(card.origin.y - 32, card.finalY)
        width: w
        height: h
        radius: 32
        clipContent: true
        opacity: Math.min(1, card.p * 4)

        // eat clicks (else the overlay closes)
        MouseArea {
            anchors.fill: parent
        }

        // Content is laid out at the final size, centred in the growing
        // card, and fades in once there's room for it.
        Item {
            id: content
            width: card.cardW
            height: card.cardH
            x: (body.width - width) / 2
            y: 0
            opacity: Math.max(0, Math.min(1, (card.p - 0.35) / 0.45))
            scale: 0.96 + 0.04 * card.p

            // header
            Item {
                x: card.pad
                y: card.pad
                width: card.cardW - card.pad * 2
                height: card.headH

                Rectangle {
                    id: chip
                    x: 4
                    anchors.verticalCenter: parent.verticalCenter
                    width: 40
                    height: 40
                    radius: 20
                    color: card.on ? Theme.activeFill : Theme.toggleOff
                    Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }

                    Icon {
                        anchors.centerIn: parent
                        name: card.kind === "bt" ? (card.on ? "bluetooth" : "bluetooth-off") : (card.on ? "wifi" : "wifi-off")
                        size: 20
                        color: card.on ? Theme.onActive : Theme.ink
                    }
                }

                Text {
                    anchors.left: chip.right
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: card.kind === "bt" ? "Bluetooth" : "Wi-Fi"
                    color: Theme.ink
                    font.family: Theme.sans
                    font.pixelSize: Theme.textBase
                    font.weight: Font.DemiBold
                }

                // on/off switch
                Rectangle {
                    id: sw
                    anchors.right: parent.right
                    anchors.rightMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    width: 46
                    height: 28
                    radius: 14
                    color: card.on ? Theme.activeFill : Theme.toggleOff
                    Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }

                    Rectangle {
                        width: 22
                        height: 22
                        radius: 11
                        y: 3
                        x: card.on ? sw.width - width - 3 : 3
                        color: card.on ? Theme.onActive : Theme.ink
                        Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 1.2 } }
                        Behavior on color { ColorAnimation { duration: 180 } }
                    }

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -6
                        cursorShape: Qt.PointingHandCursor
                        onClicked: card.toggle()
                    }
                }
            }

            // hairline under the header
            Rectangle {
                x: card.pad + 12
                y: card.pad + card.headH + 4
                width: card.cardW - (card.pad + 12) * 2
                height: 1
                color: Theme.line
            }

            Item {
                x: card.pad
                y: card.listTop
                width: card.cardW - card.pad * 2
                height: card.listH

                WifiList {
                    id: wifiList
                    width: parent.width
                    active: card.open && card.kind === "wifi"
                    ms: card.ms
                    opacity: card.kind === "wifi" ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                }

                BtList {
                    id: btList
                    width: parent.width
                    active: card.open && card.kind === "bt"
                    ms: card.ms
                    opacity: card.kind === "bt" ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                }
            }
        }
    }
}
