import QtQuick
import "../theme"

// Springy size morph (small overshoot). Width/height only.
NumberAnimation {
    duration: Theme.motionSlow
    easing.type: Theme.motionSpring
    easing.overshoot: Theme.motionOvershoot
}
