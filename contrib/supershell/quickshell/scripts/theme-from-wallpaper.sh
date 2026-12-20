#!/usr/bin/env bash
# Regenerate the supershell palette (and niri border colours) from a wallpaper.
set -euo pipefail
wallpaper=${1:-}
[ -n "$wallpaper" ] && [ -f "$wallpaper" ] || exit 0
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
state_dir=${XDG_STATE_HOME:-$HOME/.local/state}/supershell-theme
mkdir -p "$state_dir"
niri_theme=${SUPERSHELL_NIRI_THEME:-$HOME/.config/niri/supershell-theme.kdl}
python3 "$here/palette-from-wallpaper.py" "$wallpaper" "$state_dir/colors.json" "$niri_theme"

# Keep GTK3 apps (Nemo) and Edge in step as well.
python3 "$here/app-themes-from-palette.py" "$state_dir/colors.json"

# Running GTK3 apps reload their theme CSS when the theme name changes;
# alternate between two identical generated themes to force that live reload.
if command -v gsettings >/dev/null 2>&1; then
    current=$(gsettings get org.gnome.desktop.interface gtk-theme 2>/dev/null | tr -d "'" || true)
    case "$current" in
        Supershell-Dark-A) next=Supershell-Dark-B ;;
        *)                 next=Supershell-Dark-A ;;
    esac
    gsettings set org.gnome.desktop.interface gtk-theme "$next" >/dev/null 2>&1 || true
fi

# Edge running through launch-edge.sh reloads its unpacked theme extension
# through the loopback DevTools port it opened.
if command -v node >/dev/null 2>&1; then
    # Fire-and-forget: a closed Edge can leave a stale port file behind and
    # the wallpaper swap should never wait on the DevTools connection.
    node "$here/reload-edge-theme.mjs" >/dev/null 2>&1 &
fi
