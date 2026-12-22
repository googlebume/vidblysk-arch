#!/bin/bash
# sudo ./install.sh              install and enable the recovery service
# sudo ./install.sh --initramfs  the above plus early drivers in the initramfs
# sudo ./install.sh --undo       remove everything this script added
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
[[ $EUID -eq 0 ]] || { echo "run with sudo" >&2; exit 1; }

BIN=/usr/local/bin/touchpad-recover.sh
UNIT=/etc/systemd/system/touchpad-recover.service
CONF=/etc/mkinitcpio.conf.d/touchpad-early.conf
IMG=/boot/initramfs-linux.img
BAK=/boot/initramfs-linux.img.pre-touchpad

undo() {
    systemctl disable touchpad-recover.service 2>/dev/null || true
    rm -f "$UNIT" "$BIN"
    systemctl daemon-reload
    if [[ -e $CONF ]]; then
        rm -f "$CONF"
        mkinitcpio -P
        rm -f "$BAK"
    fi
    echo "removed"
}

case ${1:-} in
--undo) undo; exit ;;
--initramfs | '') ;;
*) echo "unknown option: $1" >&2; exit 2 ;;
esac

if systemctl is-enabled --quiet touchpad-fix.service 2>/dev/null ||
    systemctl is-enabled --quiet touchpad-resume.service 2>/dev/null; then
    echo "disable the old touchpad-fix/touchpad-resume services first" >&2
    exit 1
fi

install -m755 touchpad-recover.sh "$BIN"
install -m644 touchpad-recover.service "$UNIT"
systemctl daemon-reload
systemctl enable touchpad-recover.service   # not started now: first run is the next boot or wake-up

if [[ ${1:-} == --initramfs ]]; then
    [[ -e $BAK ]] || cp "$IMG" "$BAK"
    install -m644 touchpad-early.conf "$CONF"
    if ! mkinitcpio -P; then
        rm -f "$CONF"
        cp "$BAK" "$IMG"
        echo "mkinitcpio failed, previous image restored" >&2
        exit 1
    fi
fi
echo "done; log: journalctl -u touchpad-recover"
