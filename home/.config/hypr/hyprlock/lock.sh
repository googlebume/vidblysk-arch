#!/usr/bin/env bash
# The only way to lock this session. Hyprland lets a new lock take over from a running one
# (misc:allow_session_lock_restore, needed after a crash), so nothing else may start a lock on its own.
#   lock.sh             lock with what is chosen in the settings: hypridle, Super+L, suspend, the shell
#   lock.sh login       the start of the session: lock if nobody has asked for the password yet
#   lock.sh wait        for autostart: return once the keyring is open, or there is no lock to wait for
#   lock.sh now|after suspend|poweroff|reboot    buttons of hyprlock, "after" asks for the password first
here=$(dirname "$(realpath "$0")")
config=${XDG_CONFIG_HOME:-$HOME/.config}
generated=${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/user/generated/hyprlock/hyprlock.conf # By HyprlockConfig.qml
run=${XDG_RUNTIME_DIR:-/tmp}
action=$run/ii-lock-action
pictures=$run/ii-lock-widgets # The widgets, drawn by the shell. None of what is done for them matters for the lock

option() { jq -e ".lock.$1 == true" "$config/illogical-impulse/config.json" >/dev/null 2>&1; }
locked() { [ "$(hyprctl locked 2>/dev/null)" = true ]; }
shell() { timeout 2 qs -c "${qsConfig:-ii}" ipc call lock "$1" 2>/dev/null; }
shell_locked() { [ "$(shell isLocked)" = true ]; }
# Locked, and the lock screen has not died
guarded() { locked && { pidof -q hyprlock || shell_locked; }; }
keyring_open() { "$config/quickshell/ii/scripts/keyring/is_unlocked.sh" 2>/dev/null; }

login_needs_lock() {
    option launchOnStartup && return
    # sddm-autologin and the like let in without a password. If in doubt, lock
    case $(loginctl show-session "${XDG_SESSION_ID:-auto}" -p Service --value 2>/dev/null) in *autologin*|"") return 0 ;; *) return 1 ;; esac
}

perform() {
    case $1 in suspend|poweroff|reboot) systemctl "$1" || loginctl "$1" ;; esac
}

run_hyprlock() { # Fails if it could not lock or died before the password
    rm -rf "$pictures"
    hyprlock -c "$1" 9>&- &
    local pid=$! i was=
    for ((i = 0; i < 100; i++)); do
        kill -0 $pid 2>/dev/null || break
        locked && was=1 && break
        sleep 0.1
    done
    [ "$was" ] || kill -9 $pid 2>/dev/null
    flock -u 9
    [ "$was" ] && (timeout 2 qs -c "${qsConfig:-ii}" ipc call hyprlock held >/dev/null 2>&1 9>&- &) # It draws the widgets now. A shell that starts later looks by itself
    wait $pid
    local code=$?
    pidof -q hyprlock || rm -rf "$pictures"
    [ $code = 0 ] && [ "$was" ] # It also ends without an error when the compositor refuses the lock
}

with_hyprlock() {
    local conf
    for conf in "$generated" "$here/../hyprlock.conf"; do
        rm -f "$action"
        # A file that was not written to the end could lack the password field
        if [ "$conf" = "$generated" ]; then
            [ "$(tail -n 1 "$conf" 2>/dev/null)" = "# end" ] || continue
            "$here/clock.sh" >/dev/null 2>&1
        fi
        if run_hyprlock "$conf"; then
            if [ -s "$action" ]; then perform "$(<"$action")"; rm -f "$action"; fi
            return 0
        fi
        echo "hyprlock failed with $conf" >&2
    done
    return 1
}

with_shell() { # $1: how many tries, about 0.2 s each
    local i
    for ((i = 0; i < $1; i++)); do
        ((i % 10)) || shell lockHere
        shell_locked && return
        sleep 0.1
    done
    return 1
}

case ${1:-} in
now) perform "$2"; exit ;;
after)
    if [ "$(cat "$action" 2>/dev/null)" = "$2" ]; then rm -f "$action"; else echo "$2" > "$action"; fi
    pkill -USR2 -u "$UID" -x hyprlock # Redraws the buttons
    exit ;;
wait)
    login_needs_lock || exit 0
    for ((i = 0; i < 100; i++)); do # The lock is still starting
        keyring_open && exit 0
        locked && break
        sleep 0.1
    done
    while locked; do keyring_open && exit 0; sleep 0.3; done
    for ((i = 0; i < 20; i++)); do keyring_open && exit 0; sleep 0.1; done # The shell opens it after the screen
    exit 0 ;;
login) login_needs_lock || exit 0 ;;
esac

exec 9>"$run/ii-lock-${HYPRLAND_INSTANCE_SIGNATURE:-0}"
flock 9
guarded && exit 0
if [ $# = 0 ] && ! option useHyprlock; then
    with_shell 20 || with_hyprlock
else
    with_hyprlock || with_shell 300 # At login the shell may still be starting
fi
