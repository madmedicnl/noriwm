pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Design tokens (Doop canvas "super overlay", docs/super-overlay-design.md).
// Default palette is a fixed dark monochrome; when a wallpaper palette exists
// (~/.local/state/supershell-theme/colors.json, written on every wallpaper
// change) the ground/ink/accent follow the wallpaper and the glass tokens are
// derived from them.
Singleton {
    id: root

    property var palette: ({})

    readonly property string palettePath: (Quickshell.env("XDG_STATE_HOME")
        || Quickshell.env("HOME") + "/.local/state") + "/supershell-theme/colors.json"

    FileView {
        id: paletteFile

        path: root.palettePath
        preload: true
        printErrors: false
        watchChanges: true

        onFileChanged: reload()
        onLoadFailed: root.palette = ({})
        onTextChanged: {
            const raw = text().trim();
            if (raw.length === 0) {
                root.palette = ({});
                return;
            }
            try {
                const parsed = JSON.parse(raw);
                if (parsed && typeof parsed.ground === "string"
                        && typeof parsed.ink === "string"
                        && typeof parsed.accent === "string")
                    root.palette = parsed;
            } catch (error) {}
        }
    }

    function withAlpha(baseColor, opacity) {
        return Qt.rgba(baseColor.r, baseColor.g, baseColor.b, opacity);
    }

    function mix(a, b, t) {
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, a.a + (b.a - a.a) * t);
    }

    // ─── palette ─────────────────────────────────────────────────────

    readonly property color ground: root.palette.ground || "#0B0D10"
    readonly property color ink: root.palette.ink || "#F5F5F7"
    readonly property color accent: root.palette.accent || "#F5F5F7"
    readonly property color danger: root.palette.danger || "#FF453A"

    readonly property color inkMuted: withAlpha(ink, 0.62)
    readonly property color inkFaint: withAlpha(ink, 0.36)
    readonly property color glassRaised: withAlpha(ink, 0.10)   // rows, chips, selected row
    readonly property color line: withAlpha(ink, 0.10)          // 1px hairline
    readonly property color lineStrong: withAlpha(ink, 0.18)
    readonly property color activeFill: accent                       // active fill
    readonly property color onActive: ground
    readonly property color tile: withAlpha(mix(ground, ink, 0.04), 0.78)  // glass tile fill
    readonly property color toggleOff: withAlpha(ink, 0.14)
    readonly property color highlight: withAlpha(ink, 0.08)     // inner top highlight
    readonly property color dash: withAlpha(ink, 0.22)          // dropzone outline
    readonly property color field: Qt.rgba(0, 0, 0, 0.28)       // input fill
    readonly property color shadow: Qt.rgba(0, 0, 0, 0.32)      // tiles: 0 18 48
    readonly property color shadowSmall: Qt.rgba(0, 0, 0, 0.30) // circles/pills: 0 12 32

    // Opaque chips (toast icon, toast buttons).
    readonly property color raised: mix(ground, ink, 0.10)
    readonly property color raisedHover: mix(ground, ink, 0.17)

    // ─── shape ───────────────────────────────────────────────────────

    readonly property int radiusSm: 10       // buttons
    readonly property int radiusPanel: 32    // launcher results, wifi / bt card
    readonly property int radiusWidget: 40   // every glass tile
    readonly property int radiusFull: 999

    // ─── type ────────────────────────────────────────────────────────

    readonly property string sans: "Inter"
    readonly property string mono: "Geist Mono"

    readonly property int textXs: 12
    readonly property int textSm: 13
    readonly property int textBase: 15
    readonly property int textLg: 18

    // ─── motion ──────────────────────────────────────────────────────
    // Helpers: components/Anim.qml, ColorAnim.qml, SizeAnim.qml, FadeAnim.qml.

    readonly property int motionFast: 120    // content fades inside a morphing surface
    readonly property int motionBase: 220    // enter, morphs, color
    readonly property int motionSlow: 260    // large surfaces
    readonly property int motionExit: 160    // leave; ease-in
    readonly property int motionEnter: Easing.OutCubic
    readonly property int motionLeave: Easing.InCubic
    readonly property int motionMorph: Easing.OutExpo
    readonly property int motionSpring: Easing.OutBack
    readonly property real motionOvershoot: 1.2

    // Latch morphs (storyboard a-lurSf2D2): 300ms on cubic-bezier(.2,.9,.25,1),
    // exit = reverse in 200ms ease-in.
    readonly property int latchIn: 300
    readonly property int latchOut: 200
    readonly property var latchCurve: [0.2, 0.9, 0.25, 1, 1, 1]   // Easing.BezierSpline

    // ─── overlay geometry (1920×1080 design px) ──────────────────────

    readonly property int overlayWidth: 600
    // The whole Super overlay is drawn at 50% and pinned top-centre.
    readonly property real overlayScale: 0.5
    readonly property int overlayTopPx: 24
    readonly property int col: 90
    readonly property int gap: 12

    // ─── popups ──────────────────────────────────────────────────────

    readonly property int edgeMargin: 10     // toasts off the screen edge

    readonly property int toastTimeout: 5000
    readonly property int toastWidth: 360
    readonly property int toastMaxVisible: 3
}
