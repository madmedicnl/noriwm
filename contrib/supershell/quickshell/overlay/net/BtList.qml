pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Bluetooth
import "../../theme"
import "../../components"
import "../../services"

// Bluetooth latch list: connected → paired → separator → nearby. Discovers
// while open + powered; pairing goes through BluetoothService (pair + trust +
// connect), its code shows as the row's meta and Enter confirms the prompt.
Item {
    id: bt

    property bool active: false
    property real ms: 300

    implicitHeight: list.implicitHeight

    readonly property var adapter: BluetoothService.adapter
    readonly property bool on: BluetoothService.ready
    readonly property var connectedDevs: on ? BluetoothService.savedDevices.filter(d => d.connected) : []
    readonly property var pairedDevs: on ? BluetoothService.savedDevices.filter(d => !d.connected) : []
    readonly property var nearbyDevs: on ? BluetoothService.nearbyDevices.filter(d => bt.named(d)) : []

    property string pin: ""         // typed digits for a PIN prompt
    property bool _scanning: false

    // nearby devices without a real name only report their MAC
    function named(d) {
        const n = d.name || d.deviceName || "";
        return n !== "" && !/^([0-9A-F]{2}[-:]){5}[0-9A-F]{2}$/i.test(n);
    }

    function iconFor(d) {
        const i = (d && d.icon) || "";
        if (i.includes("head")) return "headphones";
        if (i.includes("audio") || i.includes("speaker")) return "speaker";
        if (i.includes("mouse")) return "mouse";
        if (i.includes("keyboard")) return "keyboard";
        if (i.includes("gaming")) return "gamepad-2";
        if (i.includes("phone")) return "smartphone";
        return "bluetooth";
    }

    function mine(d) {
        return d && BluetoothService.busy && BluetoothService.address === d.address;
    }

    // "Confirm passkey 482913 (yes/no)" / "Enter on your device: 482913" → "482 913"
    function code() {
        const m = (BluetoothService.displayCode + " " + BluetoothService.prompt).match(/\d{4,}/);
        if (!m)
            return "";
        const s = m[0];
        return s.length === 6 ? s.slice(0, 3) + " " + s.slice(3) : s;
    }

    function activate(d) {
        if (!d)
            return;
        if (mine(d) && BluetoothService.prompt !== "") {
            if (BluetoothService.promptInput) {
                if (pin.length > 0)
                    BluetoothService.reply(pin);
            } else {
                BluetoothService.reply("yes");
            }
            pin = "";
            return;
        }
        if (BluetoothService.busy || d.pairing)
            return;
        if (d.connected)
            BluetoothService.act(d, "disconnect");
        else
            BluetoothService.connectDevice(d);
    }

    function scan(on) {
        if (!adapter)
            return;
        if (on && BluetoothService.ready) {
            adapter.discovering = true;
            _scanning = true;
        } else if (_scanning) {
            adapter.discovering = false;
            _scanning = false;
        }
    }

    function rescan() {
        if (!adapter || !BluetoothService.ready)
            return;
        scan(false);
        restart.restart();
    }

    function handleKey(e) {
        const k = e.key;
        const prompting = BluetoothService.prompt !== "";
        if (prompting && BluetoothService.promptInput) {
            if (k === Qt.Key_Backspace) {
                pin = pin.slice(0, -1);
                return true;
            }
            if (/^[0-9]$/.test(e.text)) {
                pin += e.text;
                return true;
            }
        }
        if (prompting && k === Qt.Key_Escape) {
            BluetoothService.reply("no");
            pin = "";
            return true;
        }
        if (e.modifiers & (Qt.ControlModifier | Qt.AltModifier))
            return false;
        if (k === Qt.Key_J || k === Qt.Key_Down) {
            list.move(1);
        } else if (k === Qt.Key_K || k === Qt.Key_Up) {
            list.move(-1);
        } else if (k === Qt.Key_Return || k === Qt.Key_Enter) {
            // a pending prompt is answered whichever row is selected
            const busyDev = BluetoothService.devices.find(d => bt.mine(d));
            activate(prompting && busyDev ? busyDev : list.currentValue);
        } else if (k === Qt.Key_Space) {
            if (adapter)
                adapter.enabled = !adapter.enabled;
        } else if (k === Qt.Key_D) {
            const d = list.currentValue;
            if (list.ddPressed() && d && BluetoothService.saved(d) && !BluetoothService.busy)
                BluetoothService.act(d, "remove");
        } else if (k === Qt.Key_R) {
            rescan();
        } else {
            return false;
        }
        return true;
    }

    onActiveChanged: {
        pin = "";
        if (active)
            list.reset();
        scan(active);
    }
    onOnChanged: scan(active && on)

    Timer {
        id: restart
        interval: 300
        onTriggered: if (bt.active) bt.scan(true)
    }

    NetList {
        id: list
        width: parent.width
        ms: bt.ms
        values: bt.connectedDevs.concat(bt.pairedDevs, bt.nearbyDevs)
        firstOther: bt.connectedDevs.length + bt.pairedDevs.length
        keyOf: d => d.address
        emptyIcon: bt.on ? "bluetooth" : "bluetooth-off"
        emptyTitle: bt.on ? "Searching" : "Off"
        emptyBusy: bt.on

        delegate: Item {
            id: row

            required property var modelData
            required property int index
            readonly property var d: modelData
            readonly property bool alive: d !== null && d !== undefined
            readonly property bool working: alive && (d.pairing || d.state === BluetoothDeviceState.Connecting || d.state === BluetoothDeviceState.Disconnecting || bt.mine(d))

            y: list.rowY(index)
            width: list.width
            height: 40
            opacity: list.rowOpacity(index)
            Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

            Shake {
                id: shake
                target: row
            }

            Connections {
                target: BluetoothService
                function onErrorChanged() {
                    if (BluetoothService.error !== "" && row.alive && BluetoothService.address === row.d.address)
                        shake.start();
                }
            }

            ListRow {
                anchors.fill: parent
                size: "compact"
                icon: bt.iconFor(row.d)
                title: row.alive ? row.d.name || row.d.deviceName || row.d.address : ""
                trailIcon: row.alive && row.d.connected && !row.working ? "check" : ""
                busy: row.working && !(bt.mine(row.d) && bt.code() !== "")
                meta: {
                    if (!row.alive)
                        return "";
                    if (bt.mine(row.d)) {
                        if (BluetoothService.promptInput && BluetoothService.prompt !== "")
                            return bt.pin;
                        return bt.code();
                    }
                    return row.d.batteryAvailable ? Math.round(row.d.battery * 100) + "%" : "";
                }
                onClicked: {
                    list.select(row.index);
                    bt.activate(row.d);
                }
            }
        }
    }
}
