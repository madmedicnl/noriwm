#!/usr/bin/env bash
# Launch Microsoft Edge with the Supershell palette theme extension and a
# loopback-only DevTools port so wallpaper changes can hot-reload the theme.
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ext="${SUPERSHELL_EDGE_THEME_DIR:-$HOME/.local/share/supershell/edge-theme}"

if [ ! -f "$ext/manifest.json" ]; then
    wallpaper=$(cat "${XDG_STATE_HOME:-$HOME/.local/state}/supershell-wallpaper/current" 2>/dev/null || true)
    if [ -n "$wallpaper" ] && [ -f "$wallpaper" ]; then
        bash "$here/theme-from-wallpaper.sh" "$wallpaper" >/dev/null 2>&1 || true
    fi
fi

bin=$(command -v microsoft-edge-stable || echo /usr/bin/microsoft-edge-stable)
exec "$bin" --load-extension="$ext" --remote-debugging-port=0 "$@"
