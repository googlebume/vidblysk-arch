#!/usr/bin/env python3
"""Prints the apps the user installed as JSON: desktop entry id -> group, 0 comes first.

These are Flatpak apps, entries in the user's own applications folder and
packages installed by name (not as a dependency). Settings and system tools
that come from packages are left out. Apps of a package that brings several,
such as an office suite, come after the others.
"""
import json
import os
import re
import subprocess
from pathlib import Path

DATA = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
OWN = [DATA / "applications", DATA / "flatpak/exports/share/applications", Path("/var/lib/flatpak/exports/share/applications")]
SYSTEM = Path("/usr/share/applications")
TOOLS = {"Settings", "System"}


def entries(folder):
    """Desktop entry id -> file. A subfolder becomes a part of the id."""
    return {str(f.relative_to(folder))[:-len(".desktop")].replace("/", "-"): f for f in folder.rglob("*.desktop")}


def pacman(*args):
    try:
        # pacman fails when one of the files has no owner, the rest is still printed
        return subprocess.run(["pacman", *args], capture_output=True, text=True, env={**os.environ, "LC_ALL": "C"}).stdout
    except OSError:
        return ""


def categories(file):
    text = file.read_text(errors="replace").split("\n[Desktop Action", 1)[0]
    found = re.search(r"^Categories\s*=(.*)$", text, re.M)
    return {c.strip() for c in found[1].split(";") if c.strip()} if found else set()


system = entries(SYSTEM)
explicit = set(pacman("-Qqe").split())
owners = dict(re.findall(r"^(.+) is owned by (\S+) ", pacman("-Qo", *map(str, system.values())), re.M)) if system else {}

# An own copy of a system entry only changes how it starts, so its package decides
apps = {i: 0 for folder in OWN for i in entries(folder) if i not in system}
for i, file in system.items():
    owner = owners.get(str(file))
    if owner in explicit:
        kinds = categories(file)
        if kinds and not kinds & TOOLS:
            apps[i] = int(sum(o == owner for o in owners.values()) > 2)

print(json.dumps(apps))
