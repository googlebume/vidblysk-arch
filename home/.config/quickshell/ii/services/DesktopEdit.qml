pragma Singleton
pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

/**
 * The edit mode of the desktop widgets and the way to an empty workspace and back. What is seen: WidgetEditor.qml.
 * One screen is edited at a time. `trip` remembers where to come back; whoever leaves the empty workspace by himself is not brought back.
 */
Singleton {
    id: root
    property WidgetBoard board: DesktopWidgets // The one that is edited
    readonly property string screenName: board.editedScreen
    readonly property bool raised: active && board.readOnly && !choosing // The lock screen is edited: the window of the wallpaper looks like it and lies over the bar and the Dock
    readonly property bool active: screenName !== ""
    property bool gallery: false
    property string configuring: "" // The id of the widget whose options are open
    property bool choosing: false // The file dialog is open: its window does not end the mode

    // The compositor gives the keys to a window on this layer only if it asks for all of them. It asks for a moment, then the
    // focus stays, and a new window or a menu can still take it
    property bool grabbing: false
    function takeKeys(): void { if (active) { grabbing = true; grabbed.restart(); } }
    Timer { id: grabbed; interval: 200; onTriggered: root.grabbing = false }

    // ---- Workspaces

    property var trip: null // { screen, home, desk, byEdit }
    property var going: null // { screen, from, home, then }
    property int desk: 0 // Where the editing goes on
    readonly property string watched: going?.screen ?? (active ? screenName : trip?.screen ?? "")
    readonly property int current: watched === "" ? 0 : monitorOf(watched)?.activeWorkspace?.id ?? 0

    function monitorOf(name: string): HyprlandMonitor { return Hyprland.monitors.values.find(m => m.name === name) ?? null; }
    function isEmpty(workspace: var): bool { return !workspace || workspace.toplevels.values.length === 0; }
    function goTo(workspace: string): void { Hyprland.dispatch(`hl.dsp.focus({ workspace = "${workspace}" })`); }

    /** To an empty workspace of this screen, then `then(trip)`. The trip is null when it was empty already */
    function travel(name: string, then: var): void {
        const monitor = monitorOf(name), from = monitor?.activeWorkspace;
        if (!from || going || GlobalStates.screenLocked) return;
        GlobalStates.closePopups("");
        GlobalStates.wallpaperSelectorOpen = false;
        if (!monitor.focused) Hyprland.dispatch(`hl.dsp.focus({ monitor = "${name}" })`);
        if (isEmpty(from)) return then(null);
        going = { screen: name, from: from.id, home: from.id > 0 ? String(from.id) : `name:${from.name}`, then };
        late.restart();
        // "empty" may name the empty workspace that another screen shows, and the focus would go there
        if (!Hyprland.monitors.values.some(m => m !== monitor && isEmpty(m.activeWorkspace))) return goTo("emptym");
        const used = Hyprland.workspaces.values.map(w => w.id);
        let free = 1;
        while (used.includes(free)) free++;
        goTo(String(free));
    }
    Timer { id: late; interval: 1500; onTriggered: root.going = null } // The compositor did not go
    onCurrentChanged: Qt.callLater(arrived) // It changes what `current` is made of
    function arrived(): void {
        if (going) {
            if (current === going.from || current === 0) return;
            const { screen, home, then } = going;
            trip = { screen, home, desk: current, byEdit: false };
            going = null;
            late.stop();
            then(trip);
        } else {
            if (active && current !== desk) finish(false);
            if (trip && current !== trip.desk && (watched === trip.screen || current === 0)) trip = null;
        }
    }

    /** The desktop without windows, and back when it is called again */
    function showDesktop(name: string): void {
        if (active) return finish(true);
        const back = trip;
        if (back?.screen === name && current === back.desk && isEmpty(monitorOf(name)?.activeWorkspace)) {
            trip = null;
            goTo(back.home);
        } else travel(name, () => {});
    }

    // ---- Editing

    /** `id`: open the options of this widget, "": open the gallery */
    function start(name: string, id: string, which: WidgetBoard): void {
        if (active && name === screenName && which === board) return show(id);
        finish(false);
        travel(name, made => {
            if (made) trip = Object.assign({}, made, { byEdit: true });
            desk = monitorOf(name)?.activeWorkspace?.id ?? 0;
            board = which;
            board.editedScreen = name;
            takeKeys();
            show(id);
        });
    }
    /** The widgets of the lock screen. The one way in, for the settings and for the lock screen itself: there it begins after the password */
    function startLock(): void {
        if (GlobalStates.screenLocked) lockAsked = true;
        else if (away) { // Asked right after the password
            if (!unlocked.running) unlocked.left = 20;
            unlocked.start();
        } else if (!active || board !== LockWidgets) start(here, "", LockWidgets);
    }
    property bool lockAsked: false // The lock screen may show it, and take it back
    readonly property bool away: Hyprland.monitors.values.some(m => (m.activeWorkspace?.id ?? 0) > 1e9)
    Timer { // While it is locked each screen is on a workspace of its own, see Lock.qml. Going back from there would end the editing
        id: unlocked
        property int left: 0
        interval: 100
        repeat: true
        onTriggered: {
            if (--left > 0 && root.away) return;
            stop();
            if (root.away) return; // They did not come back
            root.startLock();
        }
    }
    function show(id: string): void {
        if (id !== "") configuring = id;
        else gallery = true;
    }
    function finish(goBack: bool): void {
        if (!active) return;
        const back = trip?.byEdit ? trip : null, here = current;
        board.editedScreen = "";
        gallery = false;
        configuring = "";
        sweep.restart();
        if (back) trip = null;
        if (back && goBack && here === back.desk) goTo(back.home);
    }

    Timer { id: sweep; interval: 1500; onTriggered: gc() } // The gallery leaves a lot, and the engine is in no hurry

    Connections {
        target: GlobalStates
        function onScreenLockedChanged(): void {
            if (!GlobalStates.screenLocked) {
                if (root.lockAsked) {
                    unlocked.left = 20;
                    unlocked.start();
                }
                root.lockAsked = false;
                return;
            }
            unlocked.stop();
            root.going = null;
            root.finish(false);
        }
    }
    Connections {
        target: Hyprland
        enabled: root.active && !root.choosing
        function onRawEvent(event): void {
            if (event.name === "openwindow" && event.parse(4)[1] === root.monitorOf(root.screenName)?.activeWorkspace?.name) root.finish(false);
        }
    }

    Connections { // The other lock screen
        target: HyprlockPictures
        function onHeldChanged(): void {
            if (!HyprlockPictures.held) return;
            unlocked.stop();
            root.going = null;
            root.finish(false);
        }
    }

    // ---- Choosing a file, with the dialog of KDE as for the wallpaper

    property var chosen: null
    function choose(from: string, folder: bool, then: var): void {
        if (chooser.running) return;
        chosen = then;
        choosing = true;
        chooser.command = ["env", "QT_QPA_PLATFORMTHEME=kde", "kdialog", folder ? "--getexistingdirectory" : "--getopenfilename", from || Directories.pictures.replace("file://", "")];
        chooser.running = true;
    }
    Process {
        id: chooser
        stdout: StdioCollector { id: answer }
        onExited: code => {
            root.choosing = false;
            const path = answer.text.trim();
            if (code === 0 && path !== "") root.chosen?.(path);
            root.chosen = null;
            root.takeKeys();
        }
    }

    readonly property string here: Hyprland.focusedMonitor?.name ?? Quickshell.screens[0]?.name ?? ""
    GlobalShortcut {
        name: "desktopWidgetsEdit"
        description: "Edit the widgets of the desktop, or finish it"
        onPressed: root.active ? root.finish(true) : root.start(root.here, "", DesktopWidgets)
    }
    GlobalShortcut {
        name: "showDesktop"
        description: "Show the desktop without windows, or go back"
        onPressed: root.showDesktop(root.here)
    }
    IpcHandler {
        target: "desktopEdit"
        function open(): void { root.start(root.here, "", DesktopWidgets); }
        function lock(): void { root.startLock(); }
        function close(): void { root.finish(true); }
        function desktop(): void { root.showDesktop(root.here); }
    }
}
