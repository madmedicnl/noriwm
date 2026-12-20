pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Wallpapers in ~/Pictures/Walls: discovery, cached previews, which one is
// live, and swapping it (scripts/set-wallpaper.sh persists the choice).
Singleton {
    id: root

    readonly property string directory: Quickshell.env("SUPERSHELL_WALLPAPER_DIR") || (Quickshell.env("HOME") + "/Pictures/Walls")
    readonly property string script: Quickshell.shellDir + "/scripts/set-wallpaper.sh"

    // Absolute paths, name-sorted, as found by the scan below.
    property var files: []
    property var previews: ({})
    // Persisted desktop choice and the path currently shown (which can be a
    // live preview while the wallpaper wheel is open).
    property string displayed: ""
    property bool previewing: false
    property bool paused: false

    // Played rather than shown: by MediaPlayer on the desktop background layer
    // and on the lock screen. GIFs stay images.
    function isVideo(path) {
        return /\.(mp4|webm|mkv|mov)$/i.test(path || "");
    }

    function url(path) {
        return "file://" + path.split("/").map(part => encodeURIComponent(part)).join("/");
    }

    function preview(path) {
        if (root.previews[path])
            return root.previews[path];
        // Videos can't be decoded by Image; wait for their cached frame.
        if (/\.(mp4|webm|mkv|mov)$/i.test(path))
            return "";
        return "file://" + path.split("/").map(part => encodeURIComponent(part)).join("/");
    }

    // The persisted desktop choice.
    property string current: ""

    // True until the script exits. The wheel stops taking clicks meanwhile,
    // so a double-click cannot race two swaps.
    property bool applying: false

    function isCurrent(path) {
        return path.length > 0 && path === root.current;
    }

    // ─── the list ────────────────────────────────────────────────────

    function refresh() {
        if (!scan.running)
            scan.running = true;
    }

    Process {
        id: scan

        running: true

        // Pass the directory as an argument; filenames never become shell code.
        command: ["sh", "-c", "find -L \"$1\" -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.mp4' -o -iname '*.webm' -o -iname '*.mkv' -o -iname '*.mov' -o -iname '*.gif' \\) -print0 | sort -z", "wallpaper-scan", root.directory]

        stdout: StdioCollector {
            waitForEnd: true

            onStreamFinished: {
                const found = text.split("\0").filter(line => line.length > 0);
                root.files = found;
                if (!thumbnails.running)
                    thumbnails.running = true;
            }
        }
    }

    Process {
        id: thumbnails
        command: ["bash", Quickshell.shellDir + "/scripts/cache-wallpapers.sh",
                  root.directory, (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/quickshell/wallpapers"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                const parts = text.split("\0");
                const result = {};
                for (let i = 0; i + 2 < parts.length; i += 3)
                    result[parts[i]] = "file://" + parts[i + 1].split("/").map(part => encodeURIComponent(part)).join("/") + "?v=" + parts[i + 2];
                root.previews = result;
            }
        }
    }

    // ─── which one is live ───────────────────────────────────────────

    // Written by set-wallpaper.sh: one absolute path, nothing else.
    FileView {
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/supershell-wallpaper/current"

        preload: true
        blockLoading: true
        watchChanges: true

        onFileChanged: reload()
        onTextChanged: {
            root.current = text().trim();
            if (!root.previewing && !root.applying)
                root.displayed = root.current;
        }
    }

    // ─── live preview on the desktop ─────────────────────────────────

    // Show a wallpaper without persisting it (the wheel calls this while
    // turning); the background layer follows `displayed` directly.
    function show(path) {
        if (path.length === 0)
            return;
        root.previewing = true;
        root.displayed = path;
    }

    // Esc / close without choosing: go back to the persisted wallpaper.
    function cancel() {
        root.previewing = false;
        root.displayed = root.current;
    }

    // ─── the swap ────────────────────────────────────────────────────

    function apply(path) {
        if (root.applying || path.length === 0)
            return;
        root.applying = true;
        root.previewing = false;
        root.displayed = path;
        swap.wallpaper = path;
        swap.command = ["bash", root.script, path];
        swap.running = true;
    }

    Process {
        id: swap
        property string wallpaper: ""

        stderr: StdioCollector {
            onStreamFinished: if (text.trim().length > 0) console.warn("wallpaper:", text.trim())
        }

        onExited: code => {
            if (code === 0)
                root.current = swap.wallpaper;
            root.displayed = root.current;
            root.applying = false;
        }
    }
}
