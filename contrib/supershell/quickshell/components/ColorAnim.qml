import QtQuick
import "../theme"

// Color transitions: `Behavior on color { ColorAnim {} }`.
ColorAnimation {
    duration: Theme.motionBase
    easing.type: Theme.motionEnter
}
