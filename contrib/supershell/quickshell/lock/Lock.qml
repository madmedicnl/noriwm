pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pam

// Session lock state + PAM. The face (LockFace.qml) only draws it.
//
//   waiting    typing accepted; the 4th char (or Enter) submits
//   checking   PAM has the buffer
//   failed     wrong PIN; the face shakes, then calls recover()
//   won        success; the face fades out, then calls release()
Singleton {
    id: root

    // Bound to the WlSessionLock in LockScreen.qml.
    property bool locked: false

    // Set by hypridle around dpms off/on (shell.qml `lock display`).
    property bool displayOff: false

    property string state: "waiting"

    // Held only until PAM answers; cleared in every branch.
    property string buffer: ""

    readonly property int pinLength: 4

    function lock() {
        if (root.locked)
            return;
        root.reset();
        root.locked = true;
    }

    function reset() {
        root.buffer = "";
        root.state = "waiting";
    }

    function release() {
        root.buffer = "";
        root.locked = false;
    }

    function submit() {
        if (root.state !== "waiting" || root.buffer.length === 0)
            return;

        root.ignoringPam = false;
        root.state = "checking";

        if (!pam.start()) {
            root.buffer = "";
            root.state = "failed";
        }
    }

    function recover() {
        if (root.state === "failed")
            root.state = "waiting";
    }

    // Busy states can get stuck across suspend (PAM never answers, or the
    // face's animation never finishes), so each gets a deadline.
    Timer {
        running: root.locked && (root.state === "checking" || root.state === "failed")
        interval: root.state === "failed" ? 4000 : 25000

        onTriggered: {
            if (root.state === "failed") {
                root.recover();
                return;
            }
            root.ignoringPam = true;
            if (pam.active)
                pam.abort();
            root.buffer = "";
            root.state = "waiting";
        }
    }

    property bool ignoringPam: false

    PamContext {
        id: pam

        // Only pam_authenticate is called.
        config: "login"

        onPamMessage: {
            if (pam.responseRequired)
                pam.respond(root.buffer);
        }

        onCompleted: result => {
            if (root.ignoringPam)
                return;
            root.buffer = "";
            root.state = result === PamResult.Success ? "won" : "failed";
        }

        onError: error => {
            if (root.ignoringPam)
                return;
            root.buffer = "";
            console.log("lock: pam error " + PamError.toString(error));
            root.state = "failed";
        }
    }
}
