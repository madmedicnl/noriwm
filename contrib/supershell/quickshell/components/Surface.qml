import QtQuick
import QtQuick.Effects
import "../theme"

// Panel surface: solid, 1px hairline, soft shadow. Leave ~24px of transparent
// room around it in the window for the shadow.
Item {
    id: surface

    default property alias content: body.data
    property alias color: body.color
    property alias radius: body.radius
    property alias borderColor: body.border.color
    property bool shadow: true

    Rectangle {
        id: body
        anchors.fill: parent
        radius: Theme.radiusPanel
        color: Theme.ground
        border.width: 1
        border.color: Theme.line
        layer.enabled: surface.shadow
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Theme.shadow
            shadowBlur: 1.0
            shadowVerticalOffset: 8
            blurMax: 32
        }
    }
}
