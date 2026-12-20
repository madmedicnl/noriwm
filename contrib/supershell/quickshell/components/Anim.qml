import QtQuick
import "../theme"

// Default ease-out move/morph: `Behavior on x { Anim {} }`.
NumberAnimation {
    duration: Theme.motionBase
    easing.type: Theme.motionEnter
}
