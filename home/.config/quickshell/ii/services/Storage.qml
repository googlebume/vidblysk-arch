pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common
import "../modules/common/functions/bytes.js" as Bytes
import "../modules/common/functions/messages.js" as Messages

/**
 * What takes up the disk and what can be cleaned, see scripts/storage.py. Only the Settings window uses it: the shell counts nothing.
 */
Singleton {
    id: root
    // What was found
    property var disk: null // { total, used, free }
    property var categories: ({})
    property var sources: ({}) // source → items: { id, group: safe|check, kind?, title | name, size, least?, date?, detail?, note?, blocked?, root?, names?, lasting?: is not created again }
    readonly property var items: [].concat(...Object.values(sources)).sort((a, b) => b.size - a.size)
    property var problems: ({}) // source → message
    property string docker: "" // running, stopped, absent, remote, failed
    property real countedAt: 0 // The folders, ms
    property bool loaded: false // The last result is here

    // Folders, from the last full scan
    property string home: ""
    property var folders: null // { path: [names], size, rows: [{ name, size, open, denied }], rest }
    property string folderError: ""

    // The scan
    readonly property bool scanning: scanProc.running
    property bool full: false
    property var progress: null // { counted, expected, files, projects, rows } while the folders are counted
    property string scanError: ""

    // The cleanup
    readonly property bool busy: actionProc.running || elsewhere
    property bool elsewhere: false // Another window started it, or this one before it was closed
    property string busyCommand: ""
    property var steps: ({}) // id → { state: running|done|failed|skipped|cancelled, error }
    property var titles: ({}) // id → name, the items themselves are gone after a cleanup
    property int stepCount: 0
    property var result: null // { freed, done, count, failures: [{ name, text, failed }], cancelled }
    property string error: ""

    signal planned(var ids, var packages)

    function open(): void { // The page is shown. The last result comes at once, a new list of what can be cleaned in a few seconds
        if (!root.loaded) cachedProc.running = true;
        else if (!root.scanning && !root.busy) root.scan(false);
    }
    function scan(full: bool): void {
        if (root.scanning || root.busy) return;
        root.full = full;
        root.scanError = "";
        root.progress = null;
        root.problems = {};
        scanProc.stopped = false;
        scanProc.running = true;
    }
    function cancelScan(): void {
        scanProc.stopped = true;
        scanProc.running = false; // The script takes its `du` along
    }
    function enter(path: var): void { // Names from the home folder
        folderProc.running = false;
        folderProc.command = [root.script, "folders", JSON.stringify(path)];
        folderProc.running = true;
    }
    function plan(ids: var): void { // All packages that would go with these
        root.start("plan", { ids: ids });
        actionProc.ids = ids;
    }
    function clean(items: var, packages: var): void {
        root.titles = Object.assign({}, ...items.map(item => ({ [item.id]: root.nameOf(item) })));
        root.stepCount = items.length;
        const images = items.filter(item => item.names); // Only an image that still has just these names goes
        root.start("clean", { ids: items.map(item => item.id), packages: packages, names: Object.assign({}, ...images.map(item => ({ [item.id]: item.names }))) });
    }
    function keep(item: var): void {
        root.titles = { [item.id]: root.nameOf(item) };
        root.start("keep", { ids: [item.id] });
    }
    function forgetResult(): void {
        root.result = null;
        root.error = "";
    }

    function start(command: string, input: var): void {
        if (root.busy) return;
        if (command === "clean" && root.scanning) { // Its list would be older than the cleanup
            actionProc.again = root.full;
            root.cancelScan();
        }
        root.forgetResult();
        root.steps = {};
        root.busyCommand = command;
        actionProc.ended = false;
        actionProc.command = [root.script, command];
        actionProc.running = true;
        actionProc.write(JSON.stringify(input) + "\n");
    }

    function nameOf(item: var): string {
        return item.name ?? Translation.tr(item.title);
    }
    function size(bytes: real): string {
        return Bytes.format(bytes, Translation.tr, Translation.locale);
    }
    function sizeOf(item: var): string { // Other images may share a part of it
        return item.least ? Translation.tr("%1 or more").arg(root.size(item.size)) : root.size(item.size);
    }
    function say(message: var): string { // { text, args } of the script. Words in any case, so ask only if there is a message
        return Messages.say(message, Translation.tr, problem => console.warn("[Storage]", problem));
    }

    function take(line: string, from: string): void {
        let event;
        try {
            event = JSON.parse(line);
        } catch (e) {
            console.warn("[Storage] Not an event:", line);
            return;
        }
        if (event.details) console.warn("[Storage]", event.id ?? event.source ?? from, event.details); // What the programs have said is only for the journal
        if (event.event === "disk") root.disk = event.disk;
        else if (event.event === "items") root.sources = Object.assign({}, root.sources, { [event.source]: event.items });
        else if (event.event === "problem") root.problems = Object.assign({}, root.problems, { [event.source]: event.error });
        else if (event.event === "docker") root.docker = event.state;
        else if (event.event === "categories") root.categories = event.categories;
        else if (event.event === "progress") root.progress = event;
        else if (event.event === "step") root.steps = Object.assign({}, root.steps, { [event.id]: event });
        else if (event.event === "folders") {
            root.home = event.home;
            root.countedAt = event.at * 1000;
            const inside = root.folders?.path ?? [];
            if (inside.length === 0 || from === "cached") root.folders = event;
            else root.enter(inside);
        } else if (event.event === "end") {
            root.end(event, from);
        }
    }
    function end(event: var, from: string): void {
        if (from === "action") actionProc.ended = true;
        const error = event.ok ? "" : root.say(event.error);
        if (from === "cached") {
            root.loaded = true;
            root.elsewhere = event.busy ?? false;
            if (root.elsewhere) waitProc.running = true;
            else root.scan(!event.treeAt); // The first time everything is counted
        } else if (from === "scan") {
            root.scanError = error;
        } else if (from === "folders") {
            if (event.ok) root.folders = event;
            root.folderError = error;
        } else if (root.busyCommand === "plan") {
            if (event.ok) root.planned(actionProc.ids, event.packages);
            root.error = error;
        } else if (event.ok && root.busyCommand === "clean") {
            const ended = Object.values(root.steps);
            root.result = {
                freed: event.freed, done: event.done, count: event.count,
                cancelled: ended.length > 0 && ended.every(step => step.state === "cancelled"),
                failures: Messages.together(ended.filter(step => step.state !== "done").map(step => ({
                    name: root.titles[step.id] ?? step.id,
                    failed: step.state === "failed",
                    text: step.state === "cancelled" ? Translation.tr("Canceled") : root.say(step.error)
                })))
            };
        } else if (event.code !== "cancelled") {
            root.error = error;
        }
    }

    readonly property string script: `${Directories.scriptPath}/storage.py`

    Process {
        id: cachedProc
        command: [root.script, "cached"]
        stdout: SplitParser { onRead: line => root.take(line, "cached") }
    }
    Process {
        id: scanProc
        property bool stopped: false
        command: [root.script, "scan", root.full ? "full" : "quick"]
        stdout: SplitParser { onRead: line => root.take(line, "scan") }
        onExited: code => {
            root.progress = null;
            if (code !== 0 && !stopped) root.scanError = Translation.tr("Cannot count the sizes");
        }
    }
    Process {
        id: folderProc
        stdout: SplitParser { onRead: line => root.take(line, "folders") }
    }
    Process { // Of a cleanup only the part that reports: closing the window does not stop the work
        id: actionProc
        property var ids: []
        property bool again: false // A full scan was stopped for it
        property bool ended: false // It has told how it went
        stdinEnabled: true
        stdout: SplitParser { onRead: line => root.take(line, "action") }
        onExited: {
            if (!ended) root.error = Translation.tr("The cleanup stopped before its end. Look at the list again.");
            const cleaned = root.busyCommand === "clean", full = again;
            root.busyCommand = "";
            root.steps = {};
            again = false;
            if (cleaned) Qt.callLater(() => root.scan(full));
        }
    }
    Process {
        id: waitProc
        command: [root.script, "wait"]
        onExited: {
            root.elsewhere = false;
            root.scan(false);
        }
    }
}
