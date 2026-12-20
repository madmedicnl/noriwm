#!/bin/sh
# De main-werkplek bij het inloggen: OpenCode links (in je home), daar rechts
# twee vensters boven elkaar — paneel bovenaan, een schil eronder.
#
# Waarom een script en niet drie losse `spawn-at-startup`-regels: de volgorde
# waarin vensters opengaan bepaalt de kolommen, en het tweede venster rechts
# moet *in* de kolom van het eerste. Dat is een handeling (consume), geen
# instelling. Dit script wacht tot elk venster er echt is en zet ze daarna.
#
# De sessie start op `web`; de drie vensters horen op `main`, dat in
# master-stack staat. Zonder deze focus belanden ze op `web` en staan ze met
# zijn drieën naast elkaar.
#
# Testen zonder je sessie aan te raken:
#   PANEEL_TEST=1 ~/.config/niri/start-session.sh

set -u

# In de noriwm-sessie is `niri` de oude systeem-CLI; gebruik de CLI die bij de
# draaiende compositor hoort. Val terug op `niri` voor een gewone niri-sessie.
NIRI="${NIRI:-/home/druid/.local/bin/noriwm}"
command -v "$NIRI" >/dev/null 2>&1 || NIRI=niri

CLASS_OC="opencode"
CLASS_PANEEL="paneel"
CLASS_SYS="sys"

# In testmodus doen de vensters niets en heten ze anders, zodat een echte
# OpenCode-sessie niet dubbel opengaat.
if [ "${PANEEL_TEST:-0}" = "1" ]; then
    CLASS_OC="t-opencode"
    CLASS_PANEEL="t-paneel"
    CLASS_SYS="t-sys"
    RUN_OC="sleep 120"
    RUN_PANEEL="sleep 120"
    RUN_SYS="sleep 120"
else
    RUN_OC='fish -c "opencode --continue; exec fish"'
    RUN_PANEEL="paneel"
    RUN_SYS=""
fi

# niri moet er zijn voordat er iets te spawnen valt.
tries=0
until "$NIRI" msg version >/dev/null 2>&1; do
    sleep 0.2
    tries=$((tries + 1))
    [ "$tries" -gt 150 ] && echo "start-session: niri antwoordt niet" >&2 && exit 1
done

# De actieve werkplek bij het inloggen is `web`; de sessie hoort op `main`.
# Herhaal de focus tot de compositor hem echt als actief meldt: vlak na het
# opstarten kan de eerste actie nog naast de nieuwe vensters vallen.
focus_main() {
    i=0
    while [ "$i" -lt 20 ]; do
        "$NIRI" msg action focus-workspace "main" >/dev/null 2>&1 || true
        if "$NIRI" msg --json workspaces 2>/dev/null | python3 -c '
import json, sys
try:
    workspaces = json.load(sys.stdin)
except Exception:
    sys.exit(1)
sys.exit(0 if any(w.get("is_focused") and w.get("name") == "main"
                   for w in workspaces) else 1)
'; then
            return 0
        fi
        sleep 0.2
        i=$((i + 1))
    done
    return 1
}

if ! focus_main; then
    echo "start-session: kon niet naar main focussen" >&2
    exit 1
fi

window_id() {
    "$NIRI" msg --json windows 2>/dev/null | python3 -c '
import json, sys
class_, = sys.argv[1:2]
try:
    windows = json.load(sys.stdin)
except Exception:
    sys.exit(1)
for window in windows:
    if window.get("app_id") == class_:
        print(window["id"])
        break
' "$1"
}

wait_for() {
    i=0
    while [ "$i" -lt 60 ]; do
        [ -n "$(window_id "$1")" ] && return 0
        sleep 0.3
        i=$((i + 1))
    done
    return 1
}

spawn() {
    class_="$1"
    shift
    if [ -n "$(window_id "$class_")" ]; then
        return 0
    fi
    kitty --class "$class_" "$@" >/dev/null 2>&1 &
}

# 1. OpenCode, in je home, als nieuwe sessie.
if [ "${PANEEL_TEST:-0}" = "1" ]; then
    spawn "$CLASS_OC" -e sh -c "$RUN_OC"
else
    spawn "$CLASS_OC" --directory "$HOME" -e fish -c 'opencode; exec fish'
fi
wait_for "$CLASS_OC" || echo "start-session: geen OpenCode-venster" >&2

# 2. paneel rechts.
if [ -n "$RUN_PANEEL" ]; then
    spawn "$CLASS_PANEEL" -e $RUN_PANEEL
else
    spawn "$CLASS_PANEEL" -e paneel
fi
wait_for "$CLASS_PANEEL" || echo "start-session: geen paneel-venster" >&2

# 3. een schil eronder (fastfetch komt van je eigen config.fish).
if [ -n "$RUN_SYS" ]; then
    spawn "$CLASS_SYS" -e sh -c "$RUN_SYS"
else
    spawn "$CLASS_SYS"
fi
wait_for "$CLASS_SYS" || echo "start-session: geen schil-venster" >&2

# De master-stack-indeling doet het kolomwerk zelf. Alleen de vensters starten
# en laten bestaan is hier genoeg. Het laatst gestarte venster (sys) krijgt
# anders de focus; begin op OpenCode, zodat Mod+Right meteen naar de stack gaat.
oc_id=$(window_id "$CLASS_OC")
if [ -n "$oc_id" ]; then
    "$NIRI" msg action focus-window --id "$oc_id" >/dev/null 2>&1 || true
fi

exit 0
