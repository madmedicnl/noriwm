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
