#!/usr/bin/env bash
# settings.sh [wifi|bluetooth|vpn|github|sound|...]: opens that page, in the window that is already open if there is one
file="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/settings.qml"
qs -p "$file" ipc call settings open "$1" >/dev/null 2>&1 && exit
QS_SETTINGS_PAGE="$1" QT_QPA_PLATFORMTHEME=qt6ct exec qs -p "$file"
