#!/usr/bin/env python3
"""Facts about this computer for the "About" page of the Settings window, as one JSON object. No network, no root."""
import json
import os
import platform
import re
import shutil
import socket
import subprocess


def read(path):
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            return f.read().strip()
    except OSError:
        return ""


def run(*command):
    try:
        return subprocess.run(command, capture_output=True, text=True, timeout=5, check=False, env=dict(os.environ, LC_ALL="C")).stdout.strip()
    except (OSError, subprocess.TimeoutExpired):
        return ""


def model():
    vendor, family, name = (read(f"/sys/class/dmi/id/{f}") for f in ("sys_vendor", "product_family", "product_name"))
    version = read("/sys/class/dmi/id/product_version")
    # Lenovo keeps the name people know in the version, and a number like 82XF in the name
    title = version if vendor == "LENOVO" and version else name or family
    vendor = vendor.title() if vendor.isupper() and len(vendor) > 4 else vendor
    return title if title.lower().startswith(vendor.lower()) else f"{vendor} {title}".strip()


def processor():
    name = re.search(r"^model name\s*:\s*(.+)$", read("/proc/cpuinfo"), re.M)
    name = re.sub(r"\((R|TM)\)|\bCPU\b|\bProcessor\b|@.*$|\d+-Core", "", name[1]) if name else platform.machine()
    return " ".join(name.split())


def graphics():
    found = []
    for line in run("lspci", "-mm").splitlines():
        fields = re.findall(r'"([^"]*)"', line)
        if len(fields) >= 3 and re.search(r"VGA|3D|Display", fields[0]):
            brackets = re.search(r"\[(.+)\]", fields[2])
            vendor = re.sub(r"\s*(Corporation|Inc\.?|\[.*\]|,)", "", fields[1]).replace("Advanced Micro Devices", "AMD").strip()
            found.append(f"{vendor} {brackets[1] if brackets else fields[2]}")
    return list(dict.fromkeys(found))


def disks():
    found, seen = [], set()
    for line in read("/proc/mounts").splitlines():
        device, mount, kind = line.split()[:3]
        mount = mount.encode().decode("unicode_escape")
        if not device.startswith("/dev/") or device.startswith("/dev/loop") or device in seen or mount.startswith("/boot") \
                or mount.startswith("/efi") or kind == "squashfs":
            continue
        try:
            usage = shutil.disk_usage(mount)
        except OSError:
            continue
        seen.add(device)
        found.append({"mount": mount, "total": usage.total, "free": usage.free})
    return sorted(found, key=lambda d: (d["mount"] != "/", d["mount"]))


def hyprland():
    try:
        return json.loads(run("hyprctl", "version", "-j"))["version"]
    except (ValueError, KeyError):
        return ""


memory = re.search(r"MemTotal:\s*(\d+)", read("/proc/meminfo"))
quickshell = re.search(r"\d+(\.\d+)+", run("quickshell", "--version"))
print(json.dumps({
    "model": model(), "processor": processor(), "cores": os.cpu_count(), "graphics": graphics(),
    "memory": int(memory[1]) * 1024 if memory else 0, "disks": disks(), "host": socket.gethostname(),
    "kernel": platform.release(), "hyprland": hyprland(), "quickshell": quickshell[0] if quickshell else "",
    "uptime": int(float(read("/proc/uptime").split()[0] or 0)),
}, ensure_ascii=False))
