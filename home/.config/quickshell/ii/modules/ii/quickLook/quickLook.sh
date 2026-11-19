#!/usr/bin/env bash
# File work of the quick look. Paths come only as arguments, so any name is fine.
#   snip SRC GEOMETRY KEEP_DIR SAVE_DIR   crops SRC to the clipboard and to a file, prints the path of the file
#   copy FILE ANGLE | edit EDITOR FILE ANGLE | save FILE ANGLE DIR (prints the path)
#   size FILE (prints width and height)
#   trash FILE (3: no trash for it) | drop FILE | sweep DIR (prints how many files are left)
set -uo pipefail

new_file() { # Two pictures of one second must not take the same name
    local base n=2
    printf -v base '%s/screenshot-%(%Y-%m-%d_%H.%M.%S)T' "$1" -1
    file=$base.png
    while [[ -e $file ]]; do file=$base-$((n++)).png; done
}
png() { # FILE ANGLE. From stdin: in a file name magick would read [ ] : % its own way
    local head
    head=$(head -c 4 -- "$1" | tail -c 3)
    if [[ $2 == 0 && $head == PNG ]]; then cat -- "$1"
    elif [[ ${1,,} == *.svg ]]; then magick -background none svg:- -rotate "$2" png:- <"$1"
    else magick '-[0]' -auto-orient -rotate "$2" png:- <"$1"; fi
}

case $1 in
snip)
    src=$2 keep=$4 save=$5
    if [[ -n $save ]]; then dir=$save; [[ -d $dir ]] || mkdir -p -- "$dir"
    else dir=$keep; umask 077; [[ -d $dir ]] || mkdir -p -- "$dir"; fi
    new_file "$dir"
    # The clipboard comes first: it gets the picture also when the file cannot be written
    magick "$src" -crop "$3" +repage png:- | tee -p -- "$file" 2>/dev/null | wl-copy --type image/png >/dev/null 2>&1
    codes=("${PIPESTATUS[@]}")
    rm -f -- "$src"
    if ((codes[0] == 0 && codes[1] == 0)) && [[ -s $file ]]; then printf '%s\n' "$file"
    elif [[ -f $file ]]; then rm -f -- "$file"; fi
    ;;
copy) png "$2" "$3" | wl-copy --type image/png >/dev/null 2>&1 ;;
edit)
    command -v "$2" >/dev/null && [[ -r $3 ]] || exit 1
    setsid -f bash "$0" edit-now "$2" "$3" "$4" >/dev/null 2>&1
    ;;
edit-now) png "$3" "$4" | "$2" -f - ;;
save)
    mkdir -p -- "$4" && new_file "$4" && png "$2" "$3" >"$file" && printf '%s\n' "$file" && exit
    [[ -n ${file:-} ]] && rm -f -- "$file"
    exit 1
    ;;
trash)
    command -v gio >/dev/null || exit 3
    gio trash -- "$2" || exit 3
    ;;
size) magick identify -ping -format '%w %h\n' - <"$2" | head -n 1 ;;
drop) rm -f -- "$2" ;;
sweep) # Only own files of this folder. An hour before the day is over: the next look comes in half an hour
    [[ -d $2 && ! -L $2 ]] || { echo 0; exit; }
    chmod 700 -- "$2"
    find "$2" -maxdepth 1 -type f -name 'screenshot-*.png' -mmin +1380 -delete
    find "$2" -maxdepth 1 -type f -name 'screenshot-*.png' -printf x | wc -c
    ;;
*) exit 2 ;;
esac
