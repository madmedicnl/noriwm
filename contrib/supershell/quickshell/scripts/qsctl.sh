#!/usr/bin/env bash
# Start / stop / restart Quickshell (this config).
#
#   qsctl.sh start | stop | restart | status

set -u

# Anchored to the start of the command line: only the quickshell process
# itself, never a shell whose command text merely mentions shell.qml.
PATTERN="^[^ ]*quickshell -p [^ ]*quickshell/shell[.]qml([[:space:]]|$)"
QML="$HOME/.config/quickshell/shell.qml"

# Killing quickshell while it holds the session lock kills the lockscreen
# (the compositor keeps the session locked). Refuse instead.
locked() {
  running && [ "$(quickshell -p "$QML" ipc call lock status 2>/dev/null)" = "locked" ]
}

running() {
  pgrep -f "$PATTERN" >/dev/null 2>&1
}

# Every matching instance: a crash restart can leave a stale copy behind.
stop() {
  if locked; then
    printf 'screen is locked: not stopping quickshell (unlock first)\n' >&2
    exit 1
  fi
  pkill -f "$PATTERN" 2>/dev/null
  return 0
}

start() {
  if running; then
    printf 'quickshell is already running\n'
    return
  fi

  # Use the current graphical session, even when invoked from an older shell.
  while IFS= read -r entry; do
    case "$entry" in
      HYPRLAND_INSTANCE_SIGNATURE=*|WAYLAND_DISPLAY=*|DISPLAY=*) export "$entry" ;;
    esac
  done < <(systemctl --user show-environment 2>/dev/null)

  # Own systemd scope: --daemonize alone stays in the caller's cgroup, so
  # stopping the caller (e.g. an agent session scope) would kill quickshell.
  # Electron-based callers may set ELECTRON_RUN_AS_NODE; launched apps must not inherit it.
  systemd-run --user --scope --collect --quiet --unit="quickshell-$(date +%s)" \
    env -u ELECTRON_RUN_AS_NODE quickshell -p "$QML" --daemonize >/dev/null 2>&1
}

case "${1:-status}" in
start) start ;;
stop) stop ;;
restart)
  stop
  sleep 1
  start
  printf 'quickshell restarted\n'
  ;;
status) running && printf 'quickshell: running\n' || printf 'quickshell: stopped\n' ;;
*)
  printf 'usage: %s {start|stop|restart|status}\n' "${0##*/}" >&2
  exit 2
  ;;
esac

exit 0
