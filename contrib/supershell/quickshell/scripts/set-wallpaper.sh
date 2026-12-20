#!/usr/bin/env bash
# Persist the desktop wallpaper choice (image, gif or video) and regenerate the
# wallpaper-following palette. The actual background is drawn by Quickshell's
# WallpaperSurface layer on niri/noriwm; no mpvpaper/swaybg needed.
#
# Usage: set-wallpaper.sh ~/Pictures/Walls/clouds.jpg
#        set-wallpaper.sh --start           (login: restore saved choice)

set -euo pipefail

state_dir=${XDG_STATE_HOME:-$HOME/.local/state}/supershell-wallpaper
state=$state_dir/current
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

update_theme() {
    [ -f "$1" ] || return 0
    bash "$here/theme-from-wallpaper.sh" "$1" || true
}

if [ "${1:-}" = "--start" ]; then
    wallpaper=$(cat "$state" 2>/dev/null || true)
    if [ -z "$wallpaper" ] || [ ! -f "$wallpaper" ]; then
        walls=${SUPERSHELL_WALLPAPER_DIR:-$HOME/Pictures/Walls}
        wallpaper=$(find -L "$walls" -maxdepth 1 -type f \
            \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) \
            2>/dev/null | sort | head -n 1 || true)
    fi
    if [ -n "$wallpaper" ] && [ -f "$wallpaper" ]; then
        mkdir -p "$state_dir"
        printf '%s\n' "$wallpaper" >"$state"
        update_theme "$wallpaper"
    fi
    exit 0
fi

wallpaper=${1:-}
if [ -z "$wallpaper" ]; then
    echo "usage: set-wallpaper.sh <file> | --start" >&2
    exit 2
fi
if [ ! -f "$wallpaper" ]; then
    echo "no such wallpaper: $wallpaper" >&2
    exit 1
fi

mkdir -p "$state_dir"
# Truncate in place so the Wallpapers FileView watcher sees the change.
printf '%s\n' "$wallpaper" >"$state"
update_theme "$wallpaper"
