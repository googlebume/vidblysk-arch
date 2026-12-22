#!/usr/bin/env bash
# Opens the system monitor, or brings the open one to the front
file="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/taskManager.qml"
qs -p "$file" ipc call taskManager focus >/dev/null 2>&1 && exit
QT_QPA_PLATFORMTHEME=qt6ct exec qs -p "$file"
