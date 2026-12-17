#!/usr/bin/env python3
"""Keyboard layouts XKB offers, as JSON: [{"layout", "variant", "name", "english"}], names in the language given as the argument."""
import gettext
import json
import re
import sys

translate = gettext.translation("xkeyboard-config", languages=sys.argv[1:] or ["en"], fallback=True).gettext
rows, section = [], ""
with open("/usr/share/X11/xkb/rules/evdev.lst") as file:
    for line in file:
        if line.startswith("!"):
            section = line[1:].strip()
            continue
        if section == "layout":
            match = re.match(r"\s*(?P<layout>\S+)\s+(?P<name>.+)", line)
        elif section == "variant":
            match = re.match(r"\s*(?P<variant>\S+)\s+(?P<layout>\S+): (?P<name>.+)", line)
        else:
            continue
        if not match or match["layout"] == "custom":
            continue
        name = match["name"].strip()
        if "Russian" in name:  # Not offered
            continue
        local = translate(name)
        rows.append({
            "layout": match["layout"],
            "variant": match.groupdict().get("variant", ""),
            "name": local[:1].upper() + local[1:],
            "english": name,
        })
print(json.dumps(rows, ensure_ascii=False))
