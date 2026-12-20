import QtQuick
import QtMultimedia
import Quickshell
import Quickshell.Wayland
import "../services"
import "../theme"

// Desktop wallpaper drawn by Quickshell itself on the layer-shell background,
// so no mpvpaper/swaybg is needed on niri/noriwm. Each output gets one
// non-interactive surface below every window; previews from the wallpaper
// wheel follow Wallpapers.displayed.
Variants {
    id: root

    model: Quickshell.screens

    delegate: PanelWindow {
        id: win

        required property var modelData

        screen: modelData
        visible: true
        color: Theme.ground

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "quickshell-wallpaper-bg"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        mask: Region {}

        readonly property string path: Wallpapers.displayed.length > 0 ? Wallpapers.displayed : Wallpapers.current
        readonly property bool video: Wallpapers.isVideo(win.path)

        function syncPlayback() {
            if (!video || path.length === 0) {
                if (player.playbackState !== MediaPlayer.StoppedState)
                    player.stop();
                return;
            }
            if (Wallpapers.paused)
                player.pause();
            else
                player.play();
        }

        onPathChanged: syncPlayback()
        onVideoChanged: syncPlayback()

        Connections {
            target: Wallpapers

            function onPausedChanged() {
                win.syncPlayback();
            }
        }

        Image {
            anchors.fill: parent
            visible: !win.video && win.path.length > 0
            source: win.path.length > 0 ? Wallpapers.url(win.path) : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: false
            cache: false
        }

        AudioOutput {
            id: audio
            muted: true
        }

        MediaPlayer {
            id: player

            source: win.video && win.path.length > 0 ? Wallpapers.url(win.path) : ""
            loops: MediaPlayer.Infinite
            autoPlay: true
            audioOutput: audio
            videoOutput: videoOut

            onMediaStatusChanged: if (mediaStatus === MediaPlayer.Loaded) win.syncPlayback()
        }

        VideoOutput {
            id: videoOut
            anchors.fill: parent
            visible: win.video
            fillMode: VideoOutput.PreserveAspectCrop
        }
    }
}
