#!/usr/bin/env python3
"""Idle timeouts of hypridle.conf for the Settings window.

idle.py get                   {"lock": 300, "screen": 600, "sleep": 0}: seconds, 0 is never, no key if there is no such listener
idle.py set <what> <seconds>  changes the timeout and restarts hypridle of this session. "Never" comments the listener out with #~
"""
import json, os, re, signal, subprocess, sys

CONF = os.path.join(os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config"), "hypr/hypridle.conf")
OFF = "#~ "
BLOCK = re.compile(r"^(?:#~ )?listener\s*\{.*?^(?:#~ )?\}", re.M | re.S)
TIMEOUT = re.compile(r"^(\s*timeout\s*=\s*)(\d+)[^\n]*", re.M)


def bare(block):
    return re.sub(rf"^{OFF}", "", block, flags=re.M)


def kind(block):
    action = re.search(r"^\s*on-timeout\s*=\s*(.*)$", block, re.M)
    action = action[1] if action else ""
    for name, words in (("screen", "dpms"), ("sleep", r"suspend|hibernate"), ("lock", r"lock-session|lock_cmd|hyprlock")):
        if re.search(words, action):
            return name


def label(seconds):
    return f"{seconds // 3600}год" if seconds % 3600 == 0 else f"{seconds // 60}хв" if seconds % 60 == 0 else f"{seconds}с"


def changed(block, what, seconds):
    text = bare(block)
    if kind(text) != what:
        return block
    if seconds:
        return TIMEOUT.sub(lambda m: f"{m[1]}{seconds} # {label(seconds)}", text, count=1)
    return "\n".join(OFF + line for line in text.split("\n"))


def restart():
    session = os.environ["HYPRLAND_INSTANCE_SIGNATURE"]
    for pid in subprocess.run(["pgrep", "-x", "hypridle"], capture_output=True, text=True).stdout.split():
        try:
            with open(f"/proc/{pid}/environ", "rb") as f:
                if f"HYPRLAND_INSTANCE_SIGNATURE={session}".encode() in f.read().split(b"\0"):
                    os.kill(int(pid), signal.SIGTERM)
        except OSError:
            pass
    subprocess.run(["hyprctl", "dispatch", 'hl.dsp.exec_cmd("hypridle")'], stdout=subprocess.DEVNULL)


with open(CONF) as f:
    conf = f.read()
if sys.argv[1:] == ["get"]:
    found = {}
    for block in BLOCK.findall(conf):
        time = TIMEOUT.search(bare(block))
        if kind(bare(block)) and time:
            found[kind(bare(block))] = 0 if block.startswith(OFF) else int(time[2])
    print(json.dumps(found))
elif len(sys.argv) == 4 and sys.argv[1] == "set":
    conf = BLOCK.sub(lambda m: changed(m[0], sys.argv[2], int(sys.argv[3])), conf)
    path = os.path.realpath(CONF)
    with open(path + ".new", "w") as f:
        f.write(conf)
    os.replace(path + ".new", path)
    restart()
else:
    sys.exit(__doc__)
