#!/usr/bin/env python3
"""What takes up the disk and what can go, for the "Storage" page of the Settings window. Prints one JSON object per line.

storage.py cached                 the last result, at once
           scan quick | full      sizes; full also counts every folder of the home folder
           folders PATH           what the last full scan found in a folder: PATH is a JSON list of names from the home folder
           plan                   packages that go together with the chosen orphans
           clean                  removes the chosen items
           keep                   an orphan is not one any more
           wait                   returns when a cleanup of another window is over
plan, clean and keep read a line of JSON from stdin: {"ids": [...], "packages": [what plan has shown], "names": {id of an image: [its names]}}

Only identifiers come in. Every action looks for its items again, with the same code that has found them for the page, and does
nothing to one that is gone, in use or not allowed any more. Commands are lists of arguments, never lines for a shell.
Only programs of the system run as root, through pkexec. Nothing here goes online.
"""
import errno
import fcntl
import fnmatch
import glob
import json
import os
import re
import shutil
import signal
import stat
import subprocess
import sys
import tempfile
import threading
import time
import tomllib
from concurrent.futures import ThreadPoolExecutor
from urllib.parse import unquote

sys.dont_write_bytecode = True  # No __pycache__ among the files of the shell
import installed_apps  # Which packages the system needs is decided there
import program_errors as errors

# The real path: the kernel names mounts and open files by it. A home folder behind a link would look unused
HOME = os.path.realpath(os.path.expanduser("~"))


def xdg(variable, default):
    """Without links on the way. The last folder may still be one: then is_plain() refuses it"""
    path = os.environ.get(variable, "")
    parent, name = os.path.split((path if os.path.isabs(path) else f"{HOME}/{default}").rstrip("/") or "/")
    return os.path.join(os.path.realpath(parent), name) if name not in ("", ".", "..") else os.path.realpath(f"{parent}/{name}")


CACHE = xdg("XDG_CACHE_HOME", ".cache")
TRASH = xdg("XDG_DATA_HOME", ".local/share") + "/Trash"
CONFIG = xdg("XDG_CONFIG_HOME", ".config")
APP_DATA = HOME + "/.var/app"
STATE = CACHE + "/quickshell/storage.json"
PACMAN_DB = "/var/lib/pacman"
DUMPS = "/var/lib/systemd/coredump"
PROC = "/proc"
PROGRAMS = ("/usr", "/opt", "/var/lib/flatpak")
PROJECTS = [f"{HOME}/{name}" for name in ("Projects", "projects", "Developer", "dev", "src", "code", "git", "repos")]

KEEP_VERSIONS, DUMP_DAYS, JOURNAL_MB = 2, 3, 200
BIG_FOLDER = 100_000_000  # Other folders of ~/.cache are shown from this size
SMALL = 2_000_000  # Smaller folders are not kept one by one in the saved result

# Runs as root in one go, so there is one password for all of it. The text never changes, the arguments are whole numbers
ROOT_SCRIPT = r"""
export PATH=/usr/bin LC_ALL=C
[[ $1 =~ ^[0-9]+$ && $2 =~ ^[0-9]+$ && $3 =~ ^[0-9]+$ ]] || exit 1
if (( $1 )); then
    echo "@pacman-cache" >&2  # What each step says is explained on its own
    if [[ -e /var/lib/pacman/db.lck ]]; then echo "pacman-cache busy"
    else /usr/bin/paccache -rk"$1" >&2 && /usr/bin/paccache -ruk0 >&2; echo "pacman-cache $?"; fi
fi
if (( $2 )); then
    echo "@coredumps" >&2
    /usr/bin/find /var/lib/systemd/coredump -xdev -mindepth 1 -maxdepth 1 -type f -name 'core.*' -mmin +$(( $2 * 1440 )) -delete >&2
    echo "coredumps $?"
fi
if (( $3 )); then
    echo "@journal" >&2
    /usr/bin/journalctl --rotate --vacuum-size="$3M" >&2; echo "journal $?"
fi
exit 0
"""

env = dict(os.environ, LC_ALL="C", NO_COLOR="1", PATH=os.environ.get("PATH", "/usr/bin") + f":{HOME}/.bun/bin:{HOME}/.local/bin")
printing = threading.Lock()


class Failure(Exception):
    """The text is a key for Translation.tr, the page puts the arguments into %1, %2. See say() in services/Storage.qml.
    `details` are what a program or Python has said: only for the journal"""
    def __init__(self, text, *args, code="error", details=""):
        super().__init__(text)
        self.message = message(text, *args)
        self.code = "gone" if text == errors.GONE else code
        self.details = details


class Cancelled(Exception):
    """No password was given. `reason` is a Failure if the user has not refused himself"""
    def __init__(self, reason=None):
        super().__init__()
        self.reason = reason


message = errors.message


def failure(why, what):
    """`why` comes from program_errors, `what` is the raw text or the exception"""
    return Failure(why["text"], *why["args"], details=errors.details(what))


def unexpected(e, failed=errors.FAILED):
    """Which file does not exist is not known here, so "It does not exist any more" would tell nothing"""
    why = errors.of_exception(e, failed=failed)
    return failure(message(failed) if why["text"] == errors.GONE else why, e)


def emit(**data):
    line = json.dumps(data).encode() + b"\n"  # ASCII: a name of a file may hold bytes that are no text
    with printing:
        try:
            while line:
                line = line[os.write(1, line):]
        except OSError:
            pass  # The window is closed. A cleanup still goes on to its end


def run(*args, timeout=60, extra=None):
    try:
        return subprocess.run(args, env={**env, **(extra or {})}, cwd=HOME, text=True, errors="replace", capture_output=True,
                              stdin=subprocess.DEVNULL, timeout=timeout)
    except (subprocess.TimeoutExpired, OSError) as e:
        raise failure(errors.of_exception(e, args[0]), e)


def have(program):
    return shutil.which(program, path=env["PATH"]) is not None


def check(done, failed, program=None, own=True):
    """Not `own`: it is about other things than the item, so one of them that is gone says nothing about the item"""
    if done.returncode:
        said = f"{done.stderr}\n{done.stdout}"
        why = errors.explain(program or done.args[0], said, failed=failed)
        raise failure(why if own or why["text"] != errors.GONE else message(failed), f"{' '.join(done.args)[:500]}\n{said}")


def parse_size(text):
    """Of docker and flatpak: 53.15GB, 376.8kB (85%), 1.1 GB"""
    found = re.match(r"([\d.]+)\s*([kKMGT]?)B", (text or "").replace("\xa0", " "))
    return round(float(found[1]) * {"": 1, "k": 1e3, "K": 1e3, "M": 1e6, "G": 1e9, "T": 1e12}[found[2]]) if found else 0


def parse_date(text):
    """Of docker: 2026-12-24 10:22:56 +0200 EET or 2026-11-13T16:26:13+02:00"""
    found = re.match(r"(\d{4}-\d\d-\d\d)[T ](\d\d:\d\d:\d\d)", text or "")
    return int(time.mktime(time.strptime(f"{found[1]} {found[2]}", "%Y-%m-%d %H:%M:%S"))) if found else 0


# --- Files ---

def mounts():
    found = []
    with open(PROC + "/self/mountinfo", encoding="utf-8", errors="surrogateescape") as f:
        for line in f:
            left, right = line.split(" - ", 1)
            path = re.sub(r"\\(\d{3})", lambda m: chr(int(m[1], 8)), left.split()[4])
            found.append((path, right.split()[1]))
    return found


def disk_of(path):
    """Not st_dev: subvolumes of one btrfs disk differ in it"""
    path = os.path.realpath(path) + "/"
    best = max((m for m in mounts() if path.startswith(m[0].rstrip("/") + "/")), key=lambda m: len(m[0]), default=("", ""))
    return best[1]


def same_disk(path):
    return os.path.exists(path) and disk_of(path) == disk_of(HOME)


def is_plain(path):
    """A real folder, and no folder between it and the home folder is a link"""
    if not path.startswith(HOME + "/"):
        return False
    at = HOME
    for name in path[len(HOME) + 1:].split("/"):
        at += "/" + name
        try:
            if name in ("", ".", "..") or not stat.S_ISDIR(os.lstat(at).st_mode):
                return False
        except OSError:
            return False
    return True


def du(*paths, depth=0):
    """Bytes on the disk by path. A hard link counts once, other file systems do not count, links are not followed"""
    paths = [path for path in paths if os.path.isdir(path)]
    if not paths:
        return {}
    done = subprocess.run(["du", "-x0B1", f"-d{depth}", "--", *paths], env=env, stdin=subprocess.DEVNULL, capture_output=True)
    sizes = {}
    for record in done.stdout.split(b"\0"):
        size, tab, path = record.partition(b"\t")
        if tab:
            sizes[os.fsdecode(path)] = int(size)
    return sizes


def linked_elsewhere(path):
    """Bytes of files that also have a name outside of the folder (uv, bun and pnpm link them into projects): they stay on the disk"""
    done = subprocess.run(["find", path, "-xdev", "-type", "f", "-links", "+1", "-printf", "%i %n %b\n"],
                          env=env, stdin=subprocess.DEVNULL, capture_output=True)
    seen = {}
    for line in done.stdout.splitlines():
        inode, links, blocks = map(int, line.split())
        count = seen.get(inode, (0,))[0]
        seen[inode] = (count + 1, links, blocks)
    return sum(blocks * 512 for count, links, blocks in seen.values() if count < links)


def remove_child(root, name):
    """Deletes one entry of a folder that is allowed. Works from an open folder, so nothing can be swapped for a link on the way"""
    if name in ("", ".", "..") or "/" in name or not is_plain(root):
        raise Failure("The folder is a link or is outside of the home folder")
    path = f"{root}/{name}"
    folder = os.open(root, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW)
    try:
        if not stat.S_ISDIR(os.stat(name, dir_fd=folder, follow_symlinks=False).st_mode):
            os.unlink(name, dir_fd=folder)  # Of a link only the link itself
            return
        if any(mount == path or mount.startswith(path + "/") for mount, _ in mounts()):
            raise Failure("Another disk is connected inside of the folder")
        failed = []
        shutil.rmtree(name, dir_fd=folder, onexc=lambda _, __, e: failed.append(e))
        if any(isinstance(e, PermissionError) for e in failed):  # Some tools leave folders that nobody may write to
            make_writable(name, folder)
            failed = []
            shutil.rmtree(name, dir_fd=folder, onexc=lambda _, __, e: failed.append(e))
        failed = [e for e in failed if not isinstance(e, FileNotFoundError)]
        if failed:
            raise failure(errors.of_exception(failed[0], failed=errors.FAILED_FILES), "\n".join(map(str, failed[:20])))
    except OSError as e:
        raise failure(errors.of_exception(e, failed=errors.FAILED_FILES), e)
    finally:
        os.close(folder)


def make_writable(name, folder):
    for _, folders, _, at in os.fwalk(name, dir_fd=folder, follow_symlinks=False):
        own(at)
        for child in folders:
            try:
                fd = os.open(child, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW, dir_fd=at)
            except OSError:
                continue
            own(fd)
            os.close(fd)


def own(fd):
    mode = os.fstat(fd).st_mode
    if mode & 0o700 != 0o700:
        try:
            os.fchmod(fd, stat.S_IMODE(mode) | 0o700)
        except OSError:
            pass


# Folders of ~/.cache whose program may have nothing open at this moment and still needs them
BROWSERS = {"google-chrome": "chrome", "chromium": "chromium", "spotify": "spotify", "mozilla": "firefox", "BraveSoftware": "brave",
            "microsoft-edge": "msedge", "vivaldi": "vivaldi-bin", "opera": "opera", "zen": "zen-bin", "librewolf": "librewolf"}


def users_of(paths):
    """{ path: name of a running program that has something open in it }"""
    found, prefixes = {}, {path: path + "/" for path in paths}
    names = {path: BROWSERS.get(os.path.basename(path)) for path in paths}
    for pid in os.listdir(PROC):
        if not pid.isdigit() or int(pid) == os.getpid():
            continue
        base = f"{PROC}/{pid}"
        try:
            if os.stat(base).st_uid != os.getuid():
                continue
            with open(base + "/comm", encoding="utf-8", errors="replace") as f:
                name = f.read().strip()
        except OSError:
            continue
        opened = []
        for link in ("exe", "cwd"):
            try:
                opened.append(os.readlink(f"{base}/{link}"))
            except OSError:
                pass
        try:
            for fd in os.scandir(base + "/fd"):
                try:
                    opened.append(os.readlink(fd.path))
                except OSError:
                    pass
        except OSError:
            pass
        try:
            with open(base + "/maps", encoding="utf-8", errors="surrogateescape") as f:
                maps = f.read()
        except OSError:
            maps = ""
        for path, prefix in prefixes.items():
            if path not in found and (names[path] == name or prefix in maps or any(o == path or o.startswith(prefix) for o in opened)):
                found[path] = name
    return found


# --- What can be cleaned. Each source gives items: { id, group: safe | check, title or name, size, … }; `act` stays here ---

def item(id, group, act, **fields):
    return {"id": id, "group": group, "act": act, **fields}


def pacman_busy():
    return os.path.exists(PACMAN_DB + "/db.lck")


def is_repository():
    """The folder with packages is also a repository of its own (file:// in pacman.conf): paccache would take packages out of it"""
    done = run("pacman-conf") if have("pacman-conf") else None
    if not done or done.returncode:
        return True
    values = lambda key: re.findall(rf"(?m)^{key}\s*=\s*(.+?)/*$", done.stdout)
    folders = [os.path.realpath(path) for path in values("CacheDir") or ["/var/cache/pacman/pkg"]]
    own = [os.path.realpath(unquote(url[len("file://"):])) for url in values("Server") if url.startswith("file://")]
    return any(path == folder or path.startswith(folder + "/") for path in own for folder in folders)


def system_items(measure=True):
    items = []
    if have("paccache"):
        files = set()  # A version of a removed package may be in both lists
        for option in (f"-dvvk{KEEP_VERSIONS}", "-dvvuk0"):
            files.update(line for line in run("paccache", option).stdout.splitlines() if line.startswith("/"))
        size = sum(size_of(path) for path in files)
        if files:
            items.append(item("pacman-cache", "safe", None, title="Package cache", size=size, root=True,
                              blocked=message("pacman uses this folder as a repository") if is_repository() else None,
                              note=message("The two latest versions of each installed package stay. Of packages that are not installed, all versions are deleted.")))
    try:
        old = [e.stat(follow_symlinks=False) for e in os.scandir(DUMPS) if e.name.startswith("core.") and e.is_file(follow_symlinks=False)]
    except OSError:
        old = []
    old = [s.st_blocks * 512 for s in old if time.time() - s.st_mtime > DUMP_DAYS * 86400 + 60]
    if old:
        items.append(item("coredumps", "safe", None, title="Crash reports", size=sum(old), root=True, lasting=True,
                          note=message("Older than %1 days: %2. They are deleted for good.", DUMP_DAYS, len(old))))
    if have("journalctl"):
        found = re.search(r"take up ([\d.]+)([BKMGT])", run("journalctl", "--disk-usage").stdout)
        size = float(found[1]) * 1024 ** "BKMGT".index(found[2]) - JOURNAL_MB * 1024 ** 2 if found else 0
        if size > 1024 ** 2:
            items.append(item("journal", "safe", None, title="System journal", size=int(size), root=True, lasting=True,
                              note=message("The latest %1 MB stay. Older records are deleted for good.", JOURNAL_MB)))
    return items


def size_of(path):
    try:
        return os.lstat(path).st_blocks * 512
    except OSError:
        return 0


# id, title, folder, command of the tool itself. Without a command, or without the tool, the folder goes
def tools():
    return [
        ("uv", "uv cache", CACHE + "/uv", ["uv", "cache", "clean"], {"UV_CACHE_DIR": CACHE + "/uv", "UV_LOCK_TIMEOUT": "10"}),
        ("npm", "npm cache", HOME + "/.npm/_cacache", ["npm", "cache", "clean", "--force"],
         {"npm_config_cache": HOME + "/.npm", "npm_config_update_notifier": "false"}),
        ("pnpm", "pnpm store", HOME + "/.local/share/pnpm/store", ["pnpm", "store", "prune", "--store-dir", HOME + "/.local/share/pnpm/store"],
         {"npm_config_manage_package_manager_versions": "false", "COREPACK_ENABLE_NETWORK": "0"}),
        ("bun", "bun cache", HOME + "/.bun/install/cache", None, {}),  # Its own command wants a project
        ("go-build", "Go build cache", CACHE + "/go-build", ["go", "clean", "-cache"], {"GOCACHE": CACHE + "/go-build", "GOTOOLCHAIN": "local"}),
        ("pip", "pip cache", CACHE + "/pip", None, {}),
        ("yay", "yay cache", CACHE + "/yay", None, {}),
        ("thumbnails", "Thumbnails", CACHE + "/thumbnails", None, {}),
    ]


def uv_links():
    """uv puts links to its cache into projects instead of copies: without the cache they stop working"""
    if env.get("UV_LINK_MODE") == "symlink":
        return True
    for path in (os.environ.get("UV_CONFIG_FILE"), CONFIG + "/uv/uv.toml", "/etc/uv/uv.toml"):
        try:
            with open(path or "", "rb") as f:
                settings = tomllib.load(f)
        except FileNotFoundError:
            continue
        except (OSError, ValueError):
            return True  # Not known, so rather yes
        if "symlink" in (settings.get("link-mode"), settings.get("pip", {}).get("link-mode") if isinstance(settings.get("pip"), dict) else None):
            return True
    return False


def not_in_use(path):
    """Asked right before every removal: minutes may have gone by since the list was made, for the password alone"""
    program = users_of([path]).get(path)
    if program:
        raise Failure("In use by %1. Quit it first.", program)


def remove_unused(path):
    not_in_use(path)
    remove_child(*os.path.split(path))


def clean_tool(id, folder, command, extra):
    if id == "uv" and uv_links():
        raise Failure("Projects use these files through links and stop working without them")
    if not command:
        return remove_unused(folder)
    not_in_use(folder)
    check(run(*command, timeout=900, extra=extra), errors.FAILED_CACHE)


def keeps_history(path):
    """Of the editors of JetBrains and Android Studio: the only copy of earlier versions of files"""
    return any(glob.glob(f"{glob.escape(path)}/{deep}LocalHistory") for deep in ("", "*/", "*/*/"))


def cache_folders():
    """All that counts as cache, the home folder and the system. The order is the one of the full scan"""
    return [path for path in dict.fromkeys([CACHE, *(folder for _, _, folder, _, _ in tools())])
            if is_plain(path) and not (path != CACHE and path.startswith(CACHE + "/"))]


def cache_items(measure=True):
    if not is_plain(CACHE):
        return []
    known = {folder for _, _, folder, _, _ in tools()} | {CACHE + "/quickshell"}
    others = [e.path for e in os.scandir(CACHE) if e.is_dir(follow_symlinks=False) and e.path not in known and readable_name(e.name)]
    present = [tool for tool in tools() if is_plain(tool[2])]
    sizes = {}
    if measure:
        sizes = du(CACHE, depth=1) | du(*(folder for _, _, folder, _, _ in present if not folder.startswith(CACHE + "/")))
        others = [path for path in others if sizes.get(path, 0) >= BIG_FOLDER]
    used = users_of([*others, *(folder for _, _, folder, _, _ in present)])
    items = []
    for id, title, folder, command, extra in present:
        size, stays = sizes.get(folder, 0), False
        if measure and id in ("uv", "bun", "pnpm"):
            outside = linked_elsewhere(folder)
            size, stays = max(0, size - outside), outside > 0
        if command and not have(command[0]):
            command = None
            if id == "pnpm":  # Only pnpm can tell which of its files no project needs
                continue
        if measure and size < 1_000_000:
            continue
        linked = id == "uv" and uv_links()
        act = lambda id="linked" if linked else id, folder=folder, command=command, extra=extra: clean_tool(id, folder, command, extra)
        about = message("Projects use these files through links and stop working without them") if linked \
            else message("Without files that projects still use") if stays else None
        # Another id: who has confirmed the safe one has not confirmed this one
        items.append(item("cache:uv" if linked else id, "check" if linked else "safe", act, title=title, size=size, path=folder, kind="cache" if linked else None,
                          blocked=in_use(used.get(folder)), note=about))
    for path in others:
        history = keeps_history(path)
        items.append(item("cache:" + os.path.basename(path), "check", lambda path=path: remove_unused(path), kind="cache", name=os.path.basename(path),
                          size=sizes.get(path, 0), date=int(os.lstat(path).st_mtime), blocked=in_use(used.get(path)), history=history or None,
                          note=message("Not only cache: also the history of changes of your files (Local History)") if history else None))
    return items


def in_use(program):
    return message("In use by %1. Quit it first.", program) if program else None


def readable_name(name):
    try:
        name.encode()
        return True
    except UnicodeEncodeError:
        return False


def trash_items(measure=True):
    count = 0
    if is_plain(TRASH):
        for part in ("files", "info"):
            if is_plain(f"{TRASH}/{part}"):
                count = max(count, len(os.listdir(f"{TRASH}/{part}")))
    if not count:
        return []
    return [item("trash", "check", empty_trash, title="Trash", kind="trash", size=du(TRASH).get(TRASH, 0) if measure else 0,
                 note=message("Items: %1", count))]


def empty_trash():
    failed = None
    for part in ("files", "info"):  # What fails keeps its record, or it could not be restored
        folder = f"{TRASH}/{part}"
        for name in os.listdir(folder) if is_plain(folder) else []:
            if part == "info" and os.path.lexists(f"{TRASH}/files/{name.removesuffix('.trashinfo')}"):
                continue
            try:
                remove_child(folder, name)
            except Failure as e:
                failed = failed or e
    if failed:
        raise failed


# --- Packages ---

def protected():
    """The system, this desktop and all they depend on. A failure, not an empty list, when that cannot be found out"""
    try:
        return installed_apps.protected(installed_apps.packages())
    except installed_apps.Failure as e:
        why = e.data["error"]
        if why["args"] and why["text"] not in vars(errors).values():  # The arguments may be what a program has said
            raise Failure(errors.FAILED_PACKAGE_LIST, details=errors.details(e.data.get("details") or str(why)))
        raise Failure(why["text"], *why["args"], details=e.data.get("details", ""))


def package_items(measure=True):
    if not have("pacman"):
        return []
    done = run("pacman", "-Qtdq")
    if done.returncode and "error" in done.stderr:  # Without any orphans it fails too, but in silence
        check(done, errors.FAILED_PACKAGE_LIST)
    names = done.stdout.split()
    if not names:
        return []
    keep = protected()
    items = []
    for block in run("pacman", "-Qi", "--", *names).stdout.strip().split("\n\n"):
        fields = dict(re.findall(r"(?m)^(\S[^:]*?)\s*: (.*)$", block))
        name = fields.get("Name")
        if name not in names:
            continue
        size = re.match(r"([\d.]+) ([KMGT]?)iB", fields.get("Installed Size", ""))
        try:
            date = int(time.mktime(time.strptime(fields.get("Install Date", ""), "%a %b %d %H:%M:%S %Y")))
        except ValueError:
            date = 0
        items.append(item("orphan:" + name, "check", None, kind="orphan", name=name, detail=fields.get("Description", ""), root=True, date=date,
                          size=int(float(size[1]) * 1024 ** " KMGT".index(size[2] or " ")) if size else 0,
                          blocked=message("The system needs this package") if name in keep else None))
    return items


def chosen_orphans(ids):
    current = {i["id"]: i for i in package_items()}
    for id in ids:
        if id not in current:
            raise Failure("%1 is needed now or is not installed any more", id.partition(":")[2], code="changed")
        if current[id]["blocked"]:
            raise Failure("The system needs %1", current[id]["name"])
    return [current[id]["name"] for id in ids]


def removal(names):
    """Everything that `pacman -Rs` would remove"""
    done = run("pacman", "-Rsp", "--print-format", "%n", "--", *names)
    check(done, errors.FAILED_PACKAGES)
    packages = sorted(done.stdout.split())
    needed = sorted(set(packages) & protected())
    if needed:
        raise Failure("The system needs %1", ", ".join(needed))
    if not set(names) <= set(packages):
        raise Failure("The list of packages is different now. Look at it again.", code="changed")
    return packages


def pacman_as_root(*args, failed):
    if pacman_busy():
        raise Failure(errors.PACMAN_BUSY, code="busy")
    check(as_root("/usr/bin/pacman", *args), failed, "pacman")


def as_root(*command):
    try:
        done = subprocess.run(["pkexec", *command], env=env, cwd=HOME, stdin=subprocess.DEVNULL, capture_output=True, text=True, errors="replace")
    except OSError as e:
        raise failure(errors.of_exception(e, "pkexec"), e)
    if done.returncode in (126, 127):  # No password was given
        why = errors.explain("pkexec", done.stderr, failed=errors.CANCELED if done.returncode == 126 else errors.FAILED)
        raise Cancelled(None if why["text"] == errors.CANCELED else failure(why, done.stderr))
    return done


# --- Docker ---

def docker_state():
    """The address of the daemon of this computer, or why there is none. Asking a sleeping one through its socket would start it"""
    if not have("docker"):
        return None, "absent"
    host = os.environ.get("DOCKER_HOST") or run("docker", "context", "inspect", "--format", "{{.Endpoints.docker.Host}}").stdout.strip()
    if not host.startswith("unix://"):
        return None, "remote" if host else "absent"
    path = host[len("unix://"):]
    scope = [] if path in ("/var/run/docker.sock", "/run/docker.sock") else ["--user"] if path.startswith("/run/user/") else None
    if scope is not None and run("systemctl", *scope, "is-active", "docker.service").stdout.strip() != "active":
        return None, "stopped"
    if scope is None and docker(host, "info", "--format", "{{.Name}}", timeout=20).stdout.strip() != os.uname().nodename:
        return None, "remote"  # A socket of its own may lead to a server, through ssh for example
    return host, "running"


def docker(host, *args, timeout=300):
    # Its own builder: another one may be chosen for buildx, with a cache of its own
    return run("docker", *args, timeout=timeout, extra={"DOCKER_HOST": host, "BUILDX_BUILDER": "default"})


def docker_lines(host, *args):
    done = docker(host, *args)
    check(done, errors.FAILED_DOCKER_LIST)
    return [json.loads(line) for line in done.stdout.splitlines() if line.strip()]


def docker_items(measure=True, facts=None):
    """`facts` gets the state of docker and what it takes"""
    facts = {} if facts is None else facts
    host, facts["state"] = docker_state()
    if not host:
        return []
    with ThreadPoolExecutor(2) as pool:
        totals = pool.submit(docker_lines, host, "system", "df", "--format", "json")
        details = docker_lines(host, "system", "df", "-v", "--format", "json")[0]
        totals = {row["Type"]: row for row in totals.result()}
    size = lambda kind, key="Size": parse_size(totals.get(kind, {}).get(key))
    cache = size("Build Cache", "Reclaimable")  # Its other parts are layers of images
    root = docker(host, "info", "--format", "{{.DockerRootDir}}").stdout.strip()
    facts["size"] = size("Images") + size("Containers") + size("Local Volumes") + cache if root and same_disk(root) else 0
    facts["root"] = root

    items = []
    if cache > 1_000_000:
        items.append(item("docker-build-cache", "safe", lambda: check(docker(host, "builder", "prune", "--all", "--force", timeout=900), errors.FAILED_CACHE),
                          title="Docker build cache", size=cache))
    unnamed = {row["ID"] for row in docker_lines(host, "images", "--filter", "dangling=true", "--no-trunc", "--format", "json")}
    names = {}  # `system df` tells only one of them
    for row in docker_lines(host, "images", "--no-trunc", "--format", "json"):
        if "<none>" not in (row["Repository"], row["Tag"]):
            names.setdefault(row["ID"], set()).add(f"{row['Repository']}:{row['Tag']}")
    images = {}
    for row in details.get("Images") or []:
        images.setdefault(row["ID"], {"names": sorted(names.get(row["ID"], ())), "size": parse_size(row["UniqueSize"]), "date": parse_date(row["CreatedAt"]),
                                      "used": row["Containers"] != "0"})
    loose = [image for id, image in images.items() if id in unnamed and not image["used"]]
    if loose:
        items.append(item("docker-dangling", "safe", lambda: check(docker(host, "image", "prune", "--force", timeout=900), errors.FAILED_IMAGE),
                          title="Docker images without a name", size=sum(i["size"] for i in loose), least=True, note=message("Images: %1", len(loose))))
    for id, image in images.items():
        if image["used"] or id in unnamed or not re.fullmatch(r"sha256:[0-9a-f]{64}", id):
            continue
        items.append(item("image:" + id, "check", lambda id=id, names=image["names"]: remove_image(host, id, names), kind="image", least=True,
                          names=image["names"], name=", ".join(image["names"]) or id[7:19], size=image["size"], date=image["date"]))
    for row in details.get("Containers") or []:
        if row["State"] in ("exited", "created", "dead") and re.fullmatch(r"[0-9a-f]{12,64}", row["ID"]):
            items.append(item("container:" + row["ID"], "check", lambda id=row["ID"]: check(docker(host, "rm", id), errors.FAILED_CONTAINER), kind="container",
                              name=row["Names"], detail=row["Image"], size=parse_size(row["Size"]), date=parse_date(row["CreatedAt"])))
    volumes = [row for row in details.get("Volumes") or [] if row["Links"] == "0" and re.fullmatch(r"[a-zA-Z0-9][\w.-]*", row["Name"], re.ASCII)]
    dates = {}
    if measure and volumes:
        done = docker(host, "volume", "inspect", *(row["Name"] for row in volumes))
        try:
            dates = {volume["Name"]: parse_date(volume.get("CreatedAt")) for volume in json.loads(done.stdout)}
        except ValueError:
            pass
    for row in volumes:
        unnamed_volume = re.fullmatch(r"[0-9a-f]{64}", row["Name"]) is not None
        items.append(item("volume:" + row["Name"], "check", lambda name=row["Name"]: check(docker(host, "volume", "rm", name), errors.FAILED_VOLUME), kind="volume",
                          name=row["Name"][:12] if unnamed_volume else row["Name"], size=parse_size(row["Size"]), date=dates.get(row["Name"], 0),
                          note=message("Without a name. Can contain a database.") if unnamed_volume else message("Can contain a database")))
    return items


def remove_image(host, id, names):
    """By its names: docker refuses an ID that has several. They go one after another, so all is checked before the first one"""
    done = docker(host, "image", "inspect", "--format", "{{json .RepoTags}}", id)
    check(done, errors.FAILED_IMAGE)
    if sorted(json.loads(done.stdout or "null") or []) != names or not all(re.fullmatch(r"[a-zA-Z0-9][\w./:-]*", name, re.ASCII) for name in names):
        raise Failure(errors.IMAGE_NAMES, code="changed")
    containers = docker(host, "ps", "--all", "--quiet", "--no-trunc")
    check(containers, errors.FAILED_IMAGE, own=False)
    if containers.stdout.split():
        used = docker(host, "container", "inspect", "--format", "{{.Image}}", *containers.stdout.split())
        check(used, errors.FAILED_IMAGE, own=False)
        if id in used.stdout.split():
            raise Failure("A container uses it now")
    check(docker(host, "rmi", *(names or [id])), errors.FAILED_IMAGE)


# --- Flatpak ---

def flatpak_list(*args):
    done = run("flatpak", "list", *args)
    check(done, errors.FAILED_FLATPAK_LIST)  # An empty answer would make every app look removed
    return [line.split("\t") for line in done.stdout.splitlines() if line.strip()]


def remove_app_data(path):
    if os.path.basename(path) in [row[0].strip() for row in flatpak_list("--app", "--columns=application,runtime")]:
        raise Failure("The app is installed again")
    remove_unused(path)


def flatpak_items(measure=True):
    if not have("flatpak"):
        return []
    rows = flatpak_list("--app", "--columns=application,runtime")
    runtimes = flatpak_list("--runtime", "--user", "--columns=ref,size")
    installed, needed = {row[0].strip() for row in rows}, {row[1].strip() for row in rows if len(row) > 1}
    pins = [line.strip().removeprefix("runtime/") for line in run("flatpak", "pin", "--user").stdout.splitlines()]
    unused = 0
    for ref, size in (row for row in runtimes if len(row) == 2):
        ref = ref.strip().removeprefix("runtime/")
        if re.search(r"\.(Platform|Sdk)$", ref.split("/")[0]) and ref not in needed and not any(fnmatch.fnmatchcase(ref, pin) for pin in pins):
            unused += parse_size(size)
    items = []
    if unused:
        items.append(item("flatpak-unused", "safe", lambda: check(run("flatpak", "uninstall", "--user", "--unused", "--assumeyes", "--noninteractive", timeout=900), errors.FAILED_PACKAGES),
                          title="Unused Flatpak runtimes", size=unused, least=True))
    if is_plain(APP_DATA):
        left = [e.path for e in os.scandir(APP_DATA) if e.is_dir(follow_symlinks=False) and e.name not in installed and re.fullmatch(r"[\w.-]+", e.name, re.ASCII)]
        sizes, used = du(*left) if measure else {}, users_of(left)
        for path in left:
            if measure and sizes.get(path, 0) < 1_000_000:
                continue
            items.append(item("app-data:" + os.path.basename(path), "check", lambda path=path: remove_app_data(path), kind="app-data",
                              name=os.path.basename(path), size=sizes.get(path, 0), date=int(os.lstat(path).st_mtime), blocked=in_use(used.get(path))))
    return items


SOURCES = {"system": system_items, "caches": cache_items, "docker": docker_items, "packages": package_items, "flatpak": flatpak_items, "trash": trash_items}

NOT_READ = {"docker": errors.FAILED_DOCKER_LIST, "packages": errors.FAILED_PACKAGE_LIST, "flatpak": errors.FAILED_FLATPAK_LIST}


def find(name, **options):
    """Items of a source, or a Failure whatever has happened: the other sources still have something to tell"""
    failed = NOT_READ.get(name, "Cannot find what can be cleaned. The details are in the journal.")
    try:
        return SOURCES[name](**options)
    except Failure as e:
        raise Failure(failed, details=e.details) if e.code == "gone" else e  # Something went away while it was looked at
    except Exception as e:
        raise unexpected(e, failed)


def source_of(id):
    kind = id.partition(":")[0]
    return {"pacman-cache": "system", "coredumps": "system", "journal": "system", "orphan": "packages", "image": "docker", "container": "docker",
            "volume": "docker", "docker-build-cache": "docker", "docker-dangling": "docker", "flatpak-unused": "flatpak", "app-data": "flatpak",
            "trash": "trash"}.get(kind, "caches")


def shown(items):
    order = sorted(items, key=lambda i: (-i["size"], i.get("name") or i.get("title")))
    return [{key: value for key, value in i.items() if key != "act" and value is not None} for i in order]


# --- The saved result ---

def load():
    """Only what has the right shape: the page and the scan must work with any file"""
    number = lambda value: isinstance(value, (int, float)) and not isinstance(value, bool)
    numbers = lambda value: isinstance(value, list) and all(map(number, value))
    texts = lambda value: isinstance(value, list) and all(isinstance(text, str) for text in value)
    try:
        with open(STATE, encoding="utf-8") as f:
            saved = json.load(f, parse_constant=lambda _: 0)
    except (OSError, ValueError, RecursionError):
        return {}
    if not isinstance(saved, dict) or saved.get("version") != 1:
        return {}
    good = {key: saved[key] for key in ("at", "treeAt") if number(saved.get(key))}
    if isinstance(saved.get("docker"), str):
        good["docker"] = saved["docker"]
    if isinstance(saved.get("items"), dict):
        fits = lambda i: isinstance(i, dict) and isinstance(i.get("id"), str) and number(i.get("size")) and isinstance(i.get("name", i.get("title")), str)
        good["items"] = {source: [i for i in items if fits(i)] for source, items in saved["items"].items() if source in SOURCES and isinstance(items, list)}
    if isinstance(saved.get("categories"), dict):
        good["categories"] = {key: value for key, value in saved["categories"].items()
                              if (numbers(value) if key == "home" else isinstance(value, str) if key == "dockerRoot" else number(value))}
    tree = saved.get("tree")
    if isinstance(tree, dict) and isinstance(tree.get("nodes"), dict) and texts(tree.get("denied")) and "" in tree["nodes"] and "treeAt" in good \
            and all(isinstance(node, list) and len(node) == 2 and number(node[0]) and texts(node[1]) for node in tree["nodes"].values()):
        good["tree"] = tree
    return good


def save(saved):
    try:
        os.makedirs(os.path.dirname(STATE), exist_ok=True)
        fd, path = tempfile.mkstemp(dir=os.path.dirname(STATE), prefix=".storage.")
        try:
            with os.fdopen(fd, "w", encoding="utf-8") as f:
                json.dump({**saved, "version": 1}, f)
            os.replace(path, STATE)
        except BaseException:
            os.unlink(path)
            raise
    except OSError:
        pass  # A full disk is the very reason to be here, and the result can be counted again


def disk():
    s = os.statvfs(HOME)
    return {"total": s.f_blocks * s.f_frsize, "used": (s.f_blocks - s.f_bfree) * s.f_frsize, "free": s.f_bavail * s.f_frsize}


def rows(tree, names):
    """Rows of one folder: { name, size, open: has rows of its own, denied }"""
    path = "/".join(names)
    node = tree["nodes"].get(path)
    if node is None:
        raise Failure("The folder is not in the last result")
    total, children = node
    prefix = path + "/" if path else ""
    found = [{"name": name, "size": tree["nodes"][prefix + name][0], "open": True} for name in children if prefix + name in tree["nodes"]]
    denied = [d[len(prefix):] for d in tree["denied"] if d.startswith(prefix) and d != path and "/" not in d[len(prefix):]]
    listed = {row["name"]: row for row in found}
    for name in denied:
        if name in listed:
            listed[name].update(denied=True, open=False)
        else:
            found.append({"name": name, "size": 0, "denied": True, "open": False})
    found.sort(key=lambda row: -row["size"])
    return {"path": names, "size": total, "rows": found, "rest": max(0, total - sum(row["size"] for row in found))}


def cached():
    saved = load()
    emit(event="disk", disk=disk())
    for source, items in saved.get("items", {}).items():
        emit(event="items", source=source, items=items)
    emit(event="docker", state=saved.get("docker", "absent"))
    emit(event="categories", categories=saved.get("categories", {}))
    if "tree" in saved:
        emit(event="folders", at=saved["treeAt"], home=HOME, **rows(saved["tree"], []))
    return {"at": saved.get("at", 0), "treeAt": saved.get("treeAt", 0), "busy": is_locked()}


# --- The scan ---

def unquoted(text):
    """A name as `du` writes it into its messages: 'a b', "it's" or 'a'$'\\n''b'"""
    def part(found):
        coded, plain, double, one = found.groups()
        if coded is None:
            return os.fsencode(plain if plain is not None else re.sub(r'\\(["\\$`])', r"\1", double) if double is not None else one)
        letters = {"n": b"\n", "t": b"\t", "r": b"\r", "a": b"\a", "b": b"\b", "f": b"\f", "v": b"\v"}
        return re.sub(rb"\\([0-7]{3}|.)", lambda m: bytes([int(m[1], 8)]) if len(m[1]) == 3 else letters.get(m[1].decode("latin1"), m[1]), os.fsencode(coded))
    return os.fsdecode(b"".join(map(part, re.finditer(r"""\$'((?:[^'\\]|\\.)*)'|'([^']*)'|"((?:[^"\\]|\\.)*)"|\\?(.)""", text))))


def count_home(categories, expected):
    """The home folder with one `du`. The caches go first: a file that a project shares with a cache counts there, as in a quick scan"""
    caches, flatpak = cache_folders(), HOME + "/.local/share/flatpak"
    kinds = [("cache", tuple(c + "/" for c in caches)), ("programs", (flatpak + "/",)), ("projects", tuple(p + "/" for p in PROJECTS))]
    docker_root = categories.get("dockerRoot") or ""
    counted = {"cache": 0, "programs": 0, "projects": 0, "files": 0}
    waiting, nodes, top, total, shown_at = {}, {}, {}, 0, time.monotonic()
    with os.fdopen(os.memfd_create("du"), "w+b") as said:  # Not a file: the disk may be full
        proc = subprocess.Popen(["du", "-x0SB1", "--", *caches, HOME], env={**env, "LC_ALL": "C.UTF-8"}, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=said)
        left = b""
        while chunk := proc.stdout.read1(1 << 20):
            *records, left = (left + chunk).split(b"\0")
            for record in records:
                size, _, path = record.partition(b"\t")
                size, path = int(size), os.fsdecode(path)
                slashed = path + "/"
                counted[next((kind for kind, prefixes in kinds if slashed.startswith(prefixes)), "files")] += size
                if docker_root and slashed.startswith(docker_root + "/"):
                    counted["files"] -= size  # Docker has told about these itself
                total += size
                name = path[len(HOME) + 1:].partition("/")[0]
                if name:
                    top[name] = top.get(name, 0) + size
                # `du` tells about a folder after all that is in it
                own, children = waiting.pop(path, (0, []))
                own += size
                if path == HOME or own >= SMALL:
                    nodes[path[len(HOME) + 1:]] = [own, [child for _, child in sorted(children, reverse=True)]]
                if path != HOME:
                    parent, _, name = path.rpartition("/")
                    above = waiting.setdefault(parent, (0, []))
                    if own >= SMALL:
                        above[1].append((own, name))
                    waiting[parent] = (above[0] + own, above[1])
            if time.monotonic() - shown_at > 0.5:
                shown_at = time.monotonic()
                largest = sorted(top.items(), key=lambda t: -t[1])[:12]
                emit(event="progress", counted=total, expected=expected, files=counted["files"], projects=counted["projects"],
                     rows=[{"name": n, "size": s, "open": False} for n, s in largest if s >= SMALL])
        proc.wait()
        said.seek(0)
        text = said.read().decode("utf-8", "surrogateescape")
    found = [unquoted(name) for name in re.findall(r"(?m)^du: cannot (?:read directory|access) (.*): (?!No such file)", text)]
    denied = [path[len(HOME) + 1:] for path in found if path.startswith(HOME + "/")]
    return counted, {"nodes": nodes, "denied": denied}


def scan(full):
    os.nice(19)
    if have("ionice"):
        run("ionice", "-c3", "-p", str(os.getpid()))
    os.setpgid(0, 0)

    def stop(*_):  # Takes `du` and docker along
        signal.signal(signal.SIGTERM, signal.SIG_DFL)
        os.killpg(0, signal.SIGTERM)

    signal.signal(signal.SIGTERM, stop)
    saved = load()
    started = int(time.time())
    categories, facts = dict(saved.get("categories", {})), {}
    result = {"items": saved.get("items", {}), "docker": "absent"}
    emit(event="disk", disk=disk())

    def source(name):
        items = []
        try:
            items = find(name, **({"facts": facts} if name == "docker" else {}))
        except Failure as e:
            emit(event="problem", source=name, error=e.message, details=e.details)
            if name == "docker":
                facts["state"] = "failed"
        result["items"][name] = shown(items)
        emit(event="items", source=name, items=result["items"][name])
        if name == "docker":
            result["docker"] = facts["state"]
            categories.update(docker=facts.get("size", 0), dockerRoot=facts.get("root", ""))
            emit(event="docker", state=facts["state"])

    def programs():
        categories["system programs"] = sum(du(*(p for p in PROGRAMS if same_disk(p))).values())

    def caches():
        folders = [*cache_folders(), *(["/var/cache"] if same_disk("/var/cache") else [])]
        categories["cache"] = sum(du(*folders).values())

    with ThreadPoolExecutor(8) as pool:
        jobs = [pool.submit(source, name) for name in SOURCES] + [pool.submit(caches)]
        if full or "system programs" not in categories:
            jobs.append(pool.submit(programs))
        for job in jobs:
            job.result()
    emit(event="categories", categories=categories)
    save({**saved, **result, "categories": categories, "at": started})  # Counting the folders may be canceled
    if full:
        counted, tree = count_home(categories, sum(saved.get("categories", {}).get("home", [])))
        categories.update(home=list(counted.values()), files=counted["files"], projects=counted["projects"], **{"home programs": counted["programs"]})
        result.update(tree=tree, treeAt=started)
        emit(event="categories", categories=categories)
        emit(event="folders", at=started, home=HOME, **rows(tree, []))
    save({**saved, **result, "categories": categories, "at": started})
    emit(event="disk", disk=disk())
    return {"at": started, "full": full}


# --- The cleanup ---

class OpenFolder:
    """open() does not take folders"""
    def __init__(self, path):
        self.fd = os.open(path, os.O_RDONLY | os.O_DIRECTORY)

    def fileno(self):
        return self.fd

    def __enter__(self):
        return self

    def __exit__(self, *_):
        os.close(self.fd)


def lock_file():
    folder = os.environ.get("XDG_RUNTIME_DIR") or CACHE
    try:
        return open(folder + "/quickshell-storage.lock", "a")
    except OSError as e:  # The disk is full: the folder itself can be locked as well
        if e.errno not in (errno.ENOSPC, errno.EDQUOT):
            raise
        return OpenFolder(folder)


def lock():
    f = lock_file()
    try:
        fcntl.flock(f, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        raise Failure("Another cleanup is not finished", code="busy")
    return f


def is_locked():
    try:
        with lock():
            return False
    except (Failure, OSError):
        return True


def wait():
    with lock_file() as f:
        fcntl.flock(f, fcntl.LOCK_SH)
    return {}


def detached(work):
    """Closing the window kills this process, but not the one that works: it has a session of its own"""
    read, write = os.pipe()
    if os.fork():
        os.close(write)
        told = b""
        while chunk := os.read(read, 65536):
            told = (told + chunk)[-65536:]
            os.write(1, chunk)
        os.wait()
        if b'"event": "end"' not in told[told.rstrip(b"\n").rfind(b"\n") + 1:]:  # It was killed
            if told and not told.endswith(b"\n"):
                os.write(1, b"\n")
            emit(event="end", ok=False, code="error", error=message("The cleanup stopped before its end. Look at the list again."))
        return
    os.close(read)
    os.setsid()
    os.dup2(write, 1)
    os.close(write)
    for number in (signal.SIGTERM, signal.SIGHUP, signal.SIGINT, signal.SIGPIPE):
        signal.signal(number, signal.SIG_IGN)
    finish(work)
    os._exit(0)


def root_steps(ids):
    """Of the system items, with one password: { id: None or Failure }"""
    done = as_root("/usr/bin/bash", "-c", ROOT_SCRIPT, "storage", *(str(value if id in ids else 0) for id, value in
                   (("pacman-cache", KEEP_VERSIONS), ("coredumps", DUMP_DAYS), ("journal", JOURNAL_MB))))
    codes = dict(line.split(" ", 1) for line in done.stdout.splitlines() if " " in line)
    said = re.split(r"(?m)^@(\S+)\n", done.stderr)
    said = dict(zip(said[1::2], said[2::2]))

    def outcome(id, program, failed):
        if codes.get(id) == "0":
            return None
        if codes.get(id) == "busy":
            return Failure(errors.PACMAN_BUSY)
        return failure(errors.explain(program, said.get(id), failed=failed), said.get(id, done.stderr))

    steps = {"pacman-cache": ("pacman", errors.FAILED_CACHE), "coredumps": (None, errors.FAILED_FILES), "journal": ("journalctl", errors.FAILED_FILES)}
    return {id: outcome(id, *steps[id]) for id in ids}


def clean(ids, packages, names):
    before = disk()["free"]
    results = []
    freed_files = 0

    written = set()

    def tell(id, state, error=None):
        """`error` is a Failure or a message. The same details of many items are written down once"""
        results.append(state)
        details = getattr(error, "details", "")
        emit(event="step", id=id, state=state, **({"error": getattr(error, "message", error)} if error else {}),
             **({"details": details} if details and details not in written else {}))
        written.add(details)

    ids = list(dict.fromkeys(ids))
    current, broken = {}, {}
    for name in dict.fromkeys(map(source_of, ids)):
        try:
            current.update((i["id"], i) for i in find(name, measure=False))
        except Failure as e:
            broken[name] = e
    allowed = []
    for id in ids:
        if source_of(id) in broken:
            tell(id, "failed", broken[source_of(id)])
        elif id not in current:
            tell(id, "skipped", message("It does not exist any more, or something uses it now"))
        elif current[id].get("blocked"):
            tell(id, "failed", current[id]["blocked"])
        elif id.startswith("image:") and current[id]["names"] != sorted(names.get(id, [])):  # Only what was confirmed
            tell(id, "failed", message(errors.IMAGE_NAMES))
        else:
            allowed.append(id)

    # What needs the password goes first: a refused one stops everything, and until then nothing is gone
    refused = False

    def refuse(ids, cancelled):
        for id in ids:
            tell(id, "failed" if cancelled.reason else "cancelled", cancelled.reason)

    system = [id for id in allowed if source_of(id) == "system"]
    if "pacman-cache" in system and pacman_busy():
        system.remove("pacman-cache")
        tell("pacman-cache", "failed", message(errors.PACMAN_BUSY))
    if system:
        for id in system:
            emit(event="step", id=id, state="running")
        try:
            for id, error in root_steps(system).items():
                tell(id, "failed" if error else "done", error)
        except Cancelled as e:
            refused = True
            refuse(system, e)
        except Failure as e:
            for id in system:
                tell(id, "failed", e)

    orphans = [id for id in allowed if source_of(id) == "packages"]
    if orphans and refused:  # It is not asked for again
        refuse(orphans, Cancelled())
    elif orphans:
        for id in orphans:
            emit(event="step", id=id, state="running")
        try:
            if removal([current[id]["name"] for id in orphans]) != sorted(packages):
                raise Failure("The list of packages is different now. Look at it again.", code="changed")
            pacman_as_root("-R", "--noconfirm", "--", *packages, failed=errors.FAILED_PACKAGES)  # Only what was confirmed: -Rs would work the list out again after the password
            for id in orphans:
                tell(id, "done")
        except Cancelled as e:
            refused = True
            refuse(orphans, e)
        except Failure as e:
            for id in orphans:
                tell(id, "failed", e)

    order = {"container": 0, "image": 1}  # A container may be the last one to hold an image
    for id in sorted((id for id in allowed if source_of(id) not in ("system", "packages")), key=lambda id: order.get(id.partition(":")[0], 2)):
        if refused:
            tell(id, "cancelled")
            continue
        emit(event="step", id=id, state="running")
        size = sum(du(TRASH if id == "trash" else f"{APP_DATA}/{current[id].get('name')}").values()) if id == "trash" or id.startswith("app-data:") else 0
        try:
            current[id]["act"]()
            tell(id, "done")
            freed_files += size
        except Failure as e:
            tell(id, "skipped" if e.code == "gone" else "failed", e)
        except Exception as e:  # One item must not stop the others
            tell(id, "failed", unexpected(e))

    if freed_files:  # A quick scan does not count these again
        saved = load()
        if "files" in saved.get("categories", {}):
            saved["categories"]["files"] = max(0, saved["categories"]["files"] - freed_files)
            save(saved)
    now = disk()
    emit(event="disk", disk=now)
    return {"freed": now["free"] - before, "done": results.count("done"), "count": len(results)}


def keep(ids):
    names = chosen_orphans(ids)
    try:
        pacman_as_root("-D", "--asexplicit", "--", *names, failed=errors.FAILED)
    except Cancelled as e:
        raise e.reason or Failure(errors.CANCELED, code="cancelled")
    items = shown(package_items())
    saved = load()
    if "items" in saved:
        saved["items"]["packages"] = items
        save(saved)
    emit(event="items", source="packages", items=items)
    return {}


def with_lock(work, *args):
    with lock():
        return work(*args)


def finish(work):
    try:
        return emit(event="end", ok=True, **work())
    except Failure as e:
        failed = e
    except Exception as e:
        failed = unexpected(e)
    emit(event="end", ok=False, code=failed.code, error=failed.message, details=failed.details)


def replay(folder, command):
    """For screenshots and tests of the page: the events come from a file and nothing else happens"""
    with open(f"{folder}/{command}.jsonl", encoding="utf-8") as f:
        for line in f:
            event = json.loads(line)
            if "sleep" in event:
                time.sleep(event["sleep"])
            else:
                emit(**event)


def main(command="", *args):
    samples = os.environ.get("VIDBLYSK_STORAGE_SAMPLES")
    if samples:
        return replay(samples, "-".join([command, *args]) if command == "scan" else command)
    if command == "cached":
        return finish(cached)
    if command == "scan" and args in (("quick",), ("full",)):
        return finish(lambda: scan(args[0] == "full"))
    if command == "wait":
        return finish(wait)
    if command == "folders":
        return finish(lambda: rows(load().get("tree", {"nodes": {}, "denied": []}), [str(name) for name in json.loads(args[0])]))
    if command in ("plan", "clean", "keep"):
        try:
            asked = json.loads(sys.stdin.readline())
            ids, packages = [str(id) for id in asked["ids"]], [str(name) for name in asked.get("packages", [])]
            names = {str(id): [str(name) for name in names] for id, names in asked.get("names", {}).items()}
        except (ValueError, KeyError, TypeError, AttributeError) as e:
            return emit(event="end", ok=False, code="error", error=message(errors.FAILED), details=errors.details(e))
        if command == "plan":
            return finish(lambda: {"packages": removal(chosen_orphans(ids))})
        return detached(lambda: with_lock(*((clean, ids, packages, names) if command == "clean" else (keep, ids))))
    emit(event="end", ok=False, code="error", error=message(errors.FAILED), details=f"Unknown command: {command}")


if __name__ == "__main__":
    main(*sys.argv[1:])
