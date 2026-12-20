<div align="center">

<img src="demo/header.svg" alt="supershell" width="100%">

<a href="demo/supershell.mp4"><img src="demo/preview.webp" alt="supershell demo" width="100%"></a>

</div>

## install

```sh
git clone https://github.com/d1rshan/supershell ~/supershell
cd ~/supershell && ./install.sh
sudo usermod -aG input $USER   # for the Super overlay; log out and back in
```

Existing `~/.config/hypr` and `~/.config/quickshell` are backed up first. Put wallpapers in `~/Pictures/Walls`.

<details>
<summary>dependencies</summary>

<br>

`hyprland` (0.55+) · `quickshell` (0.3+) · `hypridle` · `mpvpaper` · `mpv` · `socat` · `wl-clipboard` · `cliphist` · `playerctl` · `wireplumber` · `brightnessctl` · `networkmanager` · `bluez` · `qt6-multimedia` · `python` · `jq` · `imagemagick` · `ffmpeg` · Inter · Geist Mono · Bibata cursor

Optional: `hyprshot` · `hyprpicker` · `gpu-screen-recorder` · `slurp` · `tailscale` · `librepods`

Default apps are `kitty` and `thunar`. Change them in `hypr/hyprland.lua` and `quickshell/services/Apps.qml`.

</details>

## keybinds

| Keys | Action |
| --- | --- |
| hold <kbd>Super</kbd> | overlay |
| <kbd>Super</kbd> + <kbd>R</kbd> / <kbd>V</kbd> / <kbd>N</kbd> | launcher / clipboard / notifications |
| <kbd>Super</kbd> + <kbd>W</kbd> / <kbd>B</kbd> | Wi-Fi / Bluetooth |
| <kbd>Super</kbd> + <kbd>Y</kbd> | wallpapers (arrows / j k / scroll, <kbd>Enter</kbd> apply, <kbd>Esc</kbd> cancel) |
| <kbd>Super</kbd> + <kbd>L</kbd> | lock |
| <kbd>Super</kbd> + <kbd>1</kbd>–<kbd>0</kbd> | workspace |
| <kbd>Alt</kbd> + <kbd>Return</kbd> / <kbd>E</kbd> | terminal / files |
| <kbd>Alt</kbd> + <kbd>Q</kbd> / <kbd>F</kbd> | close / maximize |
| <kbd>Alt</kbd> + <kbd>H J K L</kbd> | focus |
| <kbd>Alt</kbd> + <kbd>S</kbd> | screenshot |

<sub>Alt is Left Alt. The rest are in <code>hypr/hyprland.lua</code>.</sub>

---

<div align="center">

<sub><a href="LICENSE">MIT</a> © d1rshan</sub>

</div>
