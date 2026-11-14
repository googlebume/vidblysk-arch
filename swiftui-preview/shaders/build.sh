#!/usr/bin/env bash
# Збирає шейдери: ./build.sh [назва.frag …], без назв усі
cd "$(dirname "$(realpath "$0")")"
[ $# -gt 0 ] || set -- *.frag *.vert
for f; do
    extra=(); [[ $f == *.vert ]] && extra=(-b)
    /usr/lib/qt6/bin/qsb --qt6 "${extra[@]}" -o "$f.qsb" "$f" || echo "помилка: $f"
done
