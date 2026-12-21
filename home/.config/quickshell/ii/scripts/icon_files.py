#!/usr/bin/env python3
"""Prints the files of the given icon names as JSON: name -> path. Names without a file are left out.

Usage: icon_files.py SIZE NAME...
The theme is the one Quickshell uses, from qt6ct.
"""
import json
import os
import re
import sys
from pathlib import Path

try:
    import gi
    gi.require_version("Gtk", "3.0")
    from gi.repository import Gtk
except (ImportError, ValueError):
    print("{}") # The shell takes them from the icon theme itself then
    sys.exit()

config = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config") / "qt6ct/qt6ct.conf"
chosen = re.search(r"^icon_theme=(.+)$", config.read_text(), re.M) if config.is_file() else None

theme = Gtk.IconTheme.new()
if chosen:
    theme.set_custom_theme(chosen[1].strip())
size, names = int(sys.argv[1]), sys.argv[2:]
found = {name: theme.lookup_icon(name, size, 0) for name in names}
print(json.dumps({name: icon.get_filename() for name, icon in found.items() if icon and icon.get_filename()}))
