#!/usr/bin/env python3
"""battery_history.py [FILE]: charge of the laptop battery over the last day and week for the Settings window, as one JSON object:
{ battery, error, day, week }, a range is { from, to, runs, charging, battery, plugged, off, low, high }, times in seconds.
runs: [[time, percent, state], …] for every stretch the computer was on. Between two runs nothing is known: it slept or was off.
Reading only. FILE (or QS_BATTERY_HISTORY) replaces the system: the answer of GetHistory, optionally with "now" and "events"."""
import json
import os
import subprocess
import sys
import time
from pathlib import Path

UPOWER = "org.freedesktop.UPower"
DAY = 86400
# UPower averages neighbors down to the number of points asked for. That mixes charging with discharging and the zeros of a start with
# real values, so more is asked for than there can be: it keeps a week and adds a point only when the percentage changes
EVERYTHING = 20000
UNKNOWN, CHARGING, DISCHARGING, EMPTY = 0, 1, 2, 3  # UPower's State. 4 is full, 5 and 6 are pending charge and discharge
SLEPT, WOKE, SHUT_DOWN = "6bbd95ee977941e497c48be27c254128", "8811e6df2a8e40f58a94cea26f8ebf14", "98268866d1d54a499c4e98921d93bc40"  # systemd's MESSAGE_ID


def run(*command):
    return subprocess.run(command, capture_output=True, text=True, timeout=10, check=True).stdout


def call(path, interface, *arguments):
    return json.loads(run("busctl", "--system", "--json=short", "call", UPOWER, path, interface, *arguments))["data"][0]


def find_battery():
    for path in call("/org/freedesktop/UPower", UPOWER, "EnumerateDevices"):
        device = call(path, "org.freedesktop.DBus.Properties", "GetAll", "s", UPOWER + ".Device")
        if device["Type"]["data"] == 2 and device["PowerSupply"]["data"]:  # Headphones are no power supply
            return path
    return None


def has_battery():
    """Without UPower: is there something to complain about?"""
    for supply in Path("/sys/class/power_supply").glob("*"):
        try:
            if (supply / "type").read_text().strip() == "Battery" and not ((supply / "scope").exists() and (supply / "scope").read_text().strip() == "Device"):
                return True
        except OSError:
            pass
    return False


def power_events(since):
    """[[time, on]] from the journal. UPower itself notes only its start, so without them a sleep on the charger can't be told from a full battery"""
    try:
        lines = run("journalctl", "--quiet", "--output=json", "--output-fields=MESSAGE_ID", f"--since=@{since}", *" + ".join(f"MESSAGE_ID={i}" for i in (SLEPT, WOKE, SHUT_DOWN)).split())
        entries = [json.loads(line) for line in lines.splitlines()]
        return [[int(e["__REALTIME_TIMESTAMP"]) / 1e6, e["MESSAGE_ID"] == WOKE] for e in entries]
    except (OSError, subprocess.SubprocessError, ValueError, KeyError):
        return []


def stretches(points, events, now):
    """Newest first or not, with the zeros of every start -> runs of [time, percent, state]"""
    known = sorted([p for p in points if 0 < p[0] <= now], key=lambda p: (p[0], p[2] != UNKNOWN))
    marks = sorted([[t, on] for t, on in events if t <= now] + [[p[0], True] for p in known if p[2] == UNKNOWN])
    known = [p for p in known if p[2] != UNKNOWN and 0 <= p[1] <= 100]
    runs, at = [], 0
    for before, point in zip([None] + known, known):
        since = before[0] if before else 0
        while at < len(marks) and marks[at][0] <= since:
            at += 1
        between = []
        while at < len(marks) and marks[at][0] <= point[0]:
            between.append(marks[at])
            at += 1
        if before is None:
            runs.append([point])
            continue
        silence, step = point[0] - before[0], abs(point[1] - before[1])
        if between:
            # Every change of a percent is noted, so the level held until the computer went off, and since it woke up
            if not between[0][1]:
                hold(runs[-1], between[0][0])
            runs.append([])
            woke = [t for t, on in between if on]
            if between[-1][1] and woke[-1] < point[0] and step <= 1:
                runs[-1].append([woke[-1], *before[1:]])
        elif silence > 3600 and before[2] == DISCHARGING or silence > 600 and step >= 2:
            runs.append([])  # The journal knows nothing, but a computer that is on doesn't do this
        runs[-1].append(point)
    if runs:
        rest = [m for m in marks[at:] if m[0] > runs[-1][-1][0]]
        if not rest:
            hold(runs[-1], now)
        else:
            if not rest[0][1]:
                hold(runs[-1], rest[0][0])
            if rest[-1][1]:
                last = runs[-1][-1]
                runs.append([[rest[-1][0], last[1], last[2]], [now, last[1], last[2]]])
    return runs


def hold(stretch, until):
    if until > stretch[-1][0]:
        stretch.append([until, *stretch[-1][1:]])


def window(runs, start, end):
    """The part of the runs inside of a range and what there is to say about it"""
    inside = []
    for stretch in runs:
        early = [p for p in stretch if p[0] < start]
        part = [p for p in stretch if p[0] >= start]
        if early and part:
            part.insert(0, [start, *early[-1][1:]])
        if part:
            inside.append(part)
    charging, spent = [], {"battery": 0, "plugged": 0}
    for part in inside:
        open_ = None
        for point, following in zip(part, part[1:]):
            spent["battery" if point[2] in (DISCHARGING, EMPTY) else "plugged"] += following[0] - point[0]
            if point[2] != CHARGING:
                open_ = None
            elif open_:
                open_[1] = following[0]
            else:
                open_ = [point[0], following[0]]
                charging.append(open_)
    levels = [p[1] for part in inside for p in part]
    off = sum(b[0][0] - a[-1][0] for a, b in zip(inside, inside[1:]))
    return {"from": start, "to": end, "runs": inside, "charging": charging, **spent, "off": off,
            "low": min(levels, default=None), "high": max(levels, default=None)}


def report(points, events, now):
    runs = stretches(points, events, now)
    return {"battery": True, "error": False, "day": window(runs, now - DAY, now), "week": window(runs, now - 7 * DAY, now)}


def main():
    source = sys.argv[1] if len(sys.argv) > 1 else os.environ.get("QS_BATTERY_HISTORY")
    battery = True
    try:
        if source:
            sample = json.loads(Path(source).read_text())
            if sample.get("battery") is False:
                return {"battery": False, "error": False}
            points = sample["data"][0]
            return report(points, sample.get("events", []), sample.get("now") or max((p[0] for p in points), default=time.time()))
        battery = has_battery()
        path = find_battery()
        if not path:
            return {"battery": False, "error": False}
        battery, now = True, time.time()
        points = call(path, UPOWER + ".Device", "GetHistory", "suu", "charge", "0", str(EVERYTHING))
        return report(points, power_events(int(min((p[0] for p in points), default=now))), now)
    except (OSError, subprocess.SubprocessError, ValueError, LookupError, TypeError) as error:
        print(error, file=sys.stderr)
        return {"battery": battery, "error": True}


if __name__ == "__main__":
    print(json.dumps(main(), separators=(",", ":")))
