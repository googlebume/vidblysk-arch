pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common
import "../modules/common/functions/bytes.js" as Bytes

/**
 * What is installed on this computer, see scripts/installed_apps.py. Reads nothing until the page of the settings opens.
 * An action runs in a process of its own: it goes on when the window closes, and `attach` finds it again.
 */
Singleton {
    id: root
    property var sources: ({}) // Source -> items, the order of arrival does not matter
    property var errors: ({}) // Source -> text
    property var updates: ({}) // Source -> { id: version }
    property var updateErrors: ({})
    property real checkedAt: 0
    property bool loaded: false
    readonly property bool loading: listProc.running
    readonly property bool searching: updatesProc.running
    property var gone: null // What was just deleted keeps its place, with the result in it, until something else is opened
    readonly property var items: {
        const all = [].concat(...Object.values(root.sources));
        return root.gone && !all.some(item => item.id === root.gone.id) ? [...all, root.gone] : all;
    }
    readonly property var versions: { // id -> version of the update
        const all = Object.assign({}, ...Object.values(root.updates));
        for (const item of root.items) if (item.id.startsWith("pacman:") && all[item.id] === item.version) delete all[item.id]; // Updated in the meantime
        return all;
    }

    // Updates of apps. The system is another matter: Arch updates it as a whole, see the page "About"
    readonly property var groups: ["aur", "flatpak", "runtime", "npm", "uv"]
    readonly property var newer: { // Group -> [id]
        const found = {};
        for (const group of root.groups) found[group] = [];
        for (const item of root.items)
            if (root.versions[item.id] !== undefined && !item.linked && !item.gone) found[item.runtime ? "runtime" : item.source]?.push(item.id);
        return found;
    }
    readonly property int newerCount: Object.values(newer).reduce((sum, ids) => sum + ids.length, 0)
    readonly property int withSystem: items.filter(item => item.app && item.source === "repo" && versions[item.id] !== undefined).length
    property bool appsChecked: false // The cache of checkupdates knows only the repositories
    property var progress: [] // [{ group, state: waiting | running | done, ok, updated, total, error }] of the last update of many apps
    property var terminalState: null // The same for AUR, it goes on in a terminal
    readonly property bool terminalRuns: terminalProc.running

    property string busyId: ""
    property string busyCommand: ""
    readonly property bool busy: busyId !== "" || actionProc.running || checkProc.running
    property var notice: null // { id, title, text, error }: the result of the last action

    property bool watched: false // The page is on the screen
    property bool seen: true // The last result was on the screen

    signal checked(string id, string way, var result, bool changed) // What would be deleted, or { error }. Ask the user
    signal searched // A search for updates is over

    readonly property var script: ["python3", "-B", `${Directories.scriptPath}/installed_apps.py`]

    function open(): void { // The page is on the screen
        root.watched = true;
        if (root.seen && !root.busy) {
            root.gone = null;
            root.notice = null;
            root.progress = [];
        }
        if (root.seen && !root.terminalRuns) root.terminalState = null;
        root.seen = true;
        root.refresh();
        if (!root.busy) root.act("attach", "", []);
    }
    function refresh(): void {
        if (listProc.running) listProc.again = true;
        else listProc.running = true;
    }
    function findUpdates(): void {
        root.updateErrors = {};
        updatesProc.running = true;
    }
    function check(id: string, way: string): void { // "keep" or "all", see the script
        if (root.busyId !== "" || actionProc.running) return;
        root.notice = null;
        checkProc.id = id;
        checkProc.way = way;
        checkProc.exec([...root.script, "check", id, way]);
    }
    function stopCheck(): void { // Nobody waits for the answer any more
        checkProc.id = "";
        checkProc.running = false;
    }
    function remove(id: string, way: string, names: var): void {
        root.stopCheck();
        root.act("remove", id, [way, JSON.stringify(names)]);
    }
    function update(id: string): void {
        root.act("update", id, []);
    }
    function updateMany(chosen: var): void { // Groups. AUR asks its questions in a terminal, the rest goes on here
        const ids = [].concat(...chosen.filter(group => group !== "aur").map(group => root.newer[group]));
        root.progress = [];
        if (ids.length > 0) root.act("update-many", "all", [JSON.stringify(ids)]);
        if (chosen.includes("aur")) root.updateInTerminal("all");
    }
    function updateInTerminal(id: string): void {
        if (terminalProc.running) return;
        if (!root.busy) root.notice = null;
        terminalProc.id = id;
        root.terminalState = { group: "aur", state: "running", total: id === "all" ? root.newer.aur.length : 1 };
        terminalProc.exec([...root.script, "terminal", id, Config.options.apps.terminal]);
    }
    function act(command: string, id: string, args: var): void {
        if (root.busyId !== "" || actionProc.running) return;
        if (id) root.notice = null;
        root.busyId = id;
        root.busyCommand = id ? command : "";
        actionProc.exec([...root.script, command, ...(id && id !== "all" ? [id] : []), ...args]);
    }

    function say(message: var): string { // { text, args } of the script
        if (typeof message === "string" && message !== "") return message;
        if (typeof message === "number") return String(message);
        if (typeof message?.text === "string" && message.text !== "") return Array.from(message.args ?? []).reduce((text, arg) => text.arg(root.say(arg)), Translation.tr(message.text));
        if (message?.text) return root.say(message.text);
        if (message !== "") console.warn("[InstalledApps] An error of an unknown shape:", typeof message, JSON.stringify(message)); // The user gets words in any case
        return Translation.tr("The action failed");
    }
    function parse(line: string): var {
        try {
            const result = JSON.parse(line);
            if (result.details) console.warn("[InstalledApps]", result.details); // The words of the program itself are not for the user
            return result;
        } catch (e) {
            return { event: "done", ok: false };
        }
    }
    function report(id: string, title: string, text: string, error: bool): void {
        root.notice = { id: id, title: title, text: text, error: error };
        root.seen = root.watched;
    }
    function titleOf(id: string): string {
        return root.items.find(item => item.id === id)?.title ?? id.replace(/^\w+:/, "");
    }
    function forget(openId: string): void { // Another app is open now: the last result is old
        if (root.gone && root.gone.id !== openId) root.gone = null;
        if (root.notice && root.notice.id !== openId) root.notice = null;
    }
    function took(line: string): void { // One line of the running action
        const result = root.parse(line);
        if (result.event === "start") {
            root.busyId = result.id;
            root.busyCommand = result.command;
            return;
        }
        if (result.event === "plan") {
            root.progress = result.groups.map(group => Object.assign({ state: "waiting" }, group));
            return;
        }
        if (result.event === "group") {
            root.progress = root.progress.map(row => row.group === result.group ? Object.assign({}, row, result) : row);
            return;
        }
        const id = root.busyId, command = root.busyCommand;
        root.busyId = "";
        root.busyCommand = "";
        if (!id) return;
        const title = id === "all" ? "" : root.items.find(item => item.id === id)?.title ?? result.title ?? root.titleOf(id);
        const more = result.extra?.length > 0 ? Translation.tr("Also gone, although you did not confirm it: %1").arg(result.extra.join(", ")) : "";
        if (result.code === "changed") {
            root.report(id, title, root.say(result.error), true);
            root.checked(id, result.way, Object.assign({}, result, { error: "" }), true); // Not a failure: a new list to confirm
        } else if (!result.ok) {
            root.report(id, title, [root.say(result.error), more].filter(part => part).join(" "), result.code !== "cancelled");
        } else if (command === "update-many") { // Every group has its own result already
            root.seen = root.watched;
            result.updated.forEach(root.dropUpdate);
        } else if (command === "update") {
            root.report(id, title, result.same ? Translation.tr("There is no newer version") : Translation.tr("Updated. The version now: %1").arg(result.version), false);
            root.dropUpdate(id);
        } else {
            const item = root.items.find(item => item.id === id);
            if (item && !result.kept.includes(item.name)) root.gone = Object.assign({}, item, { gone: true });
            const freed = result.trash ? Translation.tr("The file is in the trash. It takes space until you empty the trash.")
                : result.freed > 0 ? Translation.tr("Deleted. More free space on the disk: %1").arg(Bytes.format(result.freed, Translation.tr, Translation.locale))
                : Translation.tr("Deleted. The free space on the disk is the same.");
            const left = result.kept.length > 0 ? Translation.tr("Not deleted: %1").arg(result.kept.join(", ")) : "";
            root.report(id, title, [freed, left, more].filter(part => part).join(" "), left !== "" || more !== "");
        }
        root.refresh();
    }
    function dropUpdate(id: string): void {
        const next = {};
        for (const source in root.updates) {
            next[source] = Object.assign({}, root.updates[source]);
            delete next[source][id];
        }
        root.updates = next;
    }
    function put(property: string, key: string, value: var): void { // null takes the key away
        const next = Object.assign({}, root[property]);
        if (value === null) delete next[key];
        else next[key] = value;
        root[property] = next;
    }

    Process {
        id: listProc
        property bool again: false
        command: [...root.script, "list", Translation.languageCode]
        stdout: SplitParser {
            onRead: line => {
                const result = root.parse(line);
                if (result.event === "source") {
                    if (result.items) root.put("sources", result.source, result.items);
                    root.put("errors", result.source, result.items ? null : root.say(result.error));
                } else if (result.event === "updates" && !root.searching) {
                    if (result.checked * 1000 < root.checkedAt) return; // Found here a moment ago
                    root.put("updates", result.source, result.versions);
                    root.checkedAt = result.checked * 1000;
                }
            }
        }
        onExited: {
            root.loaded = true;
            if (again) {
                again = false;
                running = true;
            }
        }
    }
    Process {
        id: updatesProc
        onExited: {
            root.appsChecked = true;
            root.searched();
        }
        command: [...root.script, "find-updates"]
        stdout: SplitParser {
            onRead: line => {
                const result = root.parse(line);
                if (result.event !== "updates") return;
                if (result.versions) root.put("updates", result.source, result.versions);
                root.put("updateErrors", result.source, result.versions ? null : root.say(result.error));
                if (result.versions) root.checkedAt = result.checked * 1000;
            }
        }
    }
    Process {
        id: checkProc
        property string id: ""
        property string way: ""
        function answer(result: var): void {
            const asked = id;
            id = "";
            if (asked) root.checked(asked, way, result.ok ? result : { error: root.say(result.error) }, false);
        }
        stdout: SplitParser { onRead: line => checkProc.answer(root.parse(line)) }
        onExited: if (!running) answer({}) // Without a line something went wrong with the script itself
    }
    Process {
        id: terminalProc
        property string id: ""
        function finish(result: var): void {
            if (!id) return;
            const single = id !== "all";
            if (!result.ok && single) root.report(id, root.titleOf(id), root.say(result.error), true);
            root.terminalState = single && !result.ok ? null : Object.assign({}, root.terminalState, { state: "done", ok: result.finished === true, error: result.ok ? null : result.error });
            root.seen = root.watched;
            id = "";
            root.refresh(); // With the new versions the finished updates leave the count
        }
        stdout: SplitParser { onRead: line => terminalProc.finish(root.parse(line)) }
        onExited: finish({})
    }
    Process {
        id: actionProc
        stdout: SplitParser { onRead: line => root.took(line) }
        onExited: { // Without a last line something went wrong with the script itself
            if (root.busyId) root.took("");
        }
    }
}
