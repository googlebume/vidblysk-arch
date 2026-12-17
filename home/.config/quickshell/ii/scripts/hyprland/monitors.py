#!/usr/bin/env python3
"""Screen parameters chosen in the Settings window ("monitor:<output>:<field>" in ~/.config/hypr/custom/settings.lua).

monitors.py try <output> '{"scale": 1.25}'   apply, and take it back after 15 s unless `keep` comes. Runs on its own,
                                             so an unreadable screen recovers even when the window is closed
monitors.py keep | revert                    answer to the question
monitors.py arrange                          open nwg-displays. It writes monitors.lua, which our values would override,
                                             so they move there first
"""
import json, os, re, subprocess, sys, time

SECONDS = 15
HYPR = os.path.join(os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config"), "hypr")
SETTINGS = f"{HYPR}/custom/settings.lua"
STATE = "{}/ii-monitors-{}.json".format(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), os.environ.get("HYPRLAND_INSTANCE_SIGNATURE", ""))
ROW = re.compile(r'^\s*\["(.+?)"\]\s*=\s*(.+?),?\s*$')


def write(path, text):
    with open(path + ".new", "w") as f:
        f.write(text)
    os.replace(path + ".new", path)


def read_settings():
    try:
        with open(SETTINGS) as f:
            lines = f.read().split("\n")
    except FileNotFoundError:
        lines = []
    header = [line for line in lines if line.startswith("--")]
    return header, {m[1]: m[2] for m in map(ROW.match, lines) if m}


def change_monitor_rows(rows):
    """Replaces all monitor rows, leaves the rest as it is now: other settings may have changed meanwhile."""
    header, values = read_settings()
    values = {k: v for k, v in values.items() if not k.startswith("monitor:")} | rows
    write(SETTINGS, "\n".join([*header, "return {", *(f'    ["{k}"] = {values[k]},' for k in sorted(values)), "}", ""]))


def monitor_rows():
    return {k: v for k, v in read_settings()[1].items() if k.startswith("monitor:")}


def exact_scale(m):
    """hyprctl rounds the scale to two digits, Hyprland itself uses steps of 1/120 that give whole logical pixels."""
    steps = [k for k in range(30, 601) if m["width"] * 120 % k == 0 and m["height"] * 120 % k == 0]
    best = min(steps, key=lambda k: abs(k / 120 - m["scale"]), default=0)
    return best / 120 if best and abs(best / 120 - m["scale"]) < 0.01 else m["scale"]


def current():
    monitors = json.loads(subprocess.check_output(["hyprctl", "monitors", "-j"]))
    return {m["name"]: {"mode": f'{m["width"]}x{m["height"]}@{m["refreshRate"]:.2f}', "scale": exact_scale(m),
                        "transform": m["transform"], "position": f'{m["x"]}x{m["y"]}'} for m in monitors}


def area(spec):
    w, h = map(int, spec["mode"].split("@")[0].split("x"))
    if spec["transform"] % 2:
        w, h = h, w
    x, y = map(int, spec["position"].split("x"))
    return x, y, round(w / spec["scale"]), round(h / spec["scale"])


def attempt(output, changes):
    specs = current()
    x, y, w, h = area(specs[output])
    specs[output] |= changes
    _, _, new_w, new_h = area(specs[output])
    for name, spec in specs.items():  # Neighbours stay adjacent when this screen gets larger or smaller
        if name == output:
            continue
        ox, oy, _, _ = area(spec)
        spec["position"] = f"{ox + (new_w - w if ox >= x + w else 0)}x{oy + (new_h - h if oy >= y + h else 0)}"
    if len(specs) == 1:
        del specs[output]["position"]
    old = monitor_rows()
    if os.path.exists(STATE):  # An unanswered question: what it would go back to is still what we want
        with open(STATE) as f:
            old = json.load(f)["old"]
    until = int((time.time() + SECONDS) * 1000)
    write(STATE, json.dumps({"until": until, "old": old}))
    change_monitor_rows({f"monitor:{name}:{field}": json.dumps(value) for name, spec in specs.items() for field, value in spec.items()}
                        | {k: v for k, v in old.items() if k.split(":")[1] not in specs})
    time.sleep(SECONDS)
    try:
        with open(STATE) as f:
            mine = json.load(f)["until"] == until
    except FileNotFoundError:
        return
    if mine:
        revert()


def revert():
    try:
        with open(STATE) as f:
            old = json.load(f)["old"]
    except FileNotFoundError:
        return
    change_monitor_rows(old)
    os.remove(STATE)


def arrange():
    rows = monitor_rows()
    if rows:
        lines = []
        for name, spec in current().items():
            for field in ("mode", "scale", "transform"):
                if f"monitor:{name}:{field}" in rows:
                    spec[field] = json.loads(rows[f"monitor:{name}:{field}"])
            lines.append(f'hl.monitor({{output = "{name}", mode = "{spec["mode"]}", position = "{spec["position"]}", '
                         f'scale = {spec["scale"]}, transform = {spec["transform"]}}})')
        write(f"{HYPR}/monitors.lua", "-- Може бути перезаписаний nwg-displays\n" + "\n".join(lines) + "\n")
        change_monitor_rows({})
    os.execvp("nwg-displays", ["nwg-displays"])


command = sys.argv[1] if len(sys.argv) > 1 else ""
if command == "try":
    attempt(sys.argv[2], json.loads(sys.argv[3]))
elif command == "keep":
    if os.path.exists(STATE):
        os.remove(STATE)
elif command == "revert":
    revert()
elif command == "arrange":
    arrange()
else:
    sys.exit(__doc__)
