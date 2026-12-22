#!/bin/bash
# Reconnect the 06CB:CEFE touchpad only when it is missing. Bounded attempts.
# SYSFS / WAIT / SETTLE / OFF are overridable for dry runs on a fake tree.
set -u
shopt -s nullglob

SYSFS=${SYSFS:-/sys}
LOCK=${LOCK:-/run/touchpad-recover.lock}
WAIT=${WAIT:-6}       # seconds to let the normal probe finish
SETTLE=${SETTLE:-5}   # seconds to wait for the touchpad after each attempt
OFF=${OFF:-2}         # seconds the controller stays unbound
HID_ID=06CB:CEFE
PCI=0000:00:15.0
PCI_ID=0x8086:0x51e8
CTRL=$SYSFS/bus/pci/devices/$PCI
LPSS=$SYSFS/bus/pci/drivers/intel-lpss
HID_DRV=$SYSFS/bus/i2c/drivers/i2c_hid_acpi

# Alive = the HID device has a registered "... Touchpad" input, whatever its ACPI name.
alive() {
    local f name
    for f in "$SYSFS"/bus/hid/devices/*:"$HID_ID".*/input/input*/name; do
        read -r name <"$f" && [[ $name == *Touchpad* ]] && return 0
    done
    return 1
}

wait_alive() {
    local i
    for ((i = 0; i < $1 * 2; i++)); do
        alive && return 0
        sleep 0.5
    done
    alive
}

# The I2C client on this controller (SYNA2BA6:00, COMP0001:00, ...), or nothing.
client() {
    local d
    for d in "$CTRL"/i2c_designware.*/i2c-*/i2c-*:*; do
        basename "$d"
        return
    done
}

diag() {
    local c ac=? f
    c=$(client)
    for f in "$SYSFS"/class/power_supply/ACAD/online; do read -r ac <"$f"; done
    echo "$1: client=${c:-none} ac=$ac"
}

put() { echo "$1" >"$2" 2>/dev/null || echo "write failed: $1 > $2"; }

rebind_client() {
    local c
    c=$(client)
    [[ -n $c && -d $HID_DRV ]] || return 0
    [[ -e $HID_DRV/$c ]] && put "$c" "$HID_DRV/unbind"
    put "$c" "$HID_DRV/bind"
}

reset_controller() {
    [[ -e $LPSS/$PCI ]] && put "$PCI" "$LPSS/unbind"
    sleep "$OFF"
    put "$PCI" "$LPSS/bind"
}

exec 9>"$LOCK" || exit 1
flock -n 9 || { echo "already running"; exit 0; }

if wait_alive "$WAIT"; then
    diag "touchpad present"
    exit 0
fi
diag "touchpad missing"

id=$(cat "$CTRL/vendor" 2>/dev/null):$(cat "$CTRL/device" 2>/dev/null)
if [[ $id != "$PCI_ID" || ! -d $LPSS ]]; then
    echo "unexpected controller ($id), not touching it" >&2
    exit 1
fi

n=0
for step in rebind_client reset_controller reset_controller; do
    n=$((n + 1))
    alive && break
    echo "attempt $n/3: $step"
    "$step"
    if wait_alive "$SETTLE"; then
        diag "touchpad recovered on attempt $n"
        exit 0
    fi
done
alive && exit 0
diag "touchpad still missing after $n attempts" >&2
echo "it does not answer on the I2C bus; software cannot fix this" >&2
exit 1
