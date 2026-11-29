#!/usr/bin/env python3
"""«Показати в теці» з браузерів та інших програм: відкриває файловий менеджер, вибраний типовим.

Dolphin реєструє org.freedesktop.FileManager1 лише для себе. Цю службу D-Bus запускає
замість нього (~/.local/share/dbus-1/services), а за хвилину без запитів вона завершується.
"""
import os
import shlex
import shutil
import subprocess
from urllib.parse import unquote, urlsplit

import gi

gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib

NAME = "org.freedesktop.FileManager1"
IDLE = 60
XML = """<node><interface name="org.freedesktop.FileManager1">
<method name="ShowFolders"><arg type="as" direction="in"/><arg type="s" direction="in"/></method>
<method name="ShowItems"><arg type="as" direction="in"/><arg type="s" direction="in"/></method>
<method name="ShowItemProperties"><arg type="as" direction="in"/><arg type="s" direction="in"/></method>
</interface></node>"""
SELECT = {"hyprfm", "dolphin", "nautilus", "nemo"}  # Уміють --select


def target(uri):
    """Шлях для локальних файлів, адреса для решти. Перше / не дає сприйняти назву як параметр"""
    parts = urlsplit(uri)
    if parts.scheme == "file":
        return unquote(parts.path) or "/"
    return uri if parts.scheme or uri.startswith("/") else os.path.abspath(uri)


def program():
    """Команда типового менеджера, а якщо його видалили, першого встановленого"""
    app = Gio.AppInfo.get_default_for_type("inode/directory", False)
    command = shlex.split(app.get_commandline() or "") if app else []
    if command and shutil.which(command[0]):
        return command[0]
    return next((name for name in ("hyprfm", "dolphin", "nautilus") if shutil.which(name)), None)


def command(method, uris):
    """Що запустити; None, якщо нічого або нічим"""
    name = program()
    targets = [target(uri) for uri in uris]
    if name is None or not targets:
        return None
    if method != "ShowFolders":
        if os.path.basename(name) in SELECT:
            return [name, "--select", *targets]
        targets = list(dict.fromkeys(os.path.dirname(path.rstrip("/")) or "/" for path in targets))
    return [name, *targets]


def main():
    loop = GLib.MainLoop()
    timer = 0

    def rest():
        nonlocal timer
        if timer:
            GLib.source_remove(timer)
        timer = GLib.timeout_add_seconds(IDLE, loop.quit)

    def call(_bus, _sender, _path, _interface, method, arguments, invocation):
        rest()
        run = command(method, arguments.unpack()[0])
        try:
            if run:
                subprocess.Popen(run, start_new_session=True, stdin=subprocess.DEVNULL,
                                 stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            invocation.return_value(None)
        except OSError as error:
            invocation.return_dbus_error("org.freedesktop.DBus.Error.Failed", str(error))

    interface = Gio.DBusNodeInfo.new_for_xml(XML).interfaces[0]
    Gio.bus_own_name(Gio.BusType.SESSION, NAME, Gio.BusNameOwnerFlags.NONE,
                     lambda bus, _name: bus.register_object("/org/freedesktop/FileManager1", interface, call, None, None),
                     None, lambda *_: loop.quit())
    rest()
    loop.run()


if __name__ == "__main__":
    main()
