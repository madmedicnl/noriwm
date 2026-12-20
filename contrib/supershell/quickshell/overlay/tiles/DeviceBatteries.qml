pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.UPower
import "../../services"

// Peripheral batteries (AirPods, mice, controllers…): one BatteryPill per
// UPower device that isn't the laptop battery / a charger. Bluetooth devices
// show up here via BlueZ's Battery1 (needs bluetooth Experimental = true).
Row {
    id: row
    spacing: 12

    function iconFor(t) {
        switch (t) {
        case UPowerDeviceType.Headset:
        case UPowerDeviceType.Headphones:
        case UPowerDeviceType.OtherAudio:
            return "headphones";
        case UPowerDeviceType.Speakers:
            return "speaker";
        case UPowerDeviceType.Mouse:
        case UPowerDeviceType.Touchpad:
            return "mouse";
        case UPowerDeviceType.Keyboard:
            return "keyboard";
        case UPowerDeviceType.GamingInput:
            return "gamepad-2";
        case UPowerDeviceType.Phone:
            return "smartphone";
        case UPowerDeviceType.Tablet:
            return "tablet";
        case UPowerDeviceType.Wearable:
            return "watch";
        case UPowerDeviceType.Pen:
            return "pen-tool";
        default:
            return "bluetooth";
        }
    }

    // AirPods via librepods (they don't report to UPower)
    AirPodsPill {
        height: 48
    }

    Repeater {
        model: UPower.devices.values.filter(d => d && !d.isLaptopBattery && d.type !== UPowerDeviceType.LinePower && d.percentage > 0)
        BatteryPill {
            required property var modelData
            device: modelData
            icon: row.iconFor(modelData.type)
            height: 48
        }
    }
}
