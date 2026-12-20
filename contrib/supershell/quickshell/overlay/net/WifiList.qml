pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Networking
import "../../theme"
import "../../components"

// Wifi latch list: connected → known → separator → others. Unknown secured
// network + Enter opens an inline password group (keys typed via handleKey).
Item {
    id: wifi

    property bool active: false
    property real ms: 300

    implicitHeight: list.implicitHeight

    readonly property var device: {
        for (const d of Networking.devices.values)
            if (d && d.type === DeviceType.Wifi)
                return d;
        return null;
    }
    readonly property bool on: device !== null && Networking.wifiEnabled

    function sig(n) {
        return n.signalStrength > 1 ? n.signalStrength / 100 : n.signalStrength;
    }
    function bySignal(a, b) {
        return wifi.sig(b) - wifi.sig(a);
    }

    readonly property var nets: on ? device.networks.values.filter(n => n && n.name.length > 0) : []
    readonly property var connectedNets: nets.filter(n => n.connected)
    readonly property var knownNets: nets.filter(n => !n.connected && n.known).sort(bySignal)
    readonly property var otherNets: nets.filter(n => !n.connected && !n.known).sort(bySignal)

    property var asking: null       // network with the password field open
    property string psk: ""
    property var pending: null      // network we asked to connect
    property bool failFlash: false

    function strength(n) {
        const s = sig(n);
        return s > 0.75 ? "wifi" : s > 0.5 ? "wifi-high" : s > 0.25 ? "wifi-low" : "wifi-zero";
    }

    function isOpen(n) {
        return n.security === WifiSecurityType.Open || n.security === WifiSecurityType.Owe;
    }

    function activate(n) {
        if (!n)
            return;
        if (asking && asking !== n)
            cancelAsk();
        if (n.connected) {
            n.disconnect();
        } else if (n.stateChanging) {
            return;
        } else if (n.known || isOpen(n)) {
            pending = n;
            n.connect();
        } else if (asking !== n) {
            psk = "";
            failFlash = false;
            asking = n;
        }
    }

    function submit() {
        if (!asking || psk.length === 0 || asking.stateChanging)
            return;
        failFlash = false;
        pending = asking;
        asking.connectWithPsk(psk);
    }

    function cancelAsk() {
        asking = null;
        psk = "";
        failFlash = false;
    }

    function rescan() {
        if (!device)
            return;
        const d = device;
        d.scannerEnabled = false;
        Qt.callLater(() => d.scannerEnabled = true);
    }

    function flash() {
        failFlash = true;
        flashTimer.restart();
    }

    function handleKey(e) {
        const k = e.key;
        if (asking) {
            if (k === Qt.Key_Escape)
                cancelAsk();
            else if (k === Qt.Key_Return || k === Qt.Key_Enter)
                submit();
            else if (k === Qt.Key_Backspace)
                psk = psk.slice(0, -1);
            else if (e.text.length === 1 && e.text.charCodeAt(0) >= 32 && e.text.charCodeAt(0) !== 127 && !(e.modifiers & (Qt.ControlModifier | Qt.AltModifier)))
                psk += e.text;
            return true;
        }
        if (e.modifiers & (Qt.ControlModifier | Qt.AltModifier))
            return false;
        if (k === Qt.Key_J || k === Qt.Key_Down) {
            list.move(1);
        } else if (k === Qt.Key_K || k === Qt.Key_Up) {
            list.move(-1);
        } else if (k === Qt.Key_Return || k === Qt.Key_Enter) {
            activate(list.currentValue);
        } else if (k === Qt.Key_Space) {
            if (device)
                Networking.wifiEnabled = !Networking.wifiEnabled;
        } else if (k === Qt.Key_D) {
            const n = list.currentValue;
            if (list.ddPressed() && n && (n.known || n.connected))
                n.forget();
        } else if (k === Qt.Key_R) {
            rescan();
        } else {
            return false;
        }
        return true;
    }

    onActiveChanged: {
        cancelAsk();
        pending = null;
        if (active)
            list.reset();
        if (device && Networking.wifiEnabled)
            device.scannerEnabled = active;
    }

    Timer {
        id: flashTimer
        interval: 1000
        onTriggered: wifi.failFlash = false
    }

    NetList {
        id: list
        width: parent.width
        ms: wifi.ms
        values: wifi.connectedNets.concat(wifi.knownNets, wifi.otherNets)
        firstOther: wifi.connectedNets.length + wifi.knownNets.length
        extra: wifi.asking !== null && list.currentValue === wifi.asking ? 42 : 0
        keyOf: n => n.name
        emptyIcon: wifi.on ? "wifi" : "wifi-off"
        emptyTitle: wifi.on ? "Searching" : "Off"
        emptyBusy: wifi.on

        delegate: Item {
            id: row

            required property var modelData
            required property int index
            readonly property var n: modelData
            readonly property bool asking: wifi.asking === n

            y: list.rowY(index)
            width: list.width
            height: 40 + (asking ? 42 : 0)
            opacity: list.rowOpacity(index)
            Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

            Shake {
                id: shake
                target: row
            }

            Connections {
                target: row.n
                function onConnectionFailed(reason) {
                    if (wifi.pending === row.n)
                        wifi.pending = null;
                    shake.start();
                    if (row.asking)
                        wifi.flash();
                }
                function onConnectedChanged() {
                    if (!row.n.connected)
                        return;
                    if (wifi.pending === row.n)
                        wifi.pending = null;
                    if (row.asking)
                        wifi.cancelAsk();
                }
            }

            ListRow {
                width: parent.width
                height: 40
                size: "compact"
                icon: wifi.strength(row.n)
                title: row.n.name
                trailIcon: row.n.connected ? "check" : ""
                busy: row.n.stateChanging || (wifi.pending === row.n && !row.n.connected)
                onClicked: {
                    list.select(row.index);
                    wifi.activate(row.n);
                }
            }

            Rectangle {
                id: field
                x: 36
                y: 42
                width: parent.width - 42
                height: 34
                radius: height / 2
                visible: opacity > 0
                opacity: row.asking ? 1 : 0
                color: Theme.field
                border.width: 1
                border.color: wifi.failFlash ? Theme.danger : Theme.lineStrong
                Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                Behavior on border.color { ColorAnimation { duration: 200; easing.type: Easing.OutCubic } }

                Row {
                    x: 14
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "•".repeat(Math.min(wifi.psk.length, 28))
                        visible: wifi.psk.length > 0
                        font.family: Theme.sans
                        font.pixelSize: Theme.textSm
                        font.letterSpacing: Theme.textSm * 0.2
                        color: Theme.ink
                    }

                    Rectangle {
                        id: caret
                        anchors.verticalCenter: parent.verticalCenter
                        width: 2
                        height: 16
                        radius: 1
                        color: Theme.ink
                        Timer {
                            running: row.asking
                            interval: 530
                            repeat: true
                            onTriggered: caret.opacity = caret.opacity > 0 ? 0 : 1
                            onRunningChanged: caret.opacity = 1
                        }
                    }
                }
            }
        }
    }
}
