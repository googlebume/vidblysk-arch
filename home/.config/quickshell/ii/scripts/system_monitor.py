#!/usr/bin/env python3
"""Data source of taskManager.qml. Prints one JSON line about the system every INTERVAL seconds.
Reads commands from stdin: {"signal": "TERM"|"KILL", "processes": [[pid, start time], ...]}. Exits when stdin closes."""
import glob, json, os, pwd, select, signal, sys, time

INTERVAL = 2
TICKS, PAGE = os.sysconf("SC_CLK_TCK"), os.sysconf("SC_PAGE_SIZE")
CORES = os.cpu_count()
users, names = {}, {}


def read(path):
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            return f.read()
    except OSError:
        return ""


def cpu_times():
    result = []
    for line in read("/proc/stat").splitlines():
        if line.startswith("cpu"):
            v = [int(x) for x in line.split()[1:9]]
            result.append((sum(v), v[3] + v[4], v[2] + v[5] + v[6]))  # all, idle, kernel
    return result


def network():
    down = up = 0
    for line in read("/proc/net/dev").splitlines()[2:]:
        name, v = line.split(":", 1)
        if os.path.exists(f"/sys/class/net/{name.strip()}/device"):  # Real cards only: VPN and docker traffic goes through them
            v = v.split()
            down, up = down + int(v[0]), up + int(v[8])
    return down, up


def disks():
    r = w = 0
    for line in read("/proc/diskstats").splitlines():
        v = line.split()
        if os.path.exists(f"/sys/block/{v[2]}/device"):  # Whole disks, no partitions or mapped volumes
            r, w = r + int(v[5]) * 512, w + int(v[9]) * 512
    return r, w


def temperature_file():
    for hwmon in glob.glob("/sys/class/hwmon/hwmon*"):
        if read(hwmon + "/name").strip() in ("coretemp", "k10temp", "zenpower"):
            return hwmon + "/temp1_input"
    return ""


def process_name(pid, comm, start):
    key = (pid, start, comm)
    if key not in names:
        args = read(f"/proc/{pid}/cmdline")
        # The kernel cuts names at 15 characters. The full one is in the first argument.
        first = os.path.basename(args.split("\0")[0].split(" ")[0]) if args else ""
        names[key] = (first if first.startswith(comm[:15]) else comm, args.replace("\0", " ").strip()[:300])
    return names[key]


def processes(previous, elapsed):
    times, rows = {}, []
    for pid in filter(str.isdigit, os.listdir("/proc")):
        stat = read(f"/proc/{pid}/stat")
        if not stat:
            continue
        comm = stat[stat.index("(") + 1:stat.rindex(")")]
        v = stat[stat.rindex(")") + 2:].split()
        if v[1] == "2" or pid == "2":  # Kernel threads
            continue
        start, used = int(v[19]), int(v[11]) + int(v[12])
        times[pid] = (start, used)
        before = previous.get(pid)
        cpu = (used - before[1]) / TICKS / elapsed * 100 if before and before[0] == start else 0
        try:
            uid = os.stat(f"/proc/{pid}").st_uid
        except OSError:
            continue
        if uid not in users:
            try:
                users[uid] = pwd.getpwuid(uid).pw_name
            except KeyError:
                users[uid] = str(uid)
        memory = (read(f"/proc/{pid}/statm") or "0 0 0").split()
        name, args = process_name(pid, comm, start)
        rows.append({"pid": int(pid), "start": start, "name": name, "args": args, "user": users[uid], "mine": uid == os.getuid(),
                     "cpu": round(cpu, 1), "memory": (int(memory[1]) - int(memory[2])) * PAGE, "threads": int(v[17]), "state": v[0]})
    return times, rows


def send(command):
    failed = []
    for pid, start in command["processes"]:
        try:
            stat = read(f"/proc/{pid}/stat")
            if stat and int(stat[stat.rindex(")") + 2:].split()[19]) == start:  # Not a new process with the same number
                os.kill(pid, signal.SIGKILL if command["signal"] == "KILL" else signal.SIGTERM)
        except ProcessLookupError:
            pass
        except PermissionError:
            failed.append(pid)
    if failed:
        print(json.dumps({"failed": failed}), flush=True)


temp = temperature_file()
last, cpu, net, disk = time.monotonic(), cpu_times(), network(), disks()
times, _ = processes({}, 1)
wait, buffer = .4, b""
while True:
    deadline = time.monotonic() + wait
    while (left := deadline - time.monotonic()) > 0:
        if select.select([0], [], [], left)[0]:
            data = os.read(0, 65536)
            if not data:
                sys.exit()
            *lines, buffer = (buffer + data).split(b"\n")
            for line in lines:
                send(json.loads(line))
            deadline = min(deadline, time.monotonic() + .4)  # Show the result soon
    wait = INTERVAL

    now = time.monotonic()
    elapsed, last = max(now - last, .05), now
    cpu_now, net_now, disk_now = cpu_times(), network(), disks()
    share = lambda i, k: [round((b[k] - a[k]) / max(1, b[0] - a[0]), 3) for a, b in [(cpu[i], cpu_now[i])]][0]
    times, rows = processes(times, elapsed)
    if len(names) > len(rows) * 3:
        names.clear()
    mem = {k: int(v.split()[0]) * 1024 for k, v in (l.split(":") for l in read("/proc/meminfo").splitlines())}
    space = os.statvfs("/")
    print(json.dumps({
        "cpu": round(1 - share(0, 1), 3), "kernel": share(0, 2),
        "cores": [round(1 - share(i, 1), 3) for i in range(1, min(len(cpu), len(cpu_now)))],
        "temperature": int(read(temp) or 0) // 1000 if temp else 0,
        "load": list(os.getloadavg()), "uptime": int(float(read("/proc/uptime").split()[0])),
        "memory": {"total": mem["MemTotal"], "used": mem["MemTotal"] - mem["MemAvailable"], "cached": mem["Cached"] + mem["SReclaimable"],
                   "swapTotal": mem["SwapTotal"], "swapUsed": mem["SwapTotal"] - mem["SwapFree"]},
        "network": [max(0, (b - a) / elapsed) for a, b in zip(net, net_now)],
        "disk": [max(0, (b - a) / elapsed) for a, b in zip(disk, disk_now)],
        "space": [(space.f_blocks - space.f_bfree) * space.f_frsize, space.f_blocks * space.f_frsize],
        "processes": rows,
    }), flush=True)
    cpu, net, disk = cpu_now, net_now, disk_now
