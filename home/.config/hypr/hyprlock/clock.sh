#!/usr/bin/env bash
# The clock with hands for hyprlock: turns the hands of clock.svg (by HyprlockConfig.qml) and prints the path of the picture
dir=${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/user/generated/hyprlock
out=${XDG_RUNTIME_DIR:-/tmp}/ii-lock-clock
[ -s "$dir/clock.svg" ] || exit 1
svg=$(<"$dir/clock.svg")
[[ $svg =~ data-locale=\"([A-Za-z_]+)\" ]] && export LC_ALL=${BASH_REMATCH[1]}.UTF-8
printf -v now '%(%H %M %S %I %d %-d %m)T' -1
read -r h m s h12 dd d mm <<< "$now"
printf -v date '%(%a %d)T' -1
half=AM; ((10#$h >= 12)) && half=PM
[[ $svg =~ data-$half=\"([^\"]*)\" ]] && half=${BASH_REMATCH[1]}

if [[ $svg == *@ring@* ]]; then # The date along the edge, letter by letter
    [[ $svg =~ data-ring=\"([^\"]*)\" ]] && place=${BASH_REMATCH[1]}
    turn=0; [[ $svg == *@second@* ]] && turn=$((10#$s * 6 + 180 - 6 * ${#date}))
    for ((i = 0; i < ${#date}; i++)); do ring+="<text transform='rotate($((turn + i * 12)) 115 115)' $place>${date:i:1}</text>"; done
    svg=${svg//@ring@/$ring}
fi
svg=${svg//@hour@/$((10#$h % 12 * 30 + 10#$m / 2 - 90))}
svg=${svg//@minute@/$((10#$m * 6 - 90))}
svg=${svg//@second@/$((10#$s * 6 + 90))}
svg=${svg//@HH@/$h}; svg=${svg//@hh@/$h12}; svg=${svg//@mm@/$m}; svg=${svg//@half@/$half}
svg=${svg//@dd@/$dd}; svg=${svg//@d@/$d}; svg=${svg//@MM@/$mm}

if [ ! -s "$out.png" ] || [ "$svg" != "$(cat "$out.svg" 2>/dev/null)" ]; then
    printf '%s\n' "$svg" > "$out.svg"
    rsvg-convert "$out.svg" -o "$out.new" && mv "$out.new" "$out.png"
fi
echo "$out.png"
