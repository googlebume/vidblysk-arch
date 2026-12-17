#!/usr/bin/env bash
# Names of the installed cursor themes, one per line
for dir in "${XDG_DATA_HOME:-$HOME/.local/share}/icons" "$HOME/.icons" /usr/local/share/icons /usr/share/icons; do
    for theme in "$dir"/*/; do
        [[ -d "$theme/cursors" || -f "$theme/manifest.hl" ]] && basename "$theme"
    done
done | sort -fu
