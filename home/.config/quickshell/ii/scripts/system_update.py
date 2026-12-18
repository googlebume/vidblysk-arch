#!/usr/bin/env python3
"""The update of the whole system.

  watch           how it goes, wherever it runs: in our terminal, in another one, under yay. Changes nothing and needs no
                  password: it only looks at the processes, the log of pacman and the names in its cache
  terminal TERM   opens the terminal with the update, {"ok": false, "error": …} if it cannot
  run             what runs in that terminal. Keeps why the update failed for `watch`

watch writes a line of JSON for each change: {"stage": …, "done": 3, "total": 31}
  idle         nothing runs. After an update also "result": done | nothing | failed, and "error": { text, args } if it is known
  password     sudo or pkexec, pacman itself has not started
  preparing    the lists of packages are downloaded
  answer       pacman has asked whether to go on
  downloading, checking, installing, finishing
"""
import json
import os
import re
import shlex
import shutil
import subprocess
import sys
import time
from datetime import datetime
from pathlib import Path

import program_errors
from installed_apps import HOLD, state_folder

# The limit of 10 s without a byte breaks the whole update: a small file waits longer than that while big ones take the connection
COMMAND = ["pkexec", "/usr/bin/pacman", "-Syu", "--disable-download-timeout"]
REASONS = [  # Before those of program_errors: here they mean something else, or more can be said
    (r"operation too slow|timed? ?out", "The server stopped sending files. The system did not change. Try again."),
    (r"returned error: 404", "The server does not have some of the new packages yet. The system did not change. Try again in an hour."),
    (r"exists in filesystem|conflicting files", "A new package has a file that already exists on the disk. The system did not change. The terminal shows the name of the file."),
    (r"could not satisfy dependencies|unresolvable package conflicts|failed to prepare transaction", "Some packages do not work with the new versions of others. The system did not change. The terminal shows their names."),
    (r"pgp signature|unknown trust|marginal trust|required key|invalid or corrupted package", "The system cannot verify the signature of a package. Enter “sudo pacman -Sy archlinux-keyring” in a terminal, then try again."),
]
UNKNOWN = "The update did not finish. The terminal shows the reason."

PROCESSES = Path("/proc")
LOG = Path("/var/log/pacman.log")
CACHE = Path("/var/cache/pacman/pkg")
WRAPPERS = {"sudo", "pkexec", "doas", "run0"}
TAIL = 4 * 1024 * 1024  # Bytes of the log, more than one update writes
SLACK = 5  # Seconds between the start of a process and its first line in the log


def upgrades(args):
    """Do these arguments of pacman update the system?"""
    letters, words = "", set()
    for arg in args:
        if arg == "--":
            break
        if arg.startswith("--"):
            words.add(arg)
        elif arg.startswith("-"):
            letters += arg[1:]
    return ("S" in letters or "--sync" in words) and ("u" in letters or "--sysupgrade" in words) and "p" not in letters and "--print" not in words


def started_at(process):
    fields = (process / "stat").read_text().rpartition(")")[2].split()
    ticks = int(fields[19])
    uptime = float((PROCESSES / "uptime").read_text().split()[0])
    return time.time() - uptime + ticks / 100  # USER_HZ, the same on every Linux


def running():
    """(program, when it started): "pacman", "wrapper" while that one asks for the password, or None."""
    found, wrapped = [], []
    for process in PROCESSES.glob("[0-9]*"):
        try:
            argv = (process / "cmdline").read_bytes().decode(errors="replace").split("\0")[:-1]
            names = [arg.rpartition("/")[2] for arg in argv]
            if not names or "pacman" not in names:
                continue
            at = names.index("pacman")
            if not upgrades(argv[at + 1:]):
                continue
            if at == 0:
                found.append(started_at(process))
            elif names[0] in WRAPPERS:
                wrapped.append(started_at(process))
        except (OSError, ValueError, IndexError):  # It has just ended
            continue
    if found:
        return "pacman", min(found)  # Its own children look the same for a moment
    return ("wrapper", min(wrapped)) if wrapped else None


def log_since(start):
    """What the update that started then has written: [text]"""
    try:
        with LOG.open("rb") as file:
            file.seek(max(0, file.seek(0, 2) - TAIL))
            lines = file.read().decode(errors="replace").splitlines()
    except OSError:
        return []
    for i in range(len(lines) - 1, -1, -1):
        match = re.match(r"\[([^\]]+)\] \[PACMAN\] Running '(\S*pacman) (.*)'$", lines[i])
        if not match or not upgrades(match[3].split()):
            continue
        try:
            at = datetime.strptime(match[1], "%Y-%m-%dT%H:%M:%S%z").timestamp()
        except ValueError:
            return []
        return [line.partition("] ")[2] for line in lines[i:]] if at >= start - SLACK else []
    return []


def stage_of(lines, start):
    def has(text):
        return any(text in line for line in lines)
    if has("[ALPM] transaction completed"):
        return "finishing"
    if has("[ALPM] transaction started"):
        return "installing"
    if not has("[PACMAN] starting full system upgrade"):
        return "preparing"
    try:
        if CACHE.stat().st_mtime < start:
            return "answer"
        # Folders of updates that were broken off stay there for months
        if any(folder.stat().st_mtime >= start for folder in CACHE.glob("download-*")):
            return "downloading"
    except OSError:
        pass
    return "checking"


def upgraded(lines):
    return sum(line.startswith("[ALPM] upgraded ") for line in lines)


def remaining():
    """How many packages are still old, by the lists that this update has downloaded."""
    try:
        out = subprocess.run(["pacman", "-Qu"], capture_output=True, text=True, timeout=20)
    except (OSError, subprocess.TimeoutExpired):
        return 0
    return sum(1 for line in out.stdout.splitlines() if line.strip() and not line.endswith("[ignored]"))


def result_of(lines):
    if any("[ALPM] transaction completed" in line for line in lines):
        return "done"
    return "failed" if any("[ALPM] transaction started" in line for line in lines) else "nothing"


def why(output):
    """The reason in words, or None if the user has stopped it: "n" to the question, Ctrl+C, a closed window for the password."""
    output = re.sub(r"\x1b\[[0-9;?]*[A-Za-z]", "", output)
    errors = "\n".join(line for line in re.split(r"[\r\n]+", output) if re.search(r"\berror:|^Error |not authorized", line, re.I))
    if not errors or re.search(r"request dismissed", errors, re.I) or "Interrupt signal received" in output:
        return None
    for pattern, text in REASONS:
        if re.search(pattern, errors, re.I):
            return program_errors.message(text)
    if re.search(r"authentication agent|not authorized", errors, re.I):
        return program_errors.explain("pkexec", errors, failed=UNKNOWN)
    return program_errors.explain("pacman", errors, failed=UNKNOWN)


def failure_file():
    return state_folder() / "system-failure"


def last_failure(since=0):
    try:
        file = failure_file()
        return json.loads(file.read_text()) if file.stat().st_mtime >= since else None
    except (OSError, ValueError):
        return None


def run():
    failure_file().unlink(missing_ok=True)
    output = state_folder() / "system-output"
    output.touch(mode=0o600)
    # `script` lets pacman ask and draw as in any terminal, and keeps what it says. In English, or the reasons could not be found in it
    code = subprocess.run(["script", "-q", "-e", "-f", "-c", shlex.join(COMMAND), str(output)], env={**os.environ, "LC_ALL": "C.UTF-8"}).returncode
    if code:
        reason = why(output.read_text(errors="replace"))
        if reason:
            new = failure_file().with_suffix(".new")
            new.write_text(json.dumps(reason))
            new.replace(failure_file())
    output.unlink(missing_ok=True)
    return code


def terminal(line):
    try:
        words = shlex.split(line)
    except ValueError:
        words = []
    if not words or not shutil.which(words[0]):
        return {"ok": False, "error": program_errors.message("Cannot open the terminal “%1”. Choose another one on the “Default apps” page.", line)}
    hold = HOLD.get(os.path.basename(words[0]))
    subprocess.Popen([*words, *([hold] if hold else []), "-e", sys.executable, "-B", str(Path(__file__).resolve()), "run"],
                     stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True, cwd=Path.home())
    return {"ok": True}


class Watcher:
    def __init__(self):
        self.start = None
        self.total = 0
        self.missed = 0

    def look(self):
        now = running()
        if now is None:
            if self.start is None:
                failure = last_failure()
                return {"stage": "idle", "result": "failed", "error": failure} if failure else {"stage": "idle"}
            self.missed += 1
            if self.missed < 2:  # Between sudo and pacman there may be a gap
                return None
            lines, failure = log_since(self.start), last_failure(self.start)
            self.__init__()
            result = result_of(lines)
            if result != "done" and failure:
                return {"stage": "idle", "result": "failed", "error": failure}
            if result == "done":  # A failure before it is of no interest any more
                failure_file().unlink(missing_ok=True)
            return {"stage": "idle", "result": result, "done": upgraded(lines)}
        self.missed = 0
        program, start = now
        if self.start is None:
            self.start = start
        if program == "wrapper":
            return {"stage": "password"}
        lines = log_since(self.start)
        stage, done = stage_of(lines, self.start), upgraded(lines)
        if self.total == 0 and stage not in ("preparing", "finishing"):
            self.total = done + remaining()
        return {"stage": stage, "done": done, "total": max(done, self.total)}


def watch():
    watcher, last = Watcher(), None
    while True:
        state = watcher.look()
        # The result stays until the next update begins
        if state is not None and state != last and not (state == {"stage": "idle"} and last and last["stage"] == "idle"):
            print(json.dumps(state), flush=True)
            last = state
        time.sleep(1)


if __name__ == "__main__":
    try:
        if sys.argv[1:] == ["run"]:
            sys.exit(run())
        elif sys.argv[1:2] == ["terminal"]:
            print(json.dumps(terminal(sys.argv[2])))
        else:
            watch()
    except (KeyboardInterrupt, BrokenPipeError):
        sys.exit(0)
