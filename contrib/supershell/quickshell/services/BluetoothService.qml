pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth

// Bluetooth device lists + pair / connect / disconnect / forget through
// scripts/bluetooth-action.py (a bluetoothctl agent; JSON lines back).
// `prompt` / `displayCode` carry a pairing question or code to the UI.
Singleton {
    id: service

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool ready: adapter !== null && adapter.enabled
    readonly property bool busy: worker.running
    property string address: ""
    property string deviceName: ""
    property string error: ""
    property string prompt: ""
    property bool promptInput: false
    property string displayCode: ""
    property bool cancelling: false

    onReadyChanged: if (!ready && busy) cancel()

    // Trusted entries remain reachable even if an earlier pairing failed.
    function saved(device) {
        return device && (device.paired || device.bonded || device.trusted || device.connected);
    }

    readonly property var devices: adapter ? adapter.devices.values.filter(d => d).slice().sort((a, b) =>
        a.connected !== b.connected ? (a.connected ? -1 : 1) :
        (a.name || a.address).localeCompare(b.name || b.address)) : []
    readonly property var savedDevices: devices.filter(d => saved(d))
    readonly property var nearbyDevices: devices.filter(d => !saved(d))

    function act(device, action) {
        if (!device || busy || !ready) return;
        address = device.address;
        deviceName = device.name || device.deviceName || address;
        error = "";
        prompt = "";
        displayCode = "";
        cancelling = false;
        if (action === "pair") adapter.pairable = true;
        worker.command = ["python3", Quickshell.shellPath("scripts/bluetooth-action.py"), action, address];
        worker.running = true;
    }

    function connectDevice(device) {
        act(device, device.paired || device.bonded ? "connect" : "pair");
    }

    function reply(value) {
        worker.write(JSON.stringify({reply: value}) + "\n");
        prompt = "";
    }

    function cancel() {
        const device = devices.find(d => d.address === address);
        if (device && device.pairing) device.cancelPair();
        cancelling = true;
        worker.running = false;
        prompt = "";
        displayCode = "";
        error = "";
    }

    Process {
        id: worker
        stdinEnabled: true
        stdout: SplitParser {
            onRead: line => {
                if (service.cancelling) return;
                let event;
                try { event = JSON.parse(line); } catch (_) { return; }
                if (event.kind === "prompt") { service.prompt = event.text; service.promptInput = event.input; }
                else if (event.kind === "display") service.displayCode = event.text;
                else if (event.kind === "error") { service.error = event.text; console.warn("Bluetooth:", service.deviceName, event.text); }
            }
        }
        onExited: (code, exitStatus) => {
            service.prompt = "";
            service.displayCode = "";
            if (code !== 0 && !service.cancelling && !service.error) service.error = "Bluetooth action failed. Please retry.";
        }
    }
}
