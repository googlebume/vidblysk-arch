#!/usr/bin/env bash
# noise_suppression.sh on <microphone node name> [name to show] | off | available
# A virtual microphone "ii-noise-source" with the noise removed (WebRTC), fed by the given one and made the default.
# It is a separate PipeWire client run by the user unit ii-noise-suppression.service, so PipeWire itself is never restarted.
source=ii-noise-source
unit=ii-noise-suppression.service
conf="${XDG_CONFIG_HOME:-$HOME/.config}/pipewire/ii-noise-suppression.conf"

present() { pactl list short sources | cut -f2 | grep -qxF "$1"; }
muted() { [ "$(LC_ALL=C pactl get-source-mute "$1")" = "Mute: yes" ]; }

case $1 in
available)
    [ -e /usr/lib/spa-0.2/aec/libspa-aec-webrtc.so ] && command -v pactl >/dev/null && systemctl --user cat "$unit" >/dev/null 2>&1
    ;;
on)
    mic=$2
    present "$mic" || exit 1
    was_muted=0
    if present "$source"; then muted "$source" && was_muted=1; elif muted "$mic"; then was_muted=1; fi
    mkdir -p "${conf%/*}"
    cat > "$conf" <<EOF
# Записує вікно налаштувань (Мікрофон → Приглушення шуму)
context.spa-libs = {
    audio.convert.* = audioconvert/libspa-audioconvert
    support.*       = support/libspa-support
}
context.modules = [
    { name = libpipewire-module-rt args = {} flags = [ ifexists nofail ] }
    { name = libpipewire-module-protocol-native }
    { name = libpipewire-module-client-node }
    { name = libpipewire-module-adapter }
    { name = libpipewire-module-echo-cancel
        args = {
            library.name = aec/libspa-aec-webrtc
            monitor.mode = true
            aec.args = { webrtc.noise_suppression = true webrtc.high_pass_filter = true webrtc.gain_control = false }
            capture.props = { node.name = "ii-noise-capture" node.passive = true target.object = "$mic" }
            source.props = { node.name = "$source" node.description = "${3:-Noise-free microphone}" ii.microphone = "$mic" }
            sink.props = { node.name = "ii-noise-sink" node.passive = true }
        }
    }
]
EOF
    systemctl --user enable "$unit" 2>/dev/null
    systemctl --user restart "$unit" || exit 1
    for _ in $(seq 30); do present "$source" && break; sleep 0.1; done
    present "$source" || { systemctl --user disable --now "$unit" 2>/dev/null; exit 1; }
    pactl set-source-mute "$source" "$was_muted"
    pactl set-default-source "$source" && pactl set-source-mute "$mic" 0 # From now on the mute button acts on the virtual one
    ;;
off)
    mic=$(sed -n 's/.*ii\.microphone = "\(.*\)" }.*/\1/p' "$conf")
    if present "$source" && muted "$source"; then pactl set-source-mute "$mic" 1; fi # Must not go live by itself
    [ -n "$mic" ] && present "$mic" && pactl set-default-source "$mic"
    systemctl --user disable --now "$unit" 2>/dev/null
    rm -f "$conf"
    ;;
*)
    sed -n '2,4p' "$0"; exit 2
    ;;
esac
