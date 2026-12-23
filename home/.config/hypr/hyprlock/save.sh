#!/usr/bin/env bash
# Saves what HyprlockConfig.qml made: $CONF, $CLOCK and the picture behind them.
#   save.sh <wallpaper> <screen size WxH> <visible part of the picture WxH+X+Y> <blur, px on the screen>
dir=${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/user/generated/hyprlock
mkdir -p "$dir" && cd "$dir" || exit
exec 9>.lock; flock 9
put() { [ "$1" = "$(cat "$2" 2>/dev/null)" ] || { printf '%s\n' "$1" > "$2.new" && mv "$2.new" "$2"; }; }
put "$CLOCK" clock.svg
[[ $CONF == *"input-field {"*"# end" ]] && put "$CONF" hyprlock.conf

[ -f "$1" ] || { rm -f background.*; exit; }
stamp="$* $(stat -c %Y.%s "$1")"
[ -s background.png ] && [ "$stamp" = "$(cat background.txt 2>/dev/null)" ] && exit
size=$2
if [ "$4" != 0 ]; then # A blurred picture has no details to lose. Full size in the end: hyprlock repeats the opposite edge when it stretches
    small=$(($4 / 3)); ((small > 6)) && small=6; ((small < 1)) && small=1
    size=$((${2%x*} / small))x$((${2#*x} / small))
    blur=(-virtual-pixel edge -blur "0x$(awk "BEGIN { print $4 / $small }")" -resize "$2!")
fi
nice magick "$1[0]" -crop "$3" +repage -resize "$size!" "${blur[@]}" -strip -define png:compression-level=1 png:background.new &&
    mv background.new background.png && echo "$stamp" > background.txt
