pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import "../../theme"
import "../../components"

// Shared compact list for the wifi / bt latch: rows of 40, an optional 1px
// separator (margin 4 12) before `firstOther`, a sliding selection highlight
// and an `extra` height under the current row (wifi password group).
// Delegates (set via `delegate`) position themselves with `y: rowY(index)`.
Item {
    id: list

    property var values: []
    property int firstOther: -1
    property int extra: 0
    property real ms: 300            // morph clock (row stagger)
    property var keyOf: o => o
    property alias delegate: rep.delegate
    property string emptyIcon: ""
    property string emptyTitle: ""
    property bool emptyBusy: false
    property real maxHeight: 420

    property int current: 0
    property var _key: null

    readonly property int rowH: 40
    readonly property int sepH: 9
    readonly property bool hasSep: firstOther > 0 && firstOther < values.length
    readonly property var currentValue: current >= 0 && current < values.length ? values[current] : null
    readonly property real fullHeight: values.length === 0 ? rowH : values.length * rowH + (hasSep ? sepH : 0) + extra

    implicitHeight: Math.min(fullHeight, maxHeight)

    function rowY(i) {
        return i * rowH + (hasSep && i >= firstOther ? sepH : 0) + (extra > 0 && i > current ? extra : 0);
    }

    // Rows fade in 120–300ms of the morph, 18ms stagger.
    function rowOpacity(i) {
        return Math.max(0, Math.min(1, (ms - 120 - 18 * Math.min(i, 8)) / 120));
    }

    function select(i) {
        current = Math.max(0, Math.min(values.length - 1, i));
        _key = currentValue ? keyOf(currentValue) : null;
        ensureVisible();
    }

    function move(d) {
        if (values.length > 0)
            select(current + d);
    }

    function reset() {
        select(0);
        flick.contentY = 0;
    }

    function ensureVisible() {
        const y = rowY(current), h = rowH + extra;
        if (y < flick.contentY)
            flick.contentY = y;
        else if (y + h > flick.contentY + flick.height)
            flick.contentY = y + h - flick.height;
    }

    // Two `d` within 500ms.
    function ddPressed() {
        if (ddTimer.running) {
            ddTimer.stop();
            return true;
        }
        ddTimer.restart();
        return false;
    }

    Timer {
        id: ddTimer
        interval: 500
    }

    onValuesChanged: {
        let i = -1;
        if (_key !== null)
            for (let k = 0; k < values.length; k++)
                if (keyOf(values[k]) === _key) {
                    i = k;
                    break;
                }
        current = i >= 0 ? i : Math.max(0, Math.min(values.length - 1, current));
        _key = currentValue ? keyOf(currentValue) : null;
    }
    onExtraChanged: Qt.callLater(ensureVisible)

    Flickable {
        id: flick
        anchors.fill: parent
        contentWidth: width
        contentHeight: list.fullHeight
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        clip: contentHeight > height
        Behavior on contentY { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

        Rectangle {
            id: highlight
            visible: list.values.length > 0
            width: list.width
            y: list.rowY(list.current)
            height: list.rowH + list.extra
            radius: list.rowH / 2
            color: Theme.glassRaised
            opacity: list.rowOpacity(list.current)
            Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Behavior on height { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        }

        Rectangle {
            visible: list.hasSep
            x: 12
            width: list.width - 24
            y: list.rowY(list.firstOther) - list.sepH + 4
            height: 1
            color: Theme.line
            opacity: list.rowOpacity(list.firstOther)
            Behavior on y { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
        }

        ListRow {
            visible: list.values.length === 0
            width: list.width
            height: list.rowH
            size: "compact"
            dim: true
            icon: list.emptyIcon
            busy: list.emptyBusy
            title: list.emptyTitle
            opacity: list.rowOpacity(0)
        }

        Repeater {
            id: rep
            model: ScriptModel {
                values: list.values
            }
        }
    }
}
