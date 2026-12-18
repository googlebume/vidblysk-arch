pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs
import qs.modules.common
import qs.modules.common.functions

/**
 * GitHub accounts of gh. Switching takes gh, the git identity and the SSH key along, see scripts/github_accounts.py.
 * Nothing runs until the panel or the settings page opens.
 */
Singleton {
    id: root
    property bool loaded: false
    property bool installed: true
    property list<var> accounts: [] // { login, active, state: ok|invalid|unknown, plain, name, email, key }
    property list<string> keys: []
    property string gitName: ""
    property string gitEmail: ""
    readonly property var active: accounts.find(account => account.active) ?? null

    readonly property bool busy: actionProc.running
    property string busyCommand: ""
    property string busyLogin: ""
    property string error: ""
    property string errorLogin: ""
    property string errorCommand: ""

    // Signing in with the browser
    readonly property bool signingIn: webProc.running
    property string code: ""
    property string codeUrl: ""
    property bool finishing: false
    property string notice: ""

    signal emailFound(string login, string email)
    signal tokenAccepted()

    function refresh(): void {
        if (!statusProc.running && !root.busy) statusProc.running = true;
    }
    function switchTo(login: string): void {
        root.start("switch", login, []);
    }
    function switchToNext(): void { // The next account that can be used; without one there is something to set up
        if (root.busy) return;
        const index = root.accounts.findIndex(account => account.active);
        const rest = [...root.accounts.slice(index + 1), ...root.accounts.slice(0, Math.max(0, index))];
        const next = rest.find(account => account.state !== "invalid");
        if (next) root.switchTo(next.login);
    }
    readonly property bool canSwitch: accounts.some(account => !account.active && account.state !== "invalid")
    function save(login: string, name: string, email: string, key: string): void {
        root.start("set", login, [JSON.stringify({ name: name, email: email, key: key })]);
    }
    function moveUp(login: string): void {
        root.start("move", login, []);
    }
    function findEmail(login: string): void {
        root.start("noreply", login, []);
    }
    function signOut(login: string): void {
        root.start("logout", login, []);
    }
    function signInWithToken(token: string): void {
        if (!root.start("login-token", "", [])) return;
        actionProc.write(token + "\n"); // Only ever goes through the pipe
    }
    function signIn(): void {
        if (webProc.running || root.busy) return;
        root.clearError();
        root.code = "";
        root.finishing = false;
        webProc.running = true;
    }
    function cancelSignIn(): void {
        webProc.running = false;
    }
    function openSettings(): void {
        GlobalStates.sidebarRightOpen = false;
        Quickshell.execDetached([`${Directories.scriptPath}/settings.sh`, "github"]);
    }

    function say(message: var): string { // { text, args } of scripts/github_accounts.py, an argument may be such a message too
        if (Array.isArray(message)) return message.map(root.say).join("; ");
        if (typeof message !== "object") return String(message);
        return (message.args ?? []).reduce((text, arg) => text.arg(root.say(arg)), Translation.tr(message.text));
    }
    function clearError(): void {
        root.error = "";
        root.errorLogin = "";
        root.errorCommand = "";
        root.notice = "";
    }
    function start(command: string, login: string, args: var): bool {
        if (root.busy) return false;
        root.clearError();
        root.busyCommand = command;
        root.busyLogin = login;
        actionProc.command = [root.script, command, ...(login ? [login] : []), ...args];
        actionProc.running = true;
        return true;
    }
    function take(line: string, command: string, login: string): void {
        let result;
        try {
            result = JSON.parse(line);
        } catch (e) {
            result = { ok: false, error: Translation.tr("The action failed") };
        }
        if (result.event === "code") {
            root.code = result.code;
            root.codeUrl = result.url;
            Launch.open(result.url);
        } else if (result.event === "finishing") {
            root.finishing = true;
        } else if (result.ok) {
            root.installed = true;
            if (result.accounts) {
                root.accounts = result.accounts;
                if (root.keys.join() !== result.keys.join()) root.keys = result.keys;
                root.gitName = result.gitName;
                root.gitEmail = result.gitEmail;
                root.loaded = true;
            }
            if (result.email) root.emailFound(login, result.email);
            if (result.login) root.notice = Translation.tr("Signed in: %1").arg(result.login);
            if (command === "login-token") root.tokenAccepted();
        } else {
            if (result.code === "no-gh") {
                root.installed = false;
                root.accounts = [];
            }
            root.loaded = true;
            if (result.code === "cancelled" && command === "login-web") return;
            root.error = root.say(result.error);
            root.errorLogin = login;
            root.errorCommand = command;
        }
    }

    readonly property string script: `${Directories.scriptPath}/github_accounts.py`

    Connections {
        target: GlobalStates
        function onSidebarRightOpenChanged() {
            if (!GlobalStates.sidebarRightOpen) return;
            if (!root.busy) root.clearError();
            root.refresh();
        }
    }
    Component.onCompleted: if (GlobalStates.sidebarRightOpen) refresh()

    Process {
        id: statusProc
        command: [root.script, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (root.busy || !text) return; // An action brings its own, newer list
                if (root.errorCommand === "status") root.clearError();
                root.take(text, "status", "");
            }
        }
        onExited: if (!stateFile.loaded) stateFile.reload()
    }
    Process {
        id: actionProc
        stdinEnabled: true
        stdout: StdioCollector { id: actionOutput }
        onExited: {
            root.take(actionOutput.text, root.busyCommand, root.busyLogin);
            root.busyCommand = "";
            root.busyLogin = "";
        }
    }
    Process {
        id: webProc
        command: [root.script, "login-web"]
        stdout: SplitParser {
            onRead: line => root.take(line, "login-web", "")
        }
        onExited: {
            root.code = "";
            root.finishing = false;
        }
    }
    FileView { // The settings window and the panel are separate processes: one sees what the other did
        id: stateFile
        path: `${FileUtils.trimFileProtocol(Directories.state)}/user/github.json`
        watchChanges: true
        printErrors: false
        onFileChanged: {
            reload();
            root.refresh();
        }
    }
}
