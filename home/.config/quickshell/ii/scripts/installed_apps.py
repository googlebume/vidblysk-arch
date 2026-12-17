#!/usr/bin/env python3
"""Installed apps for the settings. Prints one JSON object per line.

installed_apps.py list LANGUAGE     | every source on its own line, no network
                  where ID          | place of a pacman package on the disk
                  find-updates      | the only command that goes online by itself
                  check ID WAY      | what would go together with it, or why it has to stay
                  remove ID WAY NAMES | NAMES is the JSON list the user has confirmed for this way
                  update ID         | Flatpak, npm, uv
                  update-many IDS   | the same for a JSON list, one source after another. A failure of one does not stop the rest
                  terminal ID TERM  | yay in a terminal, for the AUR. The ID "all" is everything from there. Ends together with yay
                  yay ID            | what runs in that terminal
                  attach            | follows the action that still runs after the window was closed, or repeats a result nobody has seen

WAY is "keep": what other packages need stays, or "all": it goes too, with everything that does not work without it.
An ID only selects from what is installed, it never becomes a path or an option. Every command is a list, without a shell.
`remove` and `update` work in a process of their own: closing the settings must not stop pacman halfway.
"""
import fcntl
import hashlib
import json
import os
import pwd
import re
import shlex
import shutil
import signal
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime
from pathlib import Path
from threading import Lock

import program_errors

HOME = Path.home()
DATA = Path(os.environ.get("XDG_DATA_HOME") or HOME / ".local/share")
ENTRIES = Path("/usr/share/applications")
PACMAN_LOG = Path("/var/log/pacman.log")
PACMAN_LOCK = Path("/var/lib/pacman/db.lck")
PROCESSES = Path("/proc")
# Who may hold the lock of pacman. The kernel cuts names to 15 letters
PACMAN_USERS = {"pacman", "yay", "paru", "pikaur", "trizen", "aura", "pamac", "pamac-daemon", "pamac-manager", "packagekitd", "octopi", "octopi-helper", "pacstrap"}
MODULES = Path("/usr/lib/modules")
NPM_ROOT = Path("/usr/lib/node_modules")
# As root only these files, not what comes first in PATH
PACMAN, NPM = "/usr/bin/pacman", "/usr/bin/npm"
PROTECTED = {"base", "linux", "pacman", "glibc", "systemd", "sudo", "polkit", "hyprland", "quickshell",
             # Without these the computer may not start, sign in or go online to repair itself
             "linux-firmware", "intel-ucode", "amd-ucode", "mkinitcpio", "dracut", "booster", "grub", "limine", "refind", "efibootmgr",
             "networkmanager", "iwd", "wpa_supplicant", "sddm", "uwsm"}
# Firmware, keys and servers of pacman, and the groups of packages this shell is made of. Not gnome-keyring: apps need that one, not the system
PROTECTED_NAMES = re.compile(r"(linux|sof|alsa)-firmware.*|(archlinux|chaotic|cachyos|endeavouros)-keyring|.*-mirrorlist|illogical-impulse-.*|xdg-desktop-portal-hyprland")
PACMAN_CONF = Path("/etc/pacman.conf")
SESSIONS = Path("/usr/share/wayland-sessions")
PROTECTED_FILES = ("/usr/bin/Hyprland", "/usr/bin/quickshell")
APPIMAGE_FOLDERS = ("Applications", "AppImages", ".local/bin", "bin")
WAYS = ("keep", "all")
C = {**os.environ, "LC_ALL": "C.UTF-8", "NO_COLOR": "1"}
TERMINAL_WAIT = 20  # Seconds until a terminal has to be there
WRONG = "Something went wrong on this page. Open it again, then try once more."
NO_LIST = "Cannot find out what would be deleted. The details are in the journal."
NO_UPDATE = "The update did not finish. The details are in the journal."
HOLD = {"kitty": "--hold=yes", "alacritty": "--hold", "foot": "--hold", "konsole": "--hold"}


PRINTING = Lock()


class Failure(Exception):
    """The text is a key for Translation.tr, the shell puts the arguments into %1, %2."""
    def __init__(self, text, *args, code="error", **data):
        super().__init__(text)
        self.data = {"ok": False, "code": code, "error": {"text": text, "args": args}, **data}


def failed(text, program, output="", code="error", **data):
    """A failure of another program. `text` is what did not work, for an error that program_errors does not know."""
    error = program_errors.explain(program, output, failed=text)
    if error["text"] == program_errors.NEEDED:
        code = "needed"
    return Failure(error["text"], *error["args"], code=code, details=f"{program}: {program_errors.details(output)}", **data)


def not_run(error, program):
    """It did not start or did not answer."""
    error, known = program_errors.of_exception(error, program), program_errors.details(error)
    return Failure(error["text"], *error["args"], details=known)


def unexpected(error):
    """A mistake in this script."""
    known = program_errors.of_exception(error, failed=WRONG)
    if known["text"] == program_errors.GONE:  # Here it is not the app that does not exist
        known = program_errors.message(WRONG)
    return Failure(known["text"], *known["args"], details=program_errors.details(error)).data


def emit(**data):
    line = json.dumps(data, ensure_ascii=False, separators=(",", ":")) + "\n"
    with PRINTING:  # The sources are read at the same time, and two lines must not mix
        print(line, end="", flush=True)


def run(*args, timeout=30, env=None):
    try:
        return subprocess.run([str(a) for a in args], env=env or C, stdin=subprocess.DEVNULL, capture_output=True, text=True,
                              errors="replace", timeout=timeout)
    except (subprocess.TimeoutExpired, OSError) as e:
        raise not_run(e, args[0])


def pacman(*args):
    return run("pacman", *args, env={**C, "LC_ALL": "C"})


def times(paths):
    """path -> (birth, change) in seconds. Python cannot tell the birth."""
    paths = [str(p) for p in paths if os.path.lexists(p)]
    if not paths:
        return {}
    out = run("stat", "--printf", r"%W\t%Y\t%n\0", "--", *paths).stdout
    rows = (row.split("\t", 2) for row in out.split("\0") if row)
    return {path: (int(birth) if birth.isdigit() and birth != "0" else None, int(changed)) for birth, changed, path in rows}


def sizes(paths):
    if not paths:
        return {}
    out = run("nice", "du", "-s0x", "--block-size=1", "--", *paths, timeout=120).stdout
    return {path: int(size) for size, path in (row.split("\t", 1) for row in out.split("\0") if row)}


def desktop_entry(file, language=""):
    """Keys of the main group; the name in the language of the shell if there is one."""
    keys = {}
    try:
        for line in file.read_text(errors="replace").split("\n[Desktop Action", 1)[0].splitlines():
            key, found, value = line.partition("=")
            if found and not key.startswith("#"):
                keys.setdefault(key.strip(), value.strip())
    except OSError:
        return None
    if keys.get("Type", "Application") != "Application" or not keys.get("Name"):
        return None
    name = keys.get(f"Name[{language}]") or keys.get(f"Name[{language.split('_')[0]}]") or keys["Name"]
    return {"name": name, "icon": keys.get("Icon", ""), "exec": keys.get("Exec", ""),
            "hidden": "true" in (keys.get("NoDisplay", "").lower(), keys.get("Hidden", "").lower())}


# --- pacman ---

def size_of(text):
    found = re.match(r"([\d.]+)\W*([KMGT]?)(i?)B", text, re.I)
    if not found:
        return None
    return round(float(found[1]) * (1024 if found[3] else 1000) ** " KMGT".index(found[2].upper() or " "))


def bare(dependency):
    return re.split(r"[<>=]", dependency, maxsplit=1)[0]


def packages():
    """name -> what pacman -Qi says, with dependencies resolved to names of installed packages."""
    out = pacman("-Qi")
    found = {}
    for block in out.stdout.split("\n\n"):
        info = dict(re.findall(r"^(\S[^:\n]*?)\s*: (.*)$", block, re.M))
        if not info.get("Name"):
            continue
        many = lambda key: [] if info.get(key, "None") == "None" else info[key].split()
        try:
            date = int(time.mktime(time.strptime(info.get("Install Date", ""), "%a %b %d %H:%M:%S %Y")))
        except ValueError:
            date = None
        found[info["Name"]] = {"version": info.get("Version", ""), "about": info.get("Description", ""), "size": size_of(info.get("Installed Size", "")),
                               "date": date, "explicit": info.get("Install Reason", "").startswith("Explicitly"),
                               "provides": many("Provides"), "wants": many("Depends On"), "neededBy": many("Required By"), "optionalFor": many("Optional For")}
    if out.returncode or not found:
        raise failed(program_errors.FAILED_PACKAGE_LIST, "pacman", out.stderr)
    providers = {}
    for name, package in found.items():
        for provided in package["provides"]:
            for key in (provided, bare(provided)):
                providers.setdefault(key, set()).add(name)
    for name, package in found.items():
        depends = set()
        for want in package.pop("wants"):
            plain = bare(want)
            # libx.so=1-64 is not libx.so=1-32 of the lib32 package. Without an exact match every provider counts: rather one too many
            fits = {plain} if plain in found else providers.get(want) or providers.get(plain, set())
            depends |= {n for n in fits if n.startswith("lib32-") == name.startswith("lib32-")} or fits
        package["depends"] = sorted(depends - {name})
    return found


def owners(files):
    """file -> package. pacman fails when one of the files has no owner, the rest is still printed."""
    return dict(re.findall(r"^(.+?)/? is owned by (\S+) ", pacman("-Qo", "--", *files).stdout, re.M)) if files else {}


def system_files():
    """What signing in and pacman itself cannot do without: the shell of the user, the programs of the sessions, the lists of servers."""
    files = [*PROTECTED_FILES, pwd.getpwuid(os.getuid()).pw_shell]
    for session in SESSIONS.glob("hyprland*.desktop"):
        program = next(iter(re.findall(r"^Exec=(\S+)", session.read_text(errors="replace"), re.M)), "")
        files.append(shutil.which(program) or "")
    try:
        files += re.findall(r"^\s*Include\s*=\s*(\S+)", PACMAN_CONF.read_text(errors="replace"), re.M)
    except OSError:
        pass
    return sorted({f for f in files if f and os.path.exists(f)})


def protected(found):
    """The system and the desktop itself, with everything they depend on."""
    start = {name for name, package in found.items() if name in PROTECTED or PROTECTED_NAMES.fullmatch(name) or PROTECTED & set(map(bare, package["provides"]))}
    for file in MODULES.glob("*/pkgbase"):
        start.add(file.read_text().strip())
    start |= set(owners(system_files()).values())
    todo, result = [name for name in start if name in found], set()
    while todo:
        name = todo.pop()
        if name not in result:
            result.add(name)
            todo += found[name]["depends"]
    if not {"pacman", "glibc"} <= result:  # Without them this is not the whole list, and it must not be trusted
        raise Failure("Cannot find out which packages the system needs")
    return result


def history():
    """name -> [first installed, changed since then]. A removal starts it again."""
    found = {}
    try:
        text = PACMAN_LOG.read_text(errors="replace")
    except OSError:
        return found
    for when, action, name in re.findall(r"^\[([^\]]+)\] \[ALPM\] (installed|upgraded|downgraded|reinstalled|removed) (\S+) \(", text, re.M):
        if action == "installed":
            try:
                found[name] = [int(datetime.fromisoformat(when).timestamp()), False]
            except ValueError:
                found.pop(name, None)
        elif action == "removed":
            found.pop(name, None)
        elif name in found:
            found[name][1] = True
    return found


def repositories():
    """name -> repository. The one with the installed version, or the first one: pacman takes that."""
    """name -> repository, and whether that is all of them: without the downloaded lists of packages nobody knows what is from AUR."""
    first, same = {}, {}
    out = pacman("-Sl")
    for repo, name, state in re.findall(r"^(\S+) (\S+) \S+ (\[installed.*\])$", out.stdout, re.M):
        first.setdefault(name, repo)
        if state == "[installed]":
            same.setdefault(name, repo)
    return {**first, **same}, bool(out.stdout.strip()) and not out.returncode and "does not exist" not in out.stderr


def main_entry(name, entries):
    """The entry that stands for the package: the only one, or the one with its name."""
    shown = [(i, e) for i, e in entries if not e["hidden"]]
    if len(shown) == 1:
        return shown[0]
    plain = lambda text: re.sub(r"[^a-z0-9]", "", text.lower())
    stem = plain(re.sub(r"-(bin|git|desktop|fresh|still)$", "", name))
    return next(((i, e) for i, e in shown if stem in (plain(i), plain(i.split(".")[-1]))), None)


def list_pacman(language=""):
    with ThreadPoolExecutor() as pool:
        found, log, repos = pool.submit(packages), pool.submit(history), pool.submit(repositories)
        files = {str(f): str(f.relative_to(ENTRIES))[:-len(".desktop")].replace("/", "-") for f in ENTRIES.rglob("*.desktop")}
        owned = pool.submit(owners, list(files))
        found, log, repos, owned = found.result(), log.result(), repos.result(), owned.result()
    repos, complete = repos
    entries = {}
    for file, name in owned.items():
        entry = desktop_entry(Path(file), language)
        if entry:
            entries.setdefault(name, []).append((files[file], entry))
    keep = protected(found)
    items = []
    for name, p in found.items():
        first, changed = log.get(name, (None, True))
        entry_id, entry = main_entry(name, entries.get(name, [])) or ("", {"name": name, "icon": ""})
        items.append({"id": f"pacman:{name}", "source": "repo" if name in repos else "aur" if complete else "unknown", "repo": repos.get(name, ""), "name": name,
                      "title": entry["name"], "icon": entry["icon"], "entry": entry_id, "version": p["version"], "about": p["about"],
                      "size": p["size"], "first": first, "updated": p["date"] if changed else None, "changed": changed,
                      "app": p["explicit"] or any(not e["hidden"] for _, e in entries.get(name, [])),
                      "depends": p["depends"], "neededBy": p["neededBy"], "protected": name in keep, "explicit": p["explicit"],
                      "optionalFor": p["optionalFor"], "local": name not in repos})
    return items


def where(name):
    files = pacman("-Qlq", "--", name).stdout.splitlines()
    plain = [f for f in files if not f.endswith("/")]
    stem = re.sub(r"-(bin|git)$", "", name)
    programs = [f for f in plain if os.path.dirname(f) == "/usr/bin"]
    place = next((f.rstrip("/") for f in files if re.fullmatch(r"/opt/[^/]+/", f)), "") \
        or next((f for f in programs if os.path.basename(f) in (name, stem)), "") or next(iter(programs), "") \
        or next((f.rstrip("/") for f in files if re.fullmatch(rf"/usr/(lib|share)/(.+/)?{re.escape(stem)}/", f)), "") or next(iter(plain), "")
    return {"place": place, "folder": place if os.path.isdir(place) else os.path.dirname(place)}


# --- Flatpak ---

def list_flatpak(language=""):
    if not shutil.which("flatpak"):
        return []
    rows, apps = [], {}
    for kind in ("app", "runtime"):
        out = run("flatpak", "list", f"--{kind}", "--columns=application,ref,name,version,origin,installation,size,runtime,description")
        if out.returncode:
            raise failed(program_errors.FAILED_FLATPAK_LIST, "flatpak", out.stderr)
        for line in out.stdout.splitlines():
            cells = line.split("\t")
            if len(cells) >= 7 and cells[1].count("/") == 2:
                rows.append((kind, *(cells + ["", ""])[:9]))
    roots = {"user": DATA / "flatpak", "system": Path("/var/lib/flatpak")}
    folder = lambda kind, ref, installation: roots.get(installation, Path("/nonexistent")) / kind / ref
    paths = [p for kind, _, ref, _, _, _, installation, *_ in rows
             for p in (folder(kind, ref, installation), folder(kind, ref, installation) / "active")]
    known = times(paths)
    for kind, app, ref, title, *_, runtime, _about in rows:
        if kind == "app":
            apps.setdefault(runtime, []).append(title)
    items = []
    for kind, app, ref, title, version, origin, installation, size, runtime, about in rows:
        place = folder(kind, ref, installation)
        first = known.get(str(place), (None, None))[0]
        updated = known.get(str(place / "active"), (None, None))[1]
        entry = roots.get(installation, place) / f"exports/share/applications/{app}.desktop"
        entry = desktop_entry(entry, language) if kind == "app" else None
        items.append({"id": f"flatpak:{installation}/{kind}/{ref}", "source": "flatpak", "repo": origin, "name": app,
                      "title": entry["name"] if entry else title or app, "icon": app if entry else "", "entry": app if entry else "",
                      "version": version or ref.split("/")[2], "about": about, "size": size_of(size),
                      "first": first, "updated": updated if not first or (updated or 0) - first > 60 else None, "changed": not first or (updated or 0) - first > 60,
                      "app": kind == "app", "depends": [runtime] if runtime else [], "neededBy": apps.get(ref, []), "protected": False,
                      "place": str(place) if place.exists() else "", "installation": installation, "ref": f"{kind}/{ref}", "runtime": kind == "runtime"})
    return items


# --- npm ---

def npm_roots():
    """Folders of global packages. npm itself is not asked: it is slow and may look for its own updates."""
    roots = [NPM_ROOT, HOME / ".local/lib/node_modules"]
    try:
        prefix = re.search(r"^\s*prefix\s*=\s*(.+?)\s*$", (HOME / ".npmrc").read_text(), re.M)
        if prefix:
            roots.append(Path(os.path.expanduser(prefix[1].strip("\"'").replace("${HOME}", "~"))) / "lib/node_modules")
    except OSError:
        pass
    return [root for root in dict.fromkeys(roots) if root.is_dir()]


def list_npm(_language=""):
    if not shutil.which("npm"):
        return []
    found = [(root, folder) for root in npm_roots() for folder in sorted([*root.glob("[!.@]*"), *root.glob("@*/[!.]*")]) if (folder / "package.json").is_file()]
    owned = owners([str(folder) for root, folder in found if root == NPM_ROOT])
    found = [(root, folder) for root, folder in found if str(folder) not in owned]
    known, big = times(f for _, f in found), sizes([str(f) for _, f in found])
    items = []
    for root, folder in found:
        try:
            info = json.loads((folder / "package.json").read_text())
        except (OSError, ValueError):
            info = {}
        name, prefix = str(folder.relative_to(root)), str(root.parent.parent)
        text = lambda key: info[key] if isinstance(info.get(key), str) else ""
        # npm replaces the whole folder with every update, so nothing remembers the first one
        items.append({"id": f"npm:{prefix}:{name}", "source": "npm", "repo": "", "name": name, "title": name, "icon": "", "entry": "",
                      "version": text("version"), "about": text("description"), "size": big.get(str(folder)), "first": None,
                      "updated": known.get(str(folder), (None, None))[0], "changed": True, "app": True, "depends": [], "neededBy": [],
                      "protected": False, "place": str(folder), "prefix": prefix, "linked": folder.is_symlink(), "local": folder.is_symlink()})
    return items


# --- uv ---

def list_uv(_language=""):
    folder = Path(os.environ.get("UV_TOOL_DIR") or DATA / "uv/tools")
    if not shutil.which("uv") or not folder.is_dir():
        return []
    out = run("uv", "tool", "list", "--offline").stdout
    versions = dict(re.findall(r"^([A-Za-z0-9][\w.-]*) v(\S+)", out, re.M))
    places = {name: folder / name for name in versions if (folder / name).is_dir()}
    known, big = times([*places.values(), *(p / "uv-receipt.toml" for p in places.values())]), sizes([str(p) for p in places.values()])
    items = []
    for name, place in places.items():
        first = known.get(str(place), (None, None))[0]
        updated = known.get(str(place / "uv-receipt.toml"), (None, None))[1]
        changed = not first or (updated or 0) - first > 60
        try:
            local = bool(re.search(r"\b(path|directory|editable) = ", (place / "uv-receipt.toml").read_text()))
        except OSError:
            local = False
        items.append({"id": f"uv:{name}", "source": "uv", "repo": "", "name": name, "title": name, "icon": "", "entry": "", "version": versions[name],
                      "about": "", "size": big.get(str(place)), "first": first, "updated": updated if changed else None, "changed": changed, "app": True,
                      "depends": [], "neededBy": [], "protected": False, "place": str(place), "local": local})
    return items


# --- AppImage ---

def list_appimage(language=""):
    entries = {}
    for file in (DATA / "applications").rglob("*.desktop"):
        entry = desktop_entry(file, language)
        try:
            words = shlex.split(entry["exec"]) if entry else []
        except ValueError:
            continue
        program = words[0] if words else ""  # Only what the entry starts: another word is a file it opens
        if program.lower().endswith(".appimage") and os.path.isabs(program):
            entries[program] = (file, entry)
    files = {str(f) for folder in APPIMAGE_FOLDERS if (HOME / folder).is_dir() for f in (HOME / folder).iterdir() if f.name.lower().endswith(".appimage")}
    files = sorted(f for f in files | set(entries) if os.path.isfile(f))
    known, items = times(files), []
    for path in files:
        file, entry = entries.get(path, (None, None))
        items.append({"id": "appimage:" + hashlib.sha256(path.encode()).hexdigest()[:16], "source": "appimage", "repo": "", "name": os.path.basename(path),
                      "title": entry["name"] if entry else os.path.basename(path)[:-len(".appimage")], "icon": entry["icon"] if entry else "",
                      "entry": str(file.relative_to(DATA / "applications"))[:-len(".desktop")].replace("/", "-") if file else "", "version": "", "about": "",
                      "size": os.lstat(path).st_size, "first": known.get(path, (None, None))[0], "updated": None, "changed": False, "app": True,
                      "depends": [], "neededBy": [], "protected": False, "place": path, "entryFile": str(file) if file else "",
                      "target": os.path.realpath(path) if os.path.islink(path) else ""})
    return items


SOURCES = {"pacman": list_pacman, "flatpak": list_flatpak, "npm": list_npm, "uv": list_uv, "appimage": list_appimage}


def listing(language=""):
    def one(source):
        try:
            emit(event="source", source=source, items=SOURCES[source](language))
        except Failure as e:
            emit(event="source", source=source, items=None, **e.data)
        except (OSError, ValueError, KeyError) as e:
            emit(event="source", source=source, items=None, **unexpected(e))
    with ThreadPoolExecutor() as pool:
        list(pool.map(one, SOURCES))
    known_updates()
    return {}


# --- Updates ---

def known_updates():
    """What checkupdates downloaded the last time, by this page or by any other."""
    folder = Path(os.environ.get("CHECKUPDATES_DB") or Path(os.environ.get("TMPDIR") or "/tmp") / f"checkup-db-{os.getuid()}")
    if any((folder / "sync").glob("*.db")) and (folder / "local").exists():
        out = pacman("-Qu", "--dbpath", folder, "--logfile", "/dev/null")
        emit(event="updates", source="pacman", versions=pacman_updates(out.stdout), checked=int((folder / "sync").stat().st_mtime))


def pacman_updates(text):
    return {f"pacman:{name}": new for name, new in re.findall(r"^(\S+) \S+ -> (\S+)$", text, re.M)}


def find_updates():
    def system():
        if not shutil.which("checkupdates"):
            raise Failure("Cannot find checkupdates. Install the pacman-contrib package.")
        out = run("checkupdates", "--nocolor", timeout=120)
        if out.returncode not in (0, 2):
            raise Failure("Cannot find updates. Make sure that the internet connection works.")
        return pacman_updates(out.stdout)

    def aur():
        if not shutil.which("yay"):
            return {}
        out = run("yay", "-Qua", "--color=never", timeout=120)
        if out.returncode and out.stderr.strip():
            raise Failure("Cannot find updates. Make sure that the internet connection works.")
        return pacman_updates(out.stdout)

    def flatpak():
        versions = {}
        for item in list_flatpak():
            versions.setdefault(item["installation"], {})[item["ref"].split("/", 1)[1]] = item["id"]
        result = {}
        for installation, refs in versions.items():
            out = run("flatpak", "remote-ls", "--updates", installation_flag(installation), "--columns=ref,version", timeout=120)
            if out.returncode:
                raise Failure("Cannot find updates. Make sure that the internet connection works.")
            for line in out.stdout.splitlines():
                ref, _, version = line.partition("\t")
                ref = re.sub(r"^(app|runtime)/", "", ref)
                if ref in refs:
                    result[refs[ref]] = version  # May be empty: a new build of the same version
        return result

    def npm():
        result = {}
        for prefix in {item["prefix"] for item in list_npm()}:
            out = run("npm", "outdated", "-g", "--json", "--prefix", prefix, timeout=120)
            try:
                found = json.loads(out.stdout or "{}")
            except ValueError:
                found = {"error": {}}
            if "error" in found and "latest" not in found["error"]:
                raise Failure("Cannot find updates. Make sure that the internet connection works.")
            result.update({f"npm:{prefix}:{name}": info["latest"] for name, info in found.items() if isinstance(info, dict) and info.get("latest")})
        return result

    def uv():
        if not list_uv():
            return {}
        out = run("uv", "tool", "list", "--outdated", timeout=120)
        if out.returncode:
            raise Failure("Cannot find updates. Make sure that the internet connection works.")
        return {f"uv:{name}": new for name, new in re.findall(r"^(\S+) v\S+ \[latest: ([^\]\s]+)\]", out.stdout, re.M)}

    def one(find):
        try:
            emit(event="updates", source={"system": "pacman"}.get(find.__name__, find.__name__), versions=find(), checked=int(time.time()))
        except Failure as e:
            emit(event="updates", source={"system": "pacman"}.get(find.__name__, find.__name__), versions=None, **e.data)
    with ThreadPoolExecutor() as pool:
        list(pool.map(one, (system, aur, flatpak, npm, uv)))
    return {}


# --- Actions ---

def find(identifier):
    """The item as it is now. Only an exact match counts, so nothing else ever reaches a command."""
    lister = SOURCES.get(identifier.partition(":")[0])
    items = lister() if lister else []
    item = next((i for i in items if i["id"] == identifier), None)
    if not item:
        raise Failure("This app is not installed any more", code="gone")
    name = item["name"]
    if name.startswith("-") or item["source"] != "appimage" and not re.fullmatch(r"[\w@.+/-]+", name, re.ASCII):
        raise Failure("The name of the package is not correct")
    # Everything of this source at the same moment, for `check` and to compare after the action
    return {**item, "all": {i["name"]: i for i in items}, "before": {i["id"]: i["name"] for i in items}}


def package_program_runs():
    for file in PROCESSES.glob("[0-9]*/comm"):
        try:
            if file.read_text(errors="replace").strip() in PACMAN_USERS:
                return True
        except OSError:  # It has just ended
            pass
    return False


def locked_database():
    if PACMAN_LOCK.exists() and not package_program_runs() and PACMAN_LOCK.exists():
        return Failure("A failure left the file %1, and it blocks changes of packages. No package manager runs now. Make sure of that, then delete the file in the terminal.",
                       str(PACMAN_LOCK), code="stale")
    return Failure("Another program installs or deletes packages now. Wait until it finishes, then try again.", code="busy")


def pacman_free():
    if PACMAN_LOCK.exists():
        raise locked_database()


def would_remove(options, names):
    """What pacman itself says: [{ name, size }]."""
    out = pacman(options, "--print", "--print-format", "%n\t%s", "--", *names)
    if out.returncode:
        raise failed(NO_LIST, "pacman", out.stderr + out.stdout)
    items = {n: int(s) for n, s in re.findall(r"^(\S+)\t(\d+)$", out.stdout, re.M)}
    if not set(names) <= set(items):
        raise failed(NO_LIST, "pacman", out.stdout)
    return items


def dependencies(name, system):
    """All of them, also those of the dependencies."""
    found, todo = set(), [name]
    while todo:
        for depend in system[todo.pop()]["depends"]:
            if depend not in found and depend != name:
                found.add(depend)
                todo.append(depend)
    return found


def check(item, way):
    """What goes together with it, and which of its dependencies stay. Fails if something of what would go has to stay."""
    if way not in WAYS:
        raise Failure("Unknown way to delete: %1", way)
    if item.get("runtime"):
        raise Failure("Flatpak apps share this runtime. When no app needs it, you can delete it on the “Storage” page.", code="needed")
    if not item["id"].startswith("pacman:"):
        if way != "keep":
            raise Failure("Unknown way to delete: %1", way)
        return {"way": way, "items": [{"name": item["name"], "size": item["size"], "app": True, "local": item.get("local", False), "optional": []}], "kept": [], "shared": 0, "system": 0}
    name, system = item["name"], item["all"]
    if item["protected"]:
        raise Failure("The system needs %1, so it stays", name, code="protected")
    if item["neededBy"]:
        raise Failure("Other packages need it: %1", ", ".join(item["neededBy"]), code="needed")
    depends = dependencies(name, system)
    sizes = would_remove("-Rs", [name])
    shared = {n for n in depends if n not in sizes and not system[n]["protected"] and set(system[n]["neededBy"]) - set(sizes)}
    if way == "all":
        # With everything that needs them. Taking an own package of the desktop along would make the desktop itself look unused:
        # what is protected stays, and because its dependencies are protected as well, nothing that stays loses anything
        going = [n for n in would_remove("-Rsc", [name, *sorted(shared)]) if n not in system or not system[n]["protected"]]
        sizes = would_remove("-R", going)  # Fails if a package that stays needs one of them
        if set(sizes) != set(going):
            raise failed(NO_LIST, "pacman", "lists differ: " + ", ".join(sorted(set(sizes) ^ set(going))))
    items = [{"name": n, "size": s, "app": system.get(n, {}).get("app", False), "local": system.get(n, {}).get("local", True),
              "optional": sorted(set(system.get(n, {}).get("optionalFor", [])) - set(sizes))} for n, s in sizes.items()]
    items.sort(key=lambda i: (i["name"] != name, not i["app"], i["name"]))
    keep = sorted(n for n in sizes if n not in system or system[n]["protected"])
    if keep:
        raise Failure("Together with it pacman would delete what the system needs: %1", ", ".join(keep), code="protected", items=items)
    if not all(re.fullmatch(r"[a-zA-Z0-9@_+][\w@.+-]*", n, re.ASCII) for n in sizes):
        raise Failure("The name of the package is not correct")
    stay = depends - set(sizes)
    kept = [{"name": n, "neededBy": sorted(set(system[n]["neededBy"]) - set(sizes))} for n in sorted(stay) if not system[n]["protected"]]
    return {"way": way, "items": items, "kept": kept, "shared": len(shared), "system": len(stay) - len(kept)}


def program_of(item):
    source = item["id"].partition(":")[0]
    return {"appimage": "gio"}.get(source, source)


def installation_flag(installation):
    return f"--{installation}" if installation in ("user", "system") else f"--installation={installation}"


def as_root(item, command):
    """npm of the system belongs to root. Otherwise the npm of the user will do."""
    return ["pkexec", NPM, *command] if not os.access(Path(item["prefix"]) / "lib/node_modules", os.W_OK) else ["npm", *command]


def remove_command(item, names):
    name, source = item["name"], item["id"].partition(":")[0]
    if source == "pacman":
        # Exactly what was confirmed, in both ways: with -s or -c pacman would work the list out once more after the password, and it
        # may be longer by then. Without them it adds nothing and refuses to take a package from under one that stays
        return ["pkexec", PACMAN, "-R", "--noconfirm", "--", *names]
    if source == "flatpak":
        return ["flatpak", "uninstall", installation_flag(item["installation"]), "-y", "--noninteractive", "--", item["ref"]]
    if source == "npm":
        return as_root(item, ["uninstall", "-g", "--prefix", item["prefix"], "--no-fund", "--no-audit", "--", name])
    if source == "uv":
        return ["uv", "tool", "uninstall", "--", name]
    return ["gio", "trash", "--", item["place"], *([item["entryFile"]] if item["entryFile"] else [])]


def update_command(item):
    name, source = item["name"], item["id"].partition(":")[0]
    if source == "flatpak":
        return ["flatpak", "update", installation_flag(item["installation"]), "-y", "--noninteractive", "--", item["ref"]]
    if source == "npm" and not item["linked"]:
        return as_root(item, ["install", "-g", "--prefix", item["prefix"], "--no-fund", "--no-audit", "--", f"{name}@latest"])
    if source == "uv":
        return ["uv", "tool", "upgrade", "--", name]
    raise Failure("This app cannot be updated separately")


def free_space(item):
    place = item.get("place") or "/usr"
    while not os.path.exists(place):
        place = os.path.dirname(place)
    disk = os.statvfs(place)
    return place, disk.f_bfree * disk.f_frsize


def execute(item, command):
    """Runs without a time limit: pacman must not be stopped, and the password may take a while."""
    if command[0] == "pkexec" and command[1] == PACMAN:
        pacman_free()
    try:
        out = subprocess.run(command, env=C, stdin=subprocess.DEVNULL, capture_output=True, text=True, errors="replace", cwd="/")
    except OSError as e:
        raise not_run(e, command[0])
    if command[0] == "pkexec" and out.returncode == 126:  # The window with the password was closed
        raise Failure("Canceled. Nothing changed.", code="cancelled")
    if command[0] == "pkexec" and out.returncode == 127:  # Not started. The program itself may have ended with this code too
        unknown = "The password was not accepted, or the window for it is not available now. Nothing changed."
        error = program_errors.explain("pkexec", out.stderr, failed=unknown)
        if error["text"] != unknown or not out.stderr.strip():
            raise Failure(error["text"], *error["args"], code="agent" if error["text"] == program_errors.NO_AGENT else "password", details=program_errors.details(out.stderr))
    if "unable to lock database" in out.stderr and program_errors.explain("pacman", out.stderr)["text"] == program_errors.PACMAN_BUSY:  # Not a disk that is read-only
        raise locked_database()
    return out


def installed_ids(item):
    if item["id"].startswith("pacman:"):
        out = pacman("-Qq")
        if out.returncode or not out.stdout.strip():  # Not the same as "nothing is installed"
            raise failed(program_errors.FAILED_PACKAGE_LIST, "pacman", out.stderr)
        return {f"pacman:{name}" for name in out.stdout.split()}
    return {i["id"] for i in SOURCES[item["id"].partition(":")[0]]()}


def remove(identifier, way, confirmed):
    item = find(identifier)
    found = check(item, way)
    items = found["items"]
    if sorted(i["name"] for i in items) != sorted(confirmed):
        raise Failure("The list of what will be deleted is different now. Look at it again.", code="changed", **found)
    place, before = free_space(item)
    out = execute(item, remove_command(item, [i["name"] for i in items]))
    left = installed_ids(item)
    lost = {name for i, name in item["before"].items() if i not in left}
    names = [i["name"] for i in items]
    kept, extra = [n for n in names if n not in lost], sorted(lost - set(names))
    if len(kept) == len(items):
        raise failed("Cannot delete the app. The details are in the journal.", program_of(item), out.stderr or out.stdout, code="failed", extra=extra)
    after = os.statvfs(place) if os.path.exists(place) else os.statvfs(HOME)
    return {"title": item["title"], "freed": after.f_bfree * after.f_frsize - before, "deleted": [n for n in names if n in lost], "kept": kept,
            "extra": extra, "trash": item["source"] == "appimage"}


def update(identifier):
    item = find(identifier)
    out = execute(item, update_command(item))
    if out.returncode:
        raise failed(NO_UPDATE, program_of(item), out.stderr or out.stdout, code="failed")
    now = find(identifier)
    return {"title": item["title"], "before": item["version"], "version": now["version"], "same": now["version"] == item["version"] and now["updated"] == item["updated"]}


def update_many(identifiers, tell):
    """Everything of one source goes with one command, so npm asks for the password once."""
    wanted, groups = set(identifiers), {}
    for source in ("flatpak", "npm", "uv"):
        if any(i.startswith(source + ":") for i in wanted):
            for item in SOURCES[source]():
                if item["id"] in wanted and not item.get("linked") and re.fullmatch(r"[\w@.+][\w@.+/-]*", item["name"], re.ASCII):
                    groups.setdefault("runtime" if item.get("runtime") else source, []).append(item)
    if not groups:
        raise Failure("There is no newer version")
    order = [group for group in ("flatpak", "runtime", "npm", "uv") if group in groups]
    tell(event="plan", groups=[{"group": group, "total": len(groups[group])} for group in order])
    done = []
    for group in order:
        tell(event="group", group=group, state="running")
        items, places, error, details = groups[group], {}, None, ""
        for item in items:  # One command for every place they are installed in
            places.setdefault(item.get("installation") or item.get("prefix") or "", []).append(item)
        for together in places.values():
            command = update_command(together[0])
            end = command.index("--") + 1
            try:
                out = execute(together[0], command[:end] + [update_command(item)[-1] for item in together])
                if out.returncode:
                    raise failed(NO_UPDATE, program_of(items[0]), out.stderr or out.stdout)
            except Failure as e:
                error, details = e.data["error"], e.data.get("details", "")
        try:
            now = {i["id"]: i for i in SOURCES[items[0]["source"]]()}
        except Failure as e:
            now, error = {}, error or e.data["error"]
        changed = [i["id"] for i in items if i["id"] in now and any(now[i["id"]][key] != i[key] for key in ("version", "updated"))]
        # Without an error the rest is the newest already
        done += changed if error else [i["id"] for i in items]
        tell(event="group", group=group, state="done", ok=error is None, updated=len(changed), total=len(items), error=error, details=details)
    return {"updated": done}


def yay_command(identifier):
    if not shutil.which("yay"):
        raise Failure("Updates from AUR need the program yay. Install it, then try again.")
    if identifier == "all":
        return ["yay", "-Sua"]
    item = find(identifier)
    if item["source"] != "aur":
        raise Failure("This app cannot be updated separately")
    # --aur: the PKGBUILD is what the user has to read, not a package of a repository with the same name
    return ["yay", "-S", "--aur", "--", item["name"]]


def terminal(identifier, line):
    yay_command(identifier)
    try:
        words = shlex.split(line)
    except ValueError:
        words = []
    if not words or not shutil.which(words[0]):
        raise Failure("Cannot open the terminal “%1”. Choose another one on the “Default apps” page.", line)
    lock, result = state_folder() / "terminal-lock", state_folder() / "terminal"
    held = lambda: is_locked(lock)
    if held():
        raise Failure("An update from AUR already runs in a terminal", code="busy")
    result.unlink(missing_ok=True)
    hold = HOLD.get(os.path.basename(words[0]))
    subprocess.Popen([*words, *([hold] if hold else []), "-e", sys.executable, "-B", str(Path(__file__).resolve()), "yay", identifier],
                     stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True, cwd=HOME)
    started, seen = time.monotonic(), False
    while not result.exists():
        if held():
            seen = True
        elif result.exists():
            break
        elif seen:  # The window was closed
            return {"finished": False}
        elif time.monotonic() - started > TERMINAL_WAIT:
            raise Failure("The terminal “%1” does not open. Try again, or choose another one on the “Default apps” page.", line)
        time.sleep(0.2)
    return {"finished": result.read_text() == "0"}


def yay(identifier):
    """Inside of the terminal. It holds the lock as long as yay works, so a second one does not start."""
    try:
        command = yay_command(identifier)
    except Failure as e:
        sys.exit(plain(e.data["error"]))
    with open(state_folder() / "terminal-lock", "a") as lock:
        if locked(lock):
            sys.exit("An update from AUR already runs in a terminal")
        signal.signal(signal.SIGINT, lambda *_: None)  # Ctrl+C is for yay
        code = subprocess.run(command).returncode
        (state_folder() / "terminal").write_text(str(code))
    sys.exit(code if code >= 0 else 1)


# --- A process of its own for an action ---

def state_folder():
    folder = Path(os.environ.get("XDG_RUNTIME_DIR") or f"/run/user/{os.getuid()}") / "quickshell-programs"
    folder.mkdir(mode=0o700, exist_ok=True)
    return folder


def locked(lock):
    try:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        return False
    except BlockingIOError:
        return True


def is_locked(file):
    with open(file, "a") as lock:
        return locked(lock)


def follow():
    """Repeats what the action writes until it is over."""
    with open(state_folder() / "log") as log, open(state_folder() / "lock", "a") as lock:
        while True:
            over = not locked(lock)  # Before the read: what it wrote last is already there
            for line in log.read().splitlines():
                print(line, flush=True)
                if '"event":"done"' in line:
                    return (state_folder() / "seen").touch()  # Only after it was printed: a closed window has not seen it
            if over:
                (state_folder() / "seen").touch()
                return emit(event="done", ok=False, code="lost", error={"text": "The action stopped before its end. Look at the list again.", "args": []})
            time.sleep(0.1)


def start(command, identifier, work):
    lock = open(state_folder() / "lock", "a")
    if locked(lock):
        raise Failure("Another action is in progress", code="busy")
    (state_folder() / "seen").unlink(missing_ok=True)
    log = open(state_folder() / "log", "w")
    # The other end is told at once what goes on, also after the window was opened again
    log.write(json.dumps({"event": "start", "command": command, "id": identifier}, separators=(",", ":")) + "\n")
    log.flush()
    if os.fork():
        lock.close()
        log.close()
        return follow()
    os.setsid()
    nothing = os.open(os.devnull, os.O_RDWR)
    for stream in (0, 1, 2):
        os.dup2(nothing, stream)
    def tell(**data):
        log.write(json.dumps(data, ensure_ascii=False, separators=(",", ":")) + "\n")
        log.flush()
    try:
        result = {"ok": True, **work(tell)}
    except Failure as e:
        result = e.data
    except BaseException as e:
        result = unexpected(e)
    try:
        tell(**{"event": "done", "command": command, "id": identifier, **result})
    finally:
        os._exit(0)


def attach():
    """The action that goes on, or the result of the last one if nobody has seen it."""
    if not (state_folder() / "log").exists():
        return
    with open(state_folder() / "lock", "a") as lock:
        if not locked(lock) and (state_folder() / "seen").exists():
            return
    follow()


def main(command, *args):
    if command == "remove":
        names = json.loads(args[2])
        return start(command, args[0], lambda _tell: remove(args[0], args[1], names))
    if command == "update":
        return start(command, args[0], lambda _tell: update(args[0]))
    if command == "update-many":
        identifiers = json.loads(args[0])
        return start(command, "all", lambda tell: update_many(identifiers, tell))
    if command == "yay":
        return yay(args[0])
    if command == "attach":
        return attach()
    if command == "list":
        result = listing(*args)
    elif command == "find-updates":
        result = find_updates()
    elif command == "check":
        result = {"id": args[0], **check(find(args[0]), args[1])}
    elif command == "where":
        item = find(args[0])
        result = {"id": args[0], **where(item["name"])}
    elif command == "terminal":
        result = terminal(*args)
    else:
        raise Failure("Unknown command: %1", command)
    emit(**{"event": "done", "ok": True, "command": command, **result})


if __name__ == "__main__":
    try:
        main(*sys.argv[1:])
    except Failure as e:
        emit(event="done", command=sys.argv[1], id=sys.argv[2] if len(sys.argv) > 2 else "", **e.data)
    except Exception as e:
        emit(event="done", **unexpected(e))
