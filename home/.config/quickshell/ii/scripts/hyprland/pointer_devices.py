#!/usr/bin/env python3
"""Mice and touchpads Hyprland uses now, as JSON: {"mice": [{"name", "title"}], "touchpads": [...]}.
Hyprland lists both together and in lower case; the kernel knows which is which and the real names."""
import json
import re
import subprocess


def normalized(name):
    return re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-")


def kernel_devices():
    result = {}
    with open("/proc/bus/input/devices") as file:
        for block in file.read().split("\n\n"):
            name = re.search(r'^N: Name="(.*)"$', block, re.M)
            if not name:
                continue
            ids = re.search(r"^I: (Bus=\w+ Vendor=\w+ Product=\w+)", block, re.M)
            props = re.search(r"^B: PROP=(\w+)", block, re.M)
            props = int(props[1], 16) if props else 0
            result.setdefault(normalized(name[1]), {
                "title": name[1],
                "ids": ids[1] if ids else "",
                "virtual": "Sysfs=/devices/virtual/input/" in block,
                "touchpad": bool(props & 0x01) and not props & 0x20,  # Points indirectly and isn't a trackpoint
            })
    return result


kernel = kernel_devices()
output = subprocess.run(["hyprctl", "-j", "devices"], capture_output=True, text=True).stdout
mice, touchpads = [], []
for device in json.loads(output).get("mice", []):
    name = normalized(device["name"])
    # Hyprland numbers devices with the same name
    known = kernel.get(name) or kernel.get(re.sub(r"-\d+$", "", name)) or {}
    row = {"name": device["name"], "title": known.get("title", device["name"]), "ids": known.get("ids", "")}
    if known.get("touchpad") or re.search("touchpad|trackpad", name):
        touchpads.append(row)
    elif known and not known["virtual"]:
        mice.append(row)

# Touchpads often add an empty "Mouse" next to themselves
touchpad_ids = {row["ids"] for row in touchpads if row["ids"]}
mice = [row for row in mice if row["ids"] not in touchpad_ids]
print(json.dumps({"mice": mice, "touchpads": touchpads}))
