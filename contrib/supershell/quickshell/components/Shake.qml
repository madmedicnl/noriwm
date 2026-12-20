import QtQuick

// Error shake: ±8px ×3, ~300ms. Appends its own Translate to `target.transform`
// (layout x untouched). Usage: `Shake { id: shake; target: field }` → shake.start().
QtObject {
    id: root

    property Item target
    readonly property bool running: anim.running

    property Translate offset: Translate {}

    property SequentialAnimation anim: SequentialAnimation {
        NumberAnimation { target: root.offset; property: "x"; to: -8; duration: 40; easing.type: Easing.OutQuad }
        NumberAnimation { target: root.offset; property: "x"; to: 8; duration: 50; easing.type: Easing.InOutQuad }
        NumberAnimation { target: root.offset; property: "x"; to: -8; duration: 50; easing.type: Easing.InOutQuad }
        NumberAnimation { target: root.offset; property: "x"; to: 8; duration: 50; easing.type: Easing.InOutQuad }
        NumberAnimation { target: root.offset; property: "x"; to: -8; duration: 50; easing.type: Easing.InOutQuad }
        NumberAnimation { target: root.offset; property: "x"; to: 0; duration: 60; easing.type: Easing.OutQuad }
    }

    function start() {
        if (!target)
            return;
        const list = [];
        let found = false;
        for (let i = 0; i < target.transform.length; i++) {
            list.push(target.transform[i]);
            if (target.transform[i] === offset)
                found = true;
        }
        if (!found) {
            list.push(offset);
            target.transform = list;
        }
        anim.restart();
    }
}
