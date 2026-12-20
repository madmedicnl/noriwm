#!/usr/bin/env bash
# Cache small previews; the original files remain the source for applying walls.
# Videos and gifs get their first frame. Prints <source>\0<preview>\0<mtime>\0
# per wallpaper (services/Wallpapers.qml).
set -u
walls=$1
cache=$2
mkdir -p "$cache"
while IFS= read -r -d '' source; do
    key=$(printf '%s' "$source" | sha256sum | cut -d ' ' -f 1)
    preview="$cache/$key.jpg"
    if [ ! -s "$preview" ] || [ "$source" -nt "$preview" ]; then
        tmp="$cache/$key.$$.tmp.jpg"
        case "${source,,}" in
            *.mp4|*.webm|*.mkv|*.mov|*.gif)
                ok=$(ffmpeg -y -loglevel error -i "$source" -frames:v 1 -vf "scale='min(480,iw)':-2" -q:v 4 "$tmp" 2>/dev/null && echo 1) ;;
            *)
                ok=$(magick "$source[0]" -auto-orient -thumbnail '480x480>' -strip -quality 82 "$tmp" 2>/dev/null && echo 1) ;;
        esac
        if [ -n "$ok" ]; then
            mv -f "$tmp" "$preview"
        else
            rm -f "$tmp"
            continue
        fi
    fi
    printf '%s\0%s\0%s\0' "$source" "$preview" "$(stat -c %Y "$preview")"
done < <(find -L "$walls" -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \
    -o -iname '*.mp4' -o -iname '*.webm' -o -iname '*.mkv' -o -iname '*.mov' -o -iname '*.gif' \) -print0 | sort -z)
