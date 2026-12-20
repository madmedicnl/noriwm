#!/usr/bin/env bash
# Symlink supershell's configs into ~/.config. Existing dirs are backed up.
set -euo pipefail
repo=$(cd "$(dirname "$0")" && pwd)
cfg=${XDG_CONFIG_HOME:-$HOME/.config}
stamp=$(date +%Y%m%d-%H%M%S)

for name in hypr quickshell; do
    target=$cfg/$name
    if [ -L "$target" ] && [ "$(readlink -f "$target")" = "$repo/$name" ]; then
        echo "ok      $target (already linked)"
        continue
    fi
    if [ -e "$target" ] || [ -L "$target" ]; then
        mv "$target" "$target.bak-$stamp"
        echo "backup  $target -> $target.bak-$stamp"
    fi
    ln -s "$repo/$name" "$target"
    echo "linked  $target -> $repo/$name"
done

mkdir -p "$HOME/Pictures/Walls"
chmod +x "$repo"/quickshell/scripts/*.sh "$repo"/quickshell/scripts/*.py

if ! id -nG | grep -qw input; then
    echo
    echo "note: add yourself to the 'input' group for the Super overlay:"
    echo "      sudo usermod -aG input \$USER   (then log out and back in)"
fi
echo
echo "done. drop wallpapers in ~/Pictures/Walls and log into Hyprland."
