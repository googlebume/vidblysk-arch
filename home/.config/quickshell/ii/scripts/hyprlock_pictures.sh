#!/usr/bin/env bash
# Stands between the shell and hyprlock while that one holds the screen. HyprlockPictures.qml starts it and closes its input by going away, however it goes.
# Prints "held" when hyprlock is there and ends with it. On its input, a line each:
#   put NAME...   .new-NAME is written: show it if it differs     alive   the shell still looks after the pictures
# hyprlock looks at the time of the files each second. No SIGUSR2: 0.9.8 does the work of its timers right in the handler, and after some signals it hangs with
# the screen locked and takes no password.
# What nobody looks after any more is taken off the screen: BR-7 of the design. After the password nothing is left, BR-8.
umask 077
trap '' PIPE HUP TERM
dir=${XDG_RUNTIME_DIR:?}/ii-lock-widgets
pid=$(pgrep -u "$UID" -xo hyprlock) || exit 0

there() { local name; read -r name 2>/dev/null < "/proc/$pid/comm" && [ "$name" = hyprlock ]; }
mine() { [ "$(cat "$dir/.owner" 2>/dev/null)" = $$ ]; } # A shell that has started again has a helper of its own
blank() { # hyprlock keeps a picture whose file is gone, so an empty one takes its place
    local file
    rm -f "$dir"/.new-*
    for file in "$dir"/*.png; do
        [ -e "$file" ] || continue
        base64 -d <<< iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAAC0lEQVR4nGNgAAIAAAUAAXpeqz8AAAAASUVORK5CYII= > "$dir/.empty" && mv -f "$dir/.empty" "$file"
    done
}
put() {
    local name
    for name; do
        [[ $name =~ ^[A-Za-z0-9_-]+\.png$ ]] && [ -s "$dir/.new-$name" ] || continue
        if cmp -s "$dir/.new-$name" "$dir/$name"; then rm -f "$dir/.new-$name"; continue; fi
        chmod 600 "$dir/.new-$name" && mv -f "$dir/.new-$name" "$dir/$name"
    done
}

mkdir -p "$dir" && chmod 700 "$dir" && echo $$ > "$dir/.owner" || exit 1
blank
echo held
heard=$SECONDS
while there && mine; do
    if read -r -t 0.5 what names; then
        heard=$SECONDS
        # shellcheck disable=SC2086
        [ "$what" = put ] && put $names
    elif [ $? -le 128 ]; then # The shell is gone
        mine && blank
        while there && mine; do sleep 0.5; done
    elif ((SECONDS - heard > 300)); then # It hangs
        blank
        heard=$SECONDS
    fi
done
mine && rm -rf "$dir"
exit 0
