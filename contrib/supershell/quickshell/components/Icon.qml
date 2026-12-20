import QtQuick
import "../theme"
import "icons/lucide.js" as Lucide

// Lucide / tabler line icon, tinted with `color`. Names come from icons/icons.txt
// (add one there and run gen-icons.sh).
Item {
    id: icon

    property string name: ""
    property color color: Theme.ink
    property int size: 16
    property real strokeWidth: 2

    implicitWidth: size
    implicitHeight: size

    Behavior on color { ColorAnim {} }

    Image {
        anchors.fill: parent
        sourceSize.width: icon.size * 2
        sourceSize.height: icon.size * 2
        smooth: true
        mipmap: true
        cache: false
        asynchronous: false
        source: {
            const body = Lucide.icons[icon.name];
            if (!body)
                return "";
            const c = icon.color;
            const rgb = "rgb(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + "," + Math.round(c.b * 255) + ")";
            const svg = '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="' + rgb
                + '" stroke-opacity="' + c.a + '" stroke-width="' + icon.strokeWidth + '" stroke-linecap="round" stroke-linejoin="round">' + body + '</svg>';
            return "data:image/svg+xml;utf8," + encodeURIComponent(svg);
        }
    }
}
