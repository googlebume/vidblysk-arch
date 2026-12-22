#!/usr/bin/env python3
"""GitHub accounts of the shell. Prints one JSON object per line, the last one is the result.

github_accounts.py status | switch LOGIN | set LOGIN JSON | move LOGIN | noreply LOGIN
                   | logout LOGIN | login-web | login-token (token on stdin)

Tokens stay in gh and its keyring: they are never read, printed or passed as an argument here.
"""
import ctypes
import fcntl
import glob
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import tempfile

HOST = "github.com"
HOME = os.path.expanduser("~")
SSH = os.path.join(HOME, ".ssh")
SSH_CONFIG = os.path.join(SSH, "config")
SSH_ACCOUNT = os.path.join(SSH, "github-account.conf")
INCLUDE = "Include ~/.ssh/github-account.conf"
STATE = os.path.join(os.environ.get("XDG_STATE_HOME") or HOME + "/.local/state", "quickshell/user/github.json")
FIELDS = ("name", "email", "key")

env = dict(os.environ, LC_ALL="C", NO_COLOR="1", GH_PROMPT_DISABLED="1", GH_NO_UPDATE_NOTIFIER="1",
           GIT_TERMINAL_PROMPT="0", PATH=os.environ.get("PATH", "/usr/bin") + f":{HOME}/.local/bin")
# A token from the environment would hide the stored accounts, debug output could contain one
for var in ("GH_TOKEN", "GITHUB_TOKEN", "GH_DEBUG", "DEBUG", "GH_HOST", "GH_FORCE_TTY", "CLICOLOR_FORCE"):
    env.pop(var, None)


class Failure(Exception):
    def __init__(self, text, code="error"):
        super().__init__(text)
        self.code = code


def emit(**data):
    print(json.dumps(data, ensure_ascii=False), flush=True)


def clean(text):
    text = re.sub(r"\b(gh[a-z]_|github_pat_)\w+", "***", text or "")
    lines = [line.strip() for line in text.splitlines() if line.strip()]
    return lines[-1][:300] if lines else "невідома помилка"


def run(*args, stdin=None):
    try:
        return subprocess.run(args, env=env, text=True, capture_output=True, timeout=30,
                              **({"input": stdin} if stdin is not None else {"stdin": subprocess.DEVNULL}))
    except subprocess.TimeoutExpired:
        raise Failure(f"{args[0]} не відповідає")
    except OSError as e:
        raise Failure(f"Не вдалося запустити {args[0]}: {e.strerror}")


def gh(*args, stdin=None):
    return run("gh", *args, stdin=stdin)


def write_file(path, data, mode=0o600):
    """Atomic; follows a symlink, so that a config kept in dotfiles stays a link."""
    path = os.path.realpath(path)
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(path), prefix=".github-account.")
    try:
        with os.fdopen(fd, "wb") as f:
            f.write(data)
            f.flush()
            os.fsync(f.fileno())
        os.chmod(tmp, mode)
        os.replace(tmp, path)
    except BaseException:
        os.unlink(tmp)
        raise


def read_file(path):
    try:
        with open(path, "rb") as f:
            return f.read()
    except FileNotFoundError:
        return None


# --- Our own data: { active, accounts: [{ login, name, email, key }] } ---

def load():
    try:
        data = json.loads(read_file(STATE) or b"{}")
        accounts = [a for a in data.get("accounts", []) if isinstance(a, dict) and a.get("login")]
        return {"active": data.get("active", ""), "accounts": accounts}
    except (ValueError, AttributeError):
        shutil.copy2(STATE, STATE + ".broken")
        return {"active": "", "accounts": []}


def save(data):
    text = (json.dumps(data, ensure_ascii=False, indent=2) + "\n").encode()
    if read_file(STATE) != text:
        os.makedirs(os.path.dirname(STATE), exist_ok=True)
        write_file(STATE, text)


def record(data, login):
    for account in data["accounts"]:
        if account["login"] == login:
            return account
    data["accounts"].append({"login": login, "name": "", "email": "", "key": ""})
    return data["accounts"][-1]


# --- gh ---

def gh_accounts():
    out = gh("auth", "status", "--hostname", HOST, "--json", "hosts")
    try:
        entries = json.loads(out.stdout)["hosts"].get(HOST) or []
    except (ValueError, KeyError, AttributeError):
        raise Failure(f"gh не показав акаунти: {clean(out.stderr)}")
    accounts = []
    for entry in entries:
        source, error = entry.get("tokenSource", ""), entry.get("error", "")
        plain = source.endswith("hosts.yml")
        if entry.get("state") == "success":
            state = "ok"
        elif "401" in error or "Bad credentials" in error or not (plain or source == "keyring"):
            state = "invalid"
        else:
            state = "unknown"  # No network, or GitHub is down: the token may well be fine
        if entry.get("login"):
            accounts.append({"login": entry["login"], "active": bool(entry.get("active")), "state": state, "plain": plain})
    return accounts


def active_of(accounts):
    return next((a["login"] for a in accounts if a["active"]), "")


def snapshot(accounts, data):
    """What the interface shows. Keeps the saved order, new accounts go last."""
    for account in accounts:
        record(data, account["login"])
    data["active"] = active_of(accounts)
    save(data)
    order = [a["login"] for a in data["accounts"]]
    merged = [{**{k: record(data, a["login"]).get(k, "") for k in FIELDS}, **a}
              for a in sorted(accounts, key=lambda a: order.index(a["login"]))]
    keys = [tilde(p[:-4]) for p in sorted(glob.glob(glob.escape(SSH) + "/*.pub")) if os.path.isfile(p[:-4])]
    return {"accounts": merged, "keys": keys, "gitName": git_get("user.name") or "", "gitEmail": git_get("user.email") or ""}


def gh_switch(login):
    out = gh("auth", "switch", "--hostname", HOST, "--user", login)
    if out.returncode:
        raise Failure(f"gh не перемкнув акаунт: {clean(out.stderr)}")


# --- git ---

def git_get(key):
    out = run("git", "config", "--global", "--get", key)
    return out.stdout.rstrip("\n") if out.returncode == 0 else None


def git_set(key, value):
    args = ("--replace-all", key, value) if value is not None else ("--unset-all", key)
    out = run("git", "config", "--global", *args)
    if out.returncode and not (value is None and out.returncode == 5):  # 5: there was nothing to unset
        raise Failure(f"Не вдалося змінити {key} у налаштуваннях git: {clean(out.stderr)}")


# --- SSH ---

def tilde(path):
    return "~" + path[len(HOME):] if path.startswith(HOME + "/") else path


def account_conf(key):
    text = "# Керується оболонкою (Параметри, GitHub). Зміни тут буде перезаписано.\n"
    if key:
        path = os.path.expanduser(key).replace("%", "%%")
        text += f'Host {HOST}\n    IdentityFile "{path}"\n    IdentitiesOnly yes\n'
    return text.encode()


def ssh_apply(key):
    """Returns whether the key of github.com changed."""
    old = read_file(SSH_ACCOUNT)
    if old is None and not key:
        return False  # Never used here: leave ~/.ssh alone
    try:
        if old != account_conf(key):
            write_file(SSH_ACCOUNT, account_conf(key))
        config = read_file(SSH_CONFIG) or b""
        if key and not re.search(rb"(?mi)^[ \t]*Include[ \t].*github-account\.conf", config):
            write_file(SSH_CONFIG, INCLUDE.encode() + b"\n" + config)
    except OSError as e:
        raise Failure(f"Не вдалося записати налаштування SSH: {e.strerror}")
    if key:
        out = run("ssh", "-G", f"git@{HOST}")
        files = re.findall(r"(?m)^identityfile (.*)$", out.stdout)
        if out.returncode:
            raise Failure(f"SSH не прийняв налаштування: {clean(out.stderr)}")
        if not files or os.path.expanduser(files[0]) != os.path.expanduser(key):
            raise Failure("SSH бере інший ключ: у ~/.ssh/config є правило, важливіше за рядок Include")
    return old != account_conf(key)


def ssh_restore(path, data):
    if data is None:
        if os.path.exists(path):
            os.unlink(path)
    elif read_file(path) != data:
        write_file(path, data)


def ssh_drop_shared():
    """A shared connection (ControlMaster) outlives the switch and would keep the previous account."""
    control = lambda command: run("ssh", "-o", "BatchMode=yes", "-O", command, f"git@{HOST}").returncode == 0
    if not control("check"):
        return
    control("stop")  # Lets a running push finish, new connections no longer join
    if control("check"):
        control("exit")
        if control("check"):
            raise Failure("Не вдалося закрити попереднє з'єднання SSH із GitHub")


# --- Actions ---

def apply(login, previous, data):
    """gh, git and SSH together; everything goes back if one step fails."""
    target = record(data, login)
    key = target.get("key", "")
    if key and not os.path.isfile(os.path.expanduser(key)):
        raise Failure(f"Ключа {key} немає. Виберіть інший у параметрах акаунта")
    undo = []
    try:
        if login != previous:
            undo.append(lambda: gh_switch(previous) if previous else None)
            gh_switch(login)
        for field in ("name", "email"):
            value, current = target.get(field), git_get(f"user.{field}")
            if not value or value == current:
                continue
            if previous and login != previous and current and not record(data, previous).get(field):
                record(data, previous)[field] = current  # Or switching back would keep the other identity
            undo.append(lambda f=field, v=current: git_get(f"user.{f}") != v and git_set(f"user.{f}", v))
            git_set(f"user.{field}", value)
        files = [(path, read_file(path)) for path in (SSH_CONFIG, SSH_ACCOUNT)]
        undo.append(lambda: [ssh_restore(*file) for file in files])
        if ssh_apply(key):
            ssh_drop_shared()
        data["active"] = login
        save(data)
    except (Failure, OSError) as e:
        failed = []
        for step in reversed(undo):
            try:
                step()
            except (Failure, OSError) as e2:
                failed.append(str(e2))
        text = str(e) if isinstance(e, Failure) else f"Не вдалося зберегти зміни: {e.strerror}"
        raise Failure(text + (f". Попередній стан повернуто не повністю: {'; '.join(failed)}" if failed else ""))


def find(accounts, login):
    account = next((a for a in accounts if a["login"] == login), None)
    if not account:
        raise Failure(f"Акаунта {login} вже немає в gh")
    return account


def mark_active(accounts, login):
    for account in accounts:
        account["active"] = account["login"] == login
    return accounts


def switch(login):
    accounts = gh_accounts()
    if find(accounts, login)["state"] == "invalid":
        raise Failure(f"Сеанс {login} уже недійсний. Увійдіть знову", "invalid")
    data = load()
    apply(login, active_of(accounts), data)
    return snapshot(mark_active(accounts, login), data)


def edit(login, values):
    values = {k: str(values.get(k, "")).strip() for k in FIELDS}
    if any(re.search(r"[\x00-\x1f<>\"]", v) for v in values.values()):
        raise Failure("Ім'я, пошта і шлях не можуть містити лапок, кутових дужок і переносів рядка")
    if values["email"] and not re.fullmatch(r"\S+@\S+", values["email"]):
        raise Failure("Перевірте пошту: вона має виглядати як name@example.com")
    accounts = gh_accounts()
    find(accounts, login)
    data = load()
    record(data, login).update(values)
    if login == active_of(accounts):
        apply(login, login, data)
    return snapshot(accounts, data)


def move(login):
    data, accounts = load(), gh_accounts()
    index = data["accounts"].index(record(data, login))
    if index > 0:
        data["accounts"].insert(index - 1, data["accounts"].pop(index))
    return snapshot(accounts, data)


def noreply(login):
    # A public profile has the id, so the token of that account isn't needed
    out = gh("api", "--hostname", HOST, f"users/{login}", "--jq", ".id")
    if out.returncode or not out.stdout.strip().isdigit():
        raise Failure(f"GitHub не віддав номер акаунта: {clean(out.stderr)}")
    return {"email": f"{out.stdout.strip()}+{login}@users.noreply.github.com"}


def logout(login):
    accounts, data = gh_accounts(), load()
    was_active = find(accounts, login)["active"]
    order = [a["login"] for a in data["accounts"]]
    others = [a["login"] for a in accounts if a["login"] != login and a["state"] != "invalid"]
    others.sort(key=lambda other: order.index(other) if other in order else len(order))
    if was_active and others:
        apply(others[0], login, data)  # gh would switch by itself, but without git and SSH
    out = gh("auth", "logout", "--hostname", HOST, "--user", login)
    if out.returncode:
        if was_active and others:
            apply(login, others[0], data)
        raise Failure(f"gh не вийшов з акаунта: {clean(out.stderr)}")
    data["accounts"] = [a for a in data["accounts"] if a["login"] != login]
    accounts = gh_accounts()
    current = active_of(accounts)
    if current:
        apply(current, current, data)
    elif ssh_apply(""):
        ssh_drop_shared()
    return snapshot(accounts, data)


def after_login():
    """gh makes a new account active. Signing in isn't switching: go back to the one that was active."""
    accounts, data = gh_accounts(), load()
    login, wanted = active_of(accounts), data["active"]
    if not login:
        raise Failure("gh не зберіг вхід")
    keep = next((a for a in accounts if a["login"] == wanted and a["state"] != "invalid"), None)
    if keep and wanted != login:
        try:
            gh_switch(wanted)
        except Failure as e:
            raise Failure(f"Вхід виконано, але активним лишився {login}: {e}")
        mark_active(accounts, wanted)
    else:
        apply(login, login, data)
    return {"login": login, **snapshot(accounts, data)}


def remember_active():
    data = load()
    data["active"] = active_of(gh_accounts())
    save(data)


def login_error(text):
    low = text.lower()
    if "access_denied" in low:
        return Failure("Вхід скасовано на сторінці GitHub", "cancelled")
    if "expired" in low or "timed out" in low or "deadline" in low:
        return Failure("Код уже не діє. Отримайте новий", "expired")
    if "missing required scope" in low:
        return Failure("Токену бракує прав. Потрібні repo, read:org і gist", "scopes")
    if "401" in low or "bad credentials" in low:
        return Failure("GitHub не прийняв цей токен", "token")
    if "dial tcp" in low or "lookup" in low or "connect" in low:
        return Failure("Немає зв'язку з GitHub", "network")
    return Failure(f"Не вдалося увійти: {clean(text)}")


def login_token():
    token = sys.stdin.readline().strip()
    if not token or re.search(r"\s", token):
        raise Failure("Вставте токен без пробілів", "token")
    with lock():
        remember_active()
        out = gh("auth", "login", "--hostname", HOST, "--with-token", stdin=token + "\n")
        if out.returncode:
            raise login_error(out.stderr)
        return after_login()


def login_web():
    with lock():
        remember_active()

    def with_parent():  # PR_SET_PDEATHSIG: closing the window must not leave gh waiting for the code
        ctypes.CDLL(None).prctl(1, signal.SIGTERM)

    def stop(*_):
        raise KeyboardInterrupt

    signal.signal(signal.SIGTERM, stop)
    with_parent()
    log, stored = "", False
    try:
        proc = subprocess.Popen(["gh", "auth", "login", "--hostname", HOST, "--git-protocol", "https", "--web"],
                                env=env, text=True, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT, preexec_fn=with_parent)
    except OSError as e:
        raise Failure(f"Не вдалося запустити gh: {e.strerror}")
    try:
        code = ""
        for line in proc.stdout:
            log += line
            stored = stored or "Authentication complete" in line
            found = re.search(r"(?i:one-time code):?\s*\(?([A-Z0-9]{4}-[A-Z0-9]{4})", line)
            code = found[1] if found else code
            url = re.search(rf"https://{re.escape(HOST)}/\S+", line)
            if url and code:
                emit(event="code", code=code, url=url[0])
        status = proc.wait()
        signal.signal(signal.SIGTERM, signal.SIG_IGN)
    except KeyboardInterrupt:
        signal.signal(signal.SIGTERM, signal.SIG_IGN)
        proc.terminate()
        proc.wait()
        if not stored:
            raise Failure("Вхід скасовано", "cancelled")
        status = 0  # Too late: gh has already saved the account
    if status:
        raise login_error(log)
    emit(event="finishing")
    with lock():
        return after_login()


def lock():
    """The panel and the settings window are separate processes."""
    f = open(os.path.join(os.environ.get("XDG_RUNTIME_DIR") or "/tmp", "quickshell-github.lock"), "w")
    fcntl.flock(f, fcntl.LOCK_EX)
    return f


def main(command, *args):
    if not shutil.which("gh", path=env["PATH"]):
        raise Failure("Програму gh (GitHub CLI) не знайдено", "no-gh")
    if args and not re.fullmatch(r"\w[\w-]*", args[0], re.ASCII):
        raise Failure("Неправильна назва акаунта")
    if command == "login-web":
        return login_web()
    if command == "login-token":
        return login_token()
    if command == "noreply":
        return noreply(*args)
    signal.signal(signal.SIGTERM, signal.SIG_IGN)  # A switch is never left halfway
    with lock():
        if command == "status":
            return snapshot(gh_accounts(), load())
        if command == "switch":
            return switch(*args)
        if command == "set":
            return edit(args[0], json.loads(args[1]))
        if command == "move":
            return move(*args)
        if command == "logout":
            return logout(*args)
    raise Failure(f"Невідома команда {command}")


if __name__ == "__main__":
    try:
        emit(ok=True, **main(*sys.argv[1:]))
    except Failure as e:
        emit(ok=False, code=e.code, error=str(e))
    except Exception as e:  # Without a traceback: its text ends up in the log of the shell
        emit(ok=False, code="error", error=f"Внутрішня помилка: {type(e).__name__}")
