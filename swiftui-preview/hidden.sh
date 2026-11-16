#!/usr/bin/env bash
# Запускає команду на прихованому дисплеї. Xvfb сам бере вільний номер, тому можна запускати кілька одночасно
set -u
number=$(mktemp)
Xvfb -displayfd 3 -screen 0 2600x2600x24 -nolisten tcp 3>"$number" 2>/dev/null &
server=$!
trap 'kill $server 2>/dev/null; wait $server 2>/dev/null; rm -f "$number"' EXIT
for _ in {1..100}; do [ -s "$number" ] && break; sleep 0.05; done
[ -s "$number" ] || { echo "Xvfb не запустився"; exit 1; }
DISPLAY=":$(tr -d '\n' < "$number")" WAYLAND_DISPLAY= QT_QPA_PLATFORM=xcb QT_FORCE_STDERR_LOGGING=1 "$@"
