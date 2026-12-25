#!/usr/bin/env bash
# Знімає анімації для README на прихованому дисплеї: ./media.sh [drops segment ...]
# Сцени лежать у media/tst_media.qml, результат у ../assets/readme/motion-*.webp
cd "$(dirname "$(realpath "$0")")"
out=${OUT:-../assets/readme}
record() { # Викликається вже на прихованому дисплеї
    local name=$1 raw line pid=
    raw=$(mktemp --suffix=.mkv)
    local area=640x440+0+0 # Малі сцени знімаються зблизька
    case $name in menu) area=400x275+20+15 ;; quick) area=400x275+120+160 ;; esac
    local size=${area%%+*} x y; IFS=+ read -r _ x y <<< "$area"
    while read -r line; do case $line in
        *RECORD*) ffmpeg -v error -y -f x11grab -draw_mouse 0 -framerate 60 -video_size "$size" -i "$DISPLAY+$((x + 50)),$((y + 50))" -c:v libx264 -qp 0 -preset ultrafast "$raw" </dev/null & pid=$! ;;
        *STOP*) kill -INT "$pid" ;;
        *FAIL*|*rror*) echo "$name: $line" >&2 ;;
    esac; done < <(timeout 50 /usr/lib/qt6/bin/qmltestrunner -input media/tst_media.qml "Media::test_$name" 2>&1)
    wait "$pid"
    # qmltestrunner ставить вікно в точку 50,50. Сцени грають удвічі повільніше, див. pace
    ffmpeg -v error -y -i "$raw" -vf "setpts=PTS/2,fps=30,scale=480:330:flags=lanczos" -c:v libwebp_anim -quality 72 -compression_level 5 -loop 0 -an "$2/motion-$name.webp" && echo "ok $name"
    rm -f "$raw"
}
if [ "${1:-}" = --inside ]; then record "$2" "$3"; exit; fi
[ $# -gt 0 ] || set -- drops segment menu quick genie press
for name in "$@"; do ./hidden.sh bash ./media.sh --inside "$name" "$(realpath "$out")"; done
