import QtQuick
import Quickshell
import "../theme"

// 192×192 clock tile: 60 second ticks on a squircle (n=4) + date + 12h time.
// Scales with `size`; `glass: false` draws bare ticks + time (lockscreen).
Item {
    id: root

    property real size: 192
    property bool glass: true
    property bool showSeconds: true
    property real dateOpacity: 1   // lock fades it (it shows its own date line)
    property bool showDate: true   // overlay hides it; date is printed below the overlay

    readonly property real k: size / 192
    readonly property date now: clock.date
    readonly property int second: now.getSeconds()

    implicitWidth: size
    implicitHeight: size

    SystemClock {
        id: clock
        precision: root.showSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    GlassTile {
        anchors.fill: parent
        visible: root.glass
        radius: Theme.radiusWidget * root.k
    }

    // 60 ticks spaced by equal arc length along the squircle (n=4), each
    // drawn along the curve's normal, so the corners don't bunch them up.
    // Unit geometry (r=1) precomputed once; scaled at paint time.
    readonly property var tickGeom: {
        const n = 4, steps = 2400, pts = [], len = [0];
        const at = t => {
            const s = Math.sin(t), c = Math.cos(t);
            return [Math.sign(s) * Math.pow(Math.abs(s), 2 / n), -Math.sign(c) * Math.pow(Math.abs(c), 2 / n)];
        };
        for (let i = 0; i <= steps; i++) {
            pts.push(at(i / steps * 2 * Math.PI));
            if (i > 0)
                len.push(len[i - 1] + Math.hypot(pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1]));
        }
        const total = len[steps], out = [];
        let j = 0;
        for (let i = 0; i < 60; i++) {
            const want = total * i / 60;
            while (j < steps && len[j + 1] < want)
                j++;
            const f = (want - len[j]) / Math.max(1e-9, len[j + 1] - len[j]);
            const x = pts[j][0] + (pts[j + 1][0] - pts[j][0]) * f;
            const y = pts[j][1] + (pts[j + 1][1] - pts[j][1]) * f;
            // outward normal of |x|^n + |y|^n = 1
            let nx = Math.sign(x) * Math.pow(Math.abs(x), n - 1), ny = Math.sign(y) * Math.pow(Math.abs(y), n - 1);
            const m = Math.hypot(nx, ny) || 1;
            out.push([x, y, nx / m, ny / m]);
        }
        return out;
    }

    Canvas {
        id: ticks
        anchors.fill: parent
        visible: root.showSeconds
        antialiasing: true
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const k = root.k, c = 96 * k, R = 80 * k, L = 8 * k, lit = root.second;
            ctx.lineWidth = 2.5 * k;
            ctx.lineCap = "round";
            for (const on of [false, true]) {
                ctx.strokeStyle = Qt.rgba(Theme.ink.r, Theme.ink.g, Theme.ink.b, on ? 1 : 0.22);
                ctx.beginPath();
                for (let i = 0; i < 60; i++) {
                    if ((i <= lit) !== on)
                        continue;
                    const g = root.tickGeom[i], ox = c + g[0] * R, oy = c + g[1] * R;
                    ctx.moveTo(ox, oy);
                    ctx.lineTo(ox - g[2] * L, oy - g[3] * L);
                }
                ctx.stroke();
            }
        }
        Connections {
            target: root
            function onSecondChanged() { ticks.requestPaint(); }
            function onSizeChanged() { ticks.requestPaint(); }
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: 2 * root.k

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.showDate
            text: Qt.formatDateTime(root.now, "ddd d MMM").toUpperCase()
            opacity: root.dateOpacity
            font.family: Theme.sans
            font.pixelSize: 11 * root.k
            font.weight: Font.DemiBold
            font.letterSpacing: 1 * root.k
            color: Theme.inkMuted
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: (root.now.getHours() % 12 || 12) + ":" + String(root.now.getMinutes()).padStart(2, "0")
            font.family: Theme.sans
            // 56px; shrinks only when a wide time ("11:04") would hit the ticks
            width: 128 * root.k
            horizontalAlignment: Text.AlignHCenter
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 36 * root.k
            font.pixelSize: 56 * root.k
            font.weight: Font.Bold
            font.letterSpacing: -2 * root.k
            font.features: { "tnum": 1 }
            lineHeight: 1
            color: Theme.ink
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.now.getHours() < 12 ? "AM" : "PM"
            font.family: Theme.sans
            font.pixelSize: 12 * root.k
            font.weight: Font.DemiBold
            font.letterSpacing: 1 * root.k
            color: Theme.inkMuted
        }
    }
}
