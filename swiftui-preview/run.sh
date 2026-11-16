#!/usr/bin/env bash
# Галерея компонентів. Нічого не встановлює і не змінює: ./run.sh [--page Lists] [--light]
cd "$(dirname "$(realpath "$0")")"
exec qml6 Main.qml -- "$@"
