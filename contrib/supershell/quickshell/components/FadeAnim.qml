import QtQuick
import "../theme"

// Quick content fade inside a morphing surface: `Behavior on opacity { FadeAnim {} }`.
NumberAnimation {
    duration: Theme.motionFast
    easing.type: Easing.OutCubic
}
