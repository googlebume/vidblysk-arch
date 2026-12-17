#!/usr/bin/env bash
# mic_test.sh [volume]: records 3 s from the current microphone and plays them back. Prints what it is doing, keeps nothing
file=$(mktemp --suffix=.wav -p "${XDG_RUNTIME_DIR:-/tmp}") || exit 1
trap 'kill "$child" 2>/dev/null; rm -f "$file"' EXIT
trap exit TERM INT HUP
echo recording
pw-record "$file" & child=$!
sleep 3
kill -TERM "$child"; wait "$child"
echo playing
pw-play --volume "${1:-1}" "$file" & child=$!
wait "$child"
