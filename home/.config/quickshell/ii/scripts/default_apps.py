#!/usr/bin/env python3
"""Default apps and apps started at login, for the Settings window. Prints everything as one JSON object, also after a change.

default_apps.py list | set CATEGORY APP_ID | autostart on|off|add|remove FILE_NAME
default_apps.py started: only the apps that start after login, with the classes their windows may have
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile

import gi

gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib  # noqa: E402

try:
    from gi.repository import GioUnix
    DesktopAppInfo = GioUnix.DesktopAppInfo
except ImportError:  # Older GLib
    DesktopAppInfo = Gio.DesktopAppInfo

# Types of a category. An app has to open the first one to be offered, and gets every type it knows
CATEGORIES = {
    "browser": ["x-scheme-handler/https", "x-scheme-handler/http", "text/html", "application/xhtml+xml",
                "x-scheme-handler/about", "x-scheme-handler/unknown"],
    "mail": ["x-scheme-handler/mailto", "message/rfc822"],
    "files": ["inode/directory"],
    "text": ["text/plain", "text/markdown", "text/x-log", "text/x-readme", "text/x-python", "text/x-csrc", "text/x-c++src",
             "text/x-chdr", "text/x-lua", "text/css", "text/javascript", "application/javascript", "application/json",
             "application/xml", "application/yaml", "application/toml", "application/x-shellscript"],
    "images": ["image/png", "image/jpeg", "image/webp", "image/gif", "image/bmp", "image/tiff", "image/svg+xml", "image/avif",
               "image/heif", "image/heic", "image/jxl", "image/x-icon", "image/vnd.microsoft.icon", "image/x-portable-pixmap"],
    "video": ["video/mp4", "video/x-matroska", "video/webm", "video/quicktime", "video/x-msvideo", "video/mpeg", "video/ogg",
              "video/x-flv", "video/3gpp", "video/mp2t", "video/x-ms-wmv", "video/x-m4v", "video/vnd.avi", "video/matroska"],
    "music": ["audio/mpeg", "audio/flac", "audio/ogg", "audio/x-vorbis+ogg", "audio/x-opus+ogg", "audio/opus", "audio/mp4",
              "audio/aac", "audio/x-wav", "audio/vnd.wave", "audio/wav", "audio/x-ms-wma", "audio/x-aiff"],
    "pdf": ["application/pdf"],
    "archives": ["application/zip", "application/x-7z-compressed", "application/vnd.rar", "application/x-rar", "application/x-tar",
                 "application/x-compressed-tar", "application/x-xz-compressed-tar", "application/x-bzip2-compressed-tar",
                 "application/x-bzip-compressed-tar", "application/x-zstd-compressed-tar", "application/gzip", "application/x-xz",
                 "application/x-bzip2", "application/zstd"],
}
USER_AUTOSTART = os.path.join(GLib.get_user_config_dir(), "autostart")
SYSTEM_AUTOSTART = [os.path.join(d, "autostart") for d in GLib.get_system_config_dirs()]


def apps_for(mime):
    # "Recommended" leaves out apps that only know a parent type, e.g. a text editor for HTML
    return [app for app in Gio.AppInfo.get_recommended_for_type(mime) if app.should_show()]


def category(name):
    types = CATEGORIES[name]
    default = Gio.AppInfo.get_default_for_type(types[0], False)
    current = default.get_id() if default else ""
    found, seen = [], set()
    apps = apps_for(types[0])
    if default and current not in [app.get_id() for app in apps]:
        apps.insert(0, default)
    apps.sort(key=lambda app: app.get_id() != current)  # Of two entries of one app keep the one in use
    for app in apps:
        key = (app.get_display_name(), os.path.basename(app.get_executable() or ""))
        if key not in seen:
            seen.add(key)
            found.append({"id": app.get_id(), "name": app.get_display_name()})
    # Formats this app could open but another one does
    others = []
    for mime in types[1:]:
        other = Gio.AppInfo.get_default_for_type(mime, False)
        if default and other and other.get_id() != current and current in [app.get_id() for app in apps_for(mime)] \
                and other.get_display_name() not in others and other.get_display_name() != default.get_display_name():
            others.append(other.get_display_name())
    return {"current": current, "apps": sorted(found, key=lambda app: app["name"].lower()), "others": others}


def follow_file_dialog(app_id):
    """Open and save dialogs of other apps come from the chosen file manager: HyprFM has its own, KDE's fit the rest"""
    path = os.path.join(GLib.get_user_config_dir(), "xdg-desktop-portal", "hyprland-portals.conf")
    if not os.path.isfile(path):
        return
    keys = load(path)
    key = "org.freedesktop.impl.portal.FileChooser"
    dialogs = "hyprfm;kde" if "hyprfm" in app_id.lower() else "kde;hyprfm"
    try:
        if keys.get_string("preferred", key) == dialogs:
            return
    except GLib.Error:
        pass
    keys.set_string("preferred", key, dialogs)
    keys.save_to_file(path)
    # The portal reads its settings only when it starts
    subprocess.run(["systemctl", "--user", "try-restart", "xdg-desktop-portal.service"], check=False, stderr=subprocess.DEVNULL)


def set_default(name, app_id):
    app = DesktopAppInfo.new(app_id)
    if app is None:
        raise ValueError(f"no such app: {app_id}")
    for index, mime in enumerate(CATEGORIES[name]):
        if index == 0 or app_id in [other.get_id() for other in Gio.AppInfo.get_recommended_for_type(mime)]:
            app.set_as_default_for_type(mime)
    if name == "files":
        follow_file_dialog(app_id)


def load(path):
    keys = GLib.KeyFile()
    keys.load_from_file(path, GLib.KeyFileFlags.KEEP_COMMENTS | GLib.KeyFileFlags.KEEP_TRANSLATIONS)
    return keys


def value(keys, key):
    try:
        return keys.get_string("Desktop Entry", key)
    except GLib.Error:
        return ""


def runs_here(keys):
    """Whether systemd-xdg-autostart-generator would start this entry if it weren't switched off"""
    desktops = (os.environ.get("XDG_CURRENT_DESKTOP") or "Hyprland").split(":")
    only = [d for d in value(keys, "OnlyShowIn").split(";") if d]
    never = [d for d in value(keys, "NotShowIn").split(";") if d]
    if only and not set(only) & set(desktops) or set(never) & set(desktops):
        return False
    if value(keys, "X-systemd-skip") == "true" or value(keys, "X-GNOME-Autostart-Phase"):
        return False
    program = value(keys, "TryExec")
    return bool(value(keys, "Exec")) and (not program or shutil.which(program) is not None)


def system_file(name):
    return next((p for p in (os.path.join(d, name) for d in SYSTEM_AUTOSTART) if os.path.isfile(p)), None)


def autostart():
    running = subprocess.run(["systemctl", "--user", "is-active", "--quiet", "xdg-desktop-autostart.target"],
                             check=False).returncode == 0
    entries = []
    names = {name for d in [USER_AUTOSTART, *SYSTEM_AUTOSTART] if os.path.isdir(d) for name in os.listdir(d) if name.endswith(".desktop")}
    for name in names:
        own, system = os.path.join(USER_AUTOSTART, name), system_file(name)
        try:
            keys = load(own if os.path.isfile(own) else system)
            # Services of the desktop (keyring and the like) are not for switching off
            if not runs_here(keys) or (system and value(keys, "NoDisplay") == "true"):
                continue
            title = keys.get_locale_string("Desktop Entry", "Name", None)
        except (GLib.Error, TypeError):
            continue
        entries.append({"file": name, "name": title, "enabled": value(keys, "Hidden") != "true", "removable": system is None})
    return {"available": running, "entries": sorted(entries, key=lambda e: e["name"].lower())}


def started():
    apps = []
    for entry in autostart()["entries"]:
        if not entry["enabled"]:
            continue
        own = os.path.join(USER_AUTOSTART, entry["file"])
        classes = [entry["file"].removesuffix(".desktop"), value(load(own if os.path.isfile(own) else system_file(entry["file"])), "StartupWMClass")]
        apps.append({"file": entry["file"], "classes": list(dict.fromkeys(name.lower() for name in classes if name))})
    return apps


def save(keys, name):
    os.makedirs(USER_AUTOSTART, exist_ok=True)
    path = os.path.join(USER_AUTOSTART, name)
    target = os.path.realpath(path) if os.path.exists(path) else path
    with tempfile.NamedTemporaryFile("w", dir=os.path.dirname(target), delete=False, encoding="utf-8") as f:
        f.write(keys.to_data()[0])
    os.chmod(f.name, 0o644)
    os.replace(f.name, target)


def change_autostart(action, name):
    if os.path.basename(name) != name or not name.endswith(".desktop"):
        raise ValueError(f"bad file name: {name}")
    own, system = os.path.join(USER_AUTOSTART, name), system_file(name)
    if action == "add":
        app = DesktopAppInfo.new(name)
        if app is None:
            raise ValueError(f"no such app: {name}")
        keys = load(app.get_filename())
        # A copy that carries on being hidden or tied to D-Bus activation would not start
        for key in ("Hidden", "NoDisplay", "DBusActivatable"):
            if value(keys, key):
                keys.remove_key("Desktop Entry", key)
        save(keys, name)
    elif action == "remove":
        if system is None and os.path.lexists(own):
            os.remove(own)
    elif action in ("on", "off"):
        keys = load(own if os.path.isfile(own) else system)
        if action == "off":
            keys.set_string("Desktop Entry", "Hidden", "true")
        elif value(keys, "Hidden"):
            keys.remove_key("Desktop Entry", "Hidden")
        if action == "on" and system and keys.to_data()[0] == load(system).to_data()[0]:
            if os.path.lexists(own):  # Nothing of the user's own left in it
                os.remove(own)
        else:
            save(keys, name)
    else:
        raise ValueError(f"unknown action: {action}")


def main(args):
    if args[:1] == ["started"]:
        print(json.dumps(started()))
        return
    error = ""
    try:
        if args[:1] == ["set"]:
            set_default(args[1], args[2])
        elif args[:1] == ["autostart"]:
            change_autostart(args[1], args[2])
    except (GLib.Error, OSError, ValueError, KeyError, TypeError) as e:
        error = getattr(e, "message", None) or str(e)
    print(json.dumps({"error": error, "categories": {name: category(name) for name in CATEGORIES}, "autostart": autostart()},
                     ensure_ascii=False))


main(sys.argv[1:] or ["list"])
