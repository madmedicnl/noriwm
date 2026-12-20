import QtQuick
import Quickshell.Networking
import "../../theme"
import "../../services"
import "../../components"

// 2×2 quick toggles: wifi, bluetooth / silence (DnD), caffeine. Click a
// circle = toggle. The wifi / bt latch is a separate focus card (net/NetCard)
// that grows out of these circles; `wifiCentre` / `btCentre` tell it where.
Item {
    id: tile

    readonly property bool btOn: BluetoothService.adapter ? BluetoothService.adapter.enabled : false

    // circle centres in tile coords (cells 64, gap 22, centred in 192)
    readonly property point wifiCentre: Qt.point(21 + 32, 21 + 32)
    readonly property point btCentre: Qt.point(107 + 32, 21 + 32)

    GlassTile {
        anchors.fill: parent

        Grid {
            anchors.centerIn: parent
            columns: 2
            spacing: 22

            IconToggle {
                on: Networking.wifiEnabled
                icon: Networking.wifiEnabled ? "wifi" : "wifi-off"
                onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
            }
            IconToggle {
                on: tile.btOn
                icon: tile.btOn ? "bluetooth" : "bluetooth-off"
                onClicked: if (BluetoothService.adapter) BluetoothService.adapter.enabled = !tile.btOn
            }
            IconToggle {
                on: Notifications.dnd
                icon: Notifications.dnd ? "bell-off" : "moon"
                onClicked: Notifications.dnd = !Notifications.dnd
            }
            IconToggle {
                on: Caffeine.enabled
                icon: "coffee"
                onClicked: Caffeine.toggle()
            }
        }
    }
}
