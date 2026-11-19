pragma Singleton
pragma ComponentBehavior: Bound
import qs
import qs.modules.common
import qs.modules.common.functions
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * The picture after a snip and the quick look of any picture. The windows are in QuickLookPanels.qml, they exist only while there is something to show.
 * For everyone: `QuickLook.open("/path/to a picture.jpg")`, or with the place it grows from: `QuickLook.open(path, QuickLook.placeOf(item))`.
 */
Singleton {
    id: root

    // { path, file, kept, width, height, screen }: `path` is what is drawn, `file` what the actions work with, `kept`: only in the cache
    property var snip: null
    property var shown: null // { path, file, kept, own, rect, radius, screen }. `own`: a snip, it can be saved and deleted
    property bool landed: true // The open picture is back in the corner, the small one takes over
    property bool carrying: false // The small picture is dragged. Its window must live to the end of that
    readonly property string keepDir: FileUtils.trimFileProtocol(`${Directories.cache}/media/snips`)
    readonly property string saveDir: FileUtils.trimFileProtocol(`${Directories.pictures}/Screenshots`)
    signal finished(string action, bool ok, string text)

    function open(path: string, from: var): bool {
        const file = plain(path);
        if (!file.startsWith("/") || GlobalStates.screenLocked) return false;
        show({ path: file, file: file, kept: false, own: false, rect: from?.rect ?? null, radius: from?.radius ?? 0, screen: from?.screen ?? "" });
        return true;
    }
    function openSnip(rect: var, radius: real): void {
        if (!snip) return;
        landed = false;
        show(Object.assign({}, snip, { own: true, rect: rect, radius: radius }));
    }
    function show(what: var): void {
        shown = what;
        GlobalStates.quickLookOpen = true;
    }
    function close(): void { GlobalStates.quickLookOpen = false; }
    /** Where an item is on its screen. `x`, `y`: the place of its window, 0 for one that covers the screen */
    function placeOf(item: Item, x: real, y: real, radius: real): var {
        const r = item.mapToItem(null, 0, 0, item.width, item.height);
        return { rect: Qt.rect(r.x + (x || 0), r.y + (y || 0), r.width, r.height), radius: radius || 0, screen: item.QsWindow.window?.screen?.name ?? "" };
    }
    /** The small picture goes at once. True when there was one: a new snip has to wait a moment, or it would be in it */
    function putAway(): bool {
        if (!snip) return false;
        snip = null;
        return true;
    }

    // A path, or a link with file://
    function plain(path: string): string {
        if (path.startsWith("file://")) try { return decodeURIComponent(path.slice(7)); } catch (e) { return path.slice(7); }
        return path.replace(/^~(?=\/)/, FileUtils.trimFileProtocol(Directories.home));
    }
    function urlOf(path: string): string { return path ? "file://" + path.split("/").map(encodeURIComponent).join("/") : ""; }

    // Screenshots
    property int last: 0
    function take(source: string, geometry: string, width: real, height: real, screen: string): void {
        const n = ++last;
        const save = FileUtils.trimFileProtocol(Config.options.screenSnip.savePath);
        // In a session of its own: a reload of the shell in this moment does not stop the copying
        run(["setsid", "-f", "-w", "bash", script, "snip", source, geometry, keepDir, save], (code, text) => {
            if (!save) holding = true;
            if (n !== last || !text) return; // A later one is there already, or there is no file: the clipboard has it anyway
            snip = { path: text, file: text, kept: !save, width: width, height: height, screen: screen };
        });
    }

    // Actions of the quick look
    readonly property string script: Quickshell.shellPath("modules/ii/quickLook/quickLook.sh")
    property bool busy: false
    function act(action: string, args: list<string>, then: var): void {
        if (busy) return;
        busy = true;
        run(["bash", script, action, ...args], (code, text) => {
            busy = false;
            if (code === 0) then?.(text);
            finished(action, code === 0, text);
        });
    }
    function copy(angle: int): void { if (shown) act("copy", [shown.file, `${angle}`]); }
    function edit(angle: int): void { if (shown) act("edit", [Config.options.regionSelector.annotation.useSatty ? "satty" : "swappy", shown.file, `${angle}`]); }
    function save(angle: int): void {
        if (!shown?.kept) return;
        const was = shown.file;
        act("save", [was, `${angle}`, saveDir], text => { // The one in the cache stays: a program may still be reading it after a drop
            if (shown?.file === was) shown = Object.assign({}, shown, { file: text, kept: false });
            if (snip?.file === was) snip = Object.assign({}, snip, { file: text, kept: false });
        });
    }
    /** Own snips only. One in the cache is just erased, a saved one goes to the trash. `forever`: there is no trash for it and the person agreed */
    function remove(forever: bool): void {
        if (!shown?.own) return;
        const was = shown.file;
        const cached = shown.path === was ? "" : shown.path; // It was saved from the cache, that one goes too
        act(shown.kept || forever ? "drop" : "trash", [was], () => {
            if (cached) run(["bash", script, "drop", cached], () => {});
            if (snip?.file === was) snip = null;
        });
    }

    function measure(path: string, then: var): void {
        run(["bash", script, "size", path], (code, text) => then(...text.split(" ").map(Number)));
    }

    // Files in the cache live less than a day, also when the shell or the computer was off in between
    property bool holding: false
    function sweep(): void { run(["bash", script, "sweep", keepDir], (code, text) => holding = Number(text) > 0); }
    Timer { interval: 30 * 60000; repeat: true; running: root.holding; onTriggered: root.sweep() }

    function run(command: list<string>, then: var): void { worker.createObject(root, { command: command, then: then, running: true }); }
    Component {
        id: worker
        Process {
            id: process
            property var then
            property int code: -1
            property bool read: false
            function end(): void { // The exit may be known before the last of the text
                if (code < 0 || !read) return;
                then(code, out.text.replace(/\n$/, ""));
                destroy();
            }
            stdout: StdioCollector { id: out; onStreamFinished: { process.read = true; process.end(); } }
            onExited: exitCode => { code = exitCode; end(); }
        }
    }

    Connections {
        target: GlobalStates
        function onScreenLockedChanged(): void {
            if (!GlobalStates.screenLocked) return;
            root.snip = null;
            root.close();
        }
        function onRegionSelectorOpenChanged(): void { if (GlobalStates.regionSelectorOpen) root.putAway(); }
    }
}
