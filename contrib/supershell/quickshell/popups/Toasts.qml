pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import "../components"
import "../theme"
import "../services"

// Toasts: 360w cards, bottom-left, newest on top (max 3). Slide in 12px +
// fade; the rest glide when one leaves.
PanelWindow {
    id: root

    readonly property int gap: 8
    readonly property int shadowRoom: 32

    // Not list.count alone: ListView only updates count after a polish, which
    // never happens while the window is hidden.
    visible: Notifications.popups.length > 0 || list.count > 0
    color: "transparent"
    anchors { top: true; bottom: true; left: true }
    implicitWidth: Theme.edgeMargin + Theme.toastWidth + shadowRoom
    exclusionMode: ExclusionMode.Ignore
    mask: Region { item: list }

    WlrLayershell.namespace: "quickshell-toasts"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    ListView {
        id: list

        x: Theme.edgeMargin
        width: Theme.toastWidth
        height: Math.min(contentHeight, root.height - Theme.edgeMargin * 2)
        y: root.height - Theme.edgeMargin - height
        interactive: false
        spacing: root.gap
        // index 0 = oldest, drawn at the bottom → newest ends up on top.
        verticalLayoutDirection: ListView.BottomToTop

        model: ScriptModel {
            values: Notifications.popups
        }

        delegate: Toast {}

        add: Transition {
            ParallelAnimation {
                Anim { property: "opacity"; from: 0; to: 1; duration: 180 }
                Anim { property: "x"; from: -12; to: 0; duration: 180 }
            }
        }
        remove: Transition {
            ParallelAnimation {
                Anim { property: "opacity"; to: 0; duration: Theme.motionExit; easing.type: Theme.motionLeave }
                Anim { property: "x"; to: -12; duration: Theme.motionExit; easing.type: Theme.motionLeave }
            }
        }
        displaced: Transition {
            Anim { properties: "y"; duration: Theme.motionBase; easing.type: Theme.motionMorph }
        }
    }

    component Toast: Item {
        id: toast

        required property var modelData
        required property int index

        readonly property var n: modelData
        readonly property bool urgent: n && n.urgency === NotificationUrgency.Critical
        readonly property bool hovered: hover.hovered
        readonly property var actions: n ? n.actions.filter(a => a.identifier !== "default") : []
        readonly property var defaultAction: Notifications.defaultAction(n)
        // 0 = newest. Older ones fade back.
        readonly property int depth: list.count - 1 - index
        readonly property string image: n && n.image && n.image.length > 0 ? n.image : ""

        width: Theme.toastWidth
        height: content.implicitHeight + 28
        // Older ones fade back, unless hovered.
        opacity: depth === 0 || hovered ? 1 : (depth === 1 ? 0.75 : 0.5)
        Behavior on opacity { Anim { duration: Theme.motionBase } }

        // Hover holds the clock; leaving restarts it. Critical never expires.
        Timer {
            interval: Math.max(1200, Notifications.timeoutOf(toast.n))
            running: !toast.hovered && Notifications.timeoutOf(toast.n) > 0
            onTriggered: Notifications.hidePopup(toast.n)
        }

        HoverHandler { id: hover }

        Surface {
            anchors.fill: parent
            borderColor: toast.urgent ? Theme.ink : Theme.line
        }

        // Click runs the default action (or just hides); right-click dismisses.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: toast.defaultAction ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton)
                    Notifications.dismiss(toast.n);
                else if (toast.defaultAction)
                    Notifications.invoke(toast.n, toast.defaultAction);
                else
                    Notifications.hidePopup(toast.n);
            }
        }

        Rectangle {
            x: 14
            y: 14
            width: 32
            height: 32
            radius: 10
            color: Theme.raised

            Icon {
                anchors.centerIn: parent
                visible: img.status !== Image.Ready
                size: 16
                name: Notifications.iconFor(toast.n)
            }

            Image {
                id: img
                anchors.fill: parent
                anchors.margins: 4
                source: toast.image
                visible: status === Image.Ready
                asynchronous: true
                fillMode: Image.PreserveAspectFit
                sourceSize.width: 64
                sourceSize.height: 64
            }
        }

        Column {
            id: content

            x: 58
            y: 14
            width: parent.width - 58 - 14
            spacing: 2

            Item {
                width: parent.width
                height: 14

                Text {
                    anchors.left: parent.left
                    anchors.right: timeText.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: Notifications.appLabel(toast.n)
                    font.family: Theme.sans
                    font.pixelSize: Theme.textXs
                    color: Theme.inkMuted
                    elide: Text.ElideRight
                }

                Text {
                    id: timeText
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: "now"
                    font.family: Theme.sans
                    font.pixelSize: Theme.textXs
                    color: Theme.inkMuted
                }
            }

            Text {
                width: parent.width
                text: Notifications.summaryOf(toast.n)
                textFormat: Text.PlainText
                font.family: Theme.sans
                font.pixelSize: Theme.textSm
                font.weight: Font.Medium
                color: Theme.ink
                wrapMode: Text.Wrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                text: Notifications.bodyOf(toast.n)
                visible: text !== ""
                textFormat: Text.PlainText
                font.family: Theme.sans
                font.pixelSize: Theme.textXs
                lineHeight: 1.3
                color: Theme.inkMuted
                wrapMode: Text.Wrap
                maximumLineCount: 3
                elide: Text.ElideRight
            }

            Row {
                id: actionRow

                readonly property real btnW: (width - spacing * (toast.actions.length - 1)) / Math.max(1, toast.actions.length)

                width: parent.width
                visible: toast.actions.length > 0
                topPadding: 8
                spacing: 6

                Repeater {
                    model: toast.actions
                    delegate: Button {
                        required property var modelData
                        required property int index
                        width: actionRow.btnW
                        label: modelData.text
                        tone: index === 0 ? "primary" : "ghost"
                        onClicked: Notifications.invoke(toast.n, modelData)
                    }
                }
            }
        }
    }
}
