#!/usr/bin/env bash
# Знімок сторінки без вікна на екрані: ./shot.sh out.png --page Lists [--light] [--scroll 400] [--size 1280x1600]
cd "$(dirname "$(realpath "$0")")"
out=$(realpath -m "$1"); shift
./hidden.sh timeout 40 qml6 Main.qml -- --shot "$out" "$@" 2>&1 | grep -v '^$'
[ -f "$out" ] && echo "ok $out"
