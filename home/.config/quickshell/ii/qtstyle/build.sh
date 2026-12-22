#!/usr/bin/env bash
# Builds the Qt style and installs it for this user. Apps find it through QT_PLUGIN_PATH (see hypr/custom/env.lua).
set -euo pipefail
src=$(dirname "$(realpath "$0")"); to=${1:-$HOME/.local/lib/qt6/plugins}/styles
build=$(mktemp -d); trap 'rm -rf "$build"' EXIT
cmake -S "$src" -B "$build" >/dev/null
cmake --build "$build" --parallel 4 >/dev/null
mkdir -p "$to"
install -m 755 "$build/appleglass.so" "$to/.appleglass.new"
mv "$to/.appleglass.new" "$to/appleglass.so" # At once: apps that use the old file keep it
echo "$to/appleglass.so"
