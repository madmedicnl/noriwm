#!/usr/bin/env bash
# Screen recording via gpu-screen-recorder (hardware encode, Wayland portal-free).
#
#   record.sh full     focused monitor   (alt+R)
#   record.sh region   slurp a region    (alt+shift+R)
#   record.sh stop
#
# Either mode stops a running recording. Quickshell shows the indicator; this
# pokes it over IPC on start/stop, and it reads $STATE on startup.

set -u
STATE="${XDG_RUNTIME_DIR:-/tmp}/qs-record"
DIR="$HOME/Videos/Recordings"

ipc() { quickshell -p "$HOME/.config/quickshell/shell.qml" ipc call record "$@" >/dev/null 2>&1 || true; }

pid=$(sed -n 3p "$STATE" 2>/dev/null)
if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
    kill -INT "$pid"   # SIGINT = finish + write the file
    exit 0
fi
[ "${1:-full}" = stop ] && exit 0

pkill -x slurp && exit 0   # second press while picking = cancel

case "${1:-full}" in
region)
    geom=$(slurp -f "%wx%h+%x+%y") || exit 0
    target=(-w region -region "$geom")
    ;;
*)
    mon=$(niri msg --json focused-output 2>/dev/null | jq -r '.name // empty')
    target=(-w "${mon:-screen}")
    ;;
esac

mkdir -p "$DIR"
out="$DIR/$(date +%Y-%m-%d_%H-%M-%S).mp4"
# The indicator flashes, then gets out of the way before capture starts
# (a layer surface can't be excluded from the capture).
ipc arm
sleep 0.8
start=$(date +%s)
ipc started "$out" "$start"

# state file: <file> <start epoch> <recorder pid>
setsid -f bash -c '
    gpu-screen-recorder "${@:5}" -f 60 -q very_high -c mp4 -a default_output -cursor yes -o "$1" \
        2> "${XDG_RUNTIME_DIR:-/tmp}/qs-record.log" &
    printf "%s\n%s\n%s\n" "$1" "$2" "$!" > "$3"
    wait $!
    rc=$?
    rm -f "$3"
    quickshell -p "$4" ipc call record stopped "$1" "$rc" >/dev/null 2>&1
' _ "$out" "$start" "$STATE" "$HOME/.config/quickshell/shell.qml" "${target[@]}"
