#!/usr/bin/env python3
# Prints "down" / "up" whenever Super (either side, any keyboard) changes.
# Quickshell (shell.qml) runs this for the life of the shell and drives the
# super overlay from it. Reading evdev directly works on any compositor
# (niri/noriwm here) and sees the Super release even after another key went down.
# Reads evdev directly, so it needs the `input` group.
import ctypes, fcntl, os, select, signal, struct

# Die with Quickshell instead of lingering as an orphan.
ctypes.CDLL(None).prctl(1, signal.SIGTERM)  # PR_SET_PDEATHSIG

KEYS = (125, 126)  # KEY_LEFTMETA, KEY_RIGHTMETA
EVIOCGKEY = 0x80604518  # _IOC(READ, 'E', 0x18, 96): pressed-key bitmap
EVENT = struct.Struct("llHHi")  # struct input_event
EV_KEY = 1

devs = {}  # path -> fd


def scan():
    """Open keyboards that appeared since the last scan (hotplug)."""
    try:
        with open("/proc/bus/input/devices") as f:
            blocks = f.read().split("\n\n")
    except OSError:
        return
    for dev in blocks:
        if " kbd " not in dev + " ":
            continue
        for part in dev.split():
            path = "/dev/input/" + part
            if part.startswith("event") and path not in devs:
                try:
                    devs[path] = os.open(path, os.O_RDONLY | os.O_NONBLOCK)
                except OSError:
                    pass


def drop(path):
    os.close(devs.pop(path))


def held():
    buf = bytearray(96)
    for path, fd in list(devs.items()):
        try:
            fcntl.ioctl(fd, EVIOCGKEY, buf)
        except OSError:
            drop(path)
            continue
        if any(buf[k // 8] & (1 << (k % 8)) for k in KEYS):
            return True
    return False


def emit(down):
    print("down" if down else "up", flush=True)


scan()
state = held()
emit(state)
while True:
    fds = {fd: path for path, fd in devs.items()}
    ready, _, _ = select.select(list(fds), [], [], 2.0)
    if not ready:
        scan()  # pick up new keyboards while idle
        continue
    touched = False
    for fd in ready:
        try:
            data = os.read(fd, EVENT.size * 64)
        except BlockingIOError:
            continue
        except OSError:
            drop(fds[fd])  # unplugged
            touched = True
            continue
        for i in range(0, len(data) - EVENT.size + 1, EVENT.size):
            _, _, typ, code, value = EVENT.unpack_from(data, i)
            if typ == EV_KEY and code in KEYS and value != 2:
                touched = True
            elif typ == EV_KEY and state and value == 1 and code not in KEYS:
                # Super combo: cancel a pending peek so Super+1 etc. never
                # flashes the overlay.
                print("cancel", flush=True)
    if touched:
        now = held()
        if now != state:
            state = now
            emit(state)
