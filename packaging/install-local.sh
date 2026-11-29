#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

PREFIX="${PREFIX:-$HOME/.local}"
BIN_DIR="$PREFIX/bin"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/niri"

cargo build --release -p niri
install -Dm755 target/release/niri "$BIN_DIR/noriwm"
install -Dm755 packaging/noriwm-session "$BIN_DIR/noriwm-session"
install -Dm644 packaging/noriwm.kdl "$CONFIG_DIR/noriwm.kdl"

echo "Installed $BIN_DIR/noriwm"
echo "Profile:  $CONFIG_DIR/noriwm.kdl"
echo "Run:      noriwm --session --config $CONFIG_DIR/noriwm.kdl"
echo "Session:  install packaging/noriwm.desktop in /usr/share/wayland-sessions"
