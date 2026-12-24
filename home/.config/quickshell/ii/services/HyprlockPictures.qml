pragma Singleton
pragma ComponentBehavior: Bound
import qs.modules.common
import qs.modules.common.functions
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "../modules/common/functions/desktopGrid.js" as Grid

/**
 * The widgets of the lock screen for hyprlock, which can only show pictures. HyprlockConfig.qml writes where they are into its settings and tells `zones` and `ground`,
 * HyprlockBoard.qml draws them while hyprlock holds the screen, scripts/hyprlock_pictures.sh puts them in place and takes them away.
 * The place and the size are in the name of a file: settings from before the last login cannot show a picture in a wrong place, only miss it.
 */
Singleton {
    id: root
    readonly property string dir: `${Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"}/ii-lock-widgets`
    readonly property int pad: 32 // Around a widget, for its shadow
    property bool held: false // hyprlock is on the screen
    property var zones: null // { screen name: [rect] }: its clock and its bar, in px of the screen. null: not known yet
    property var ground: ({ color: "#000000", picture: "", dim: "transparent" }) // What it has behind the widgets

    /** devicePixelRatio of a screen is whole, 2 for 1.5. The window of the wallpaper knows better */
    property var scales: ({})
    function tellScale(name: string, scale: real): void { if (scale > 0 && scales[name] !== scale) scales = Object.assign({}, scales, { [name]: scale }); }
    function scaleOf(screen: var): real { return scales[screen?.name] || Hyprland.monitors.values.find(m => m.name === screen?.name)?.scale || (screen?.devicePixelRatio ?? 1); }
    function placesOn(screen: var): var {
        const grid = LockWidgets.gridOf(screen), taken = (zones?.[screen.name] ?? []).map(area => Grid.zone(grid, area.x, area.y, area.width, area.height));
        return Grid.layout(grid, LockWidgets.on(screen.name).map(entry => ({ id: entry.id, size: LockWidgets.extentOf(entry), column: entry.column, row: entry.row })), taken);
    }
    /** All of a screen: { id, type, x, y, width, height, file }, with the room for the shadow. In real pixels, as hyprlock counts */
    function picturesOn(screen: var): var {
        const places = placesOn(screen), scale = scaleOf(screen);
        return Object.keys(places).map(id => {
            const entry = LockWidgets.known[id], box = LockWidgets.boxOf(screen, LockWidgets.shownExtent(entry, places[id]), places[id]);
            const [x, y, width, height] = [box.x - pad, box.y - pad, box.width + pad * 2, box.height + pad * 2].map(value => Math.round(value * scale));
            return { id, type: entry.type, x, y, width, height, file: `${screen.name}_${id}_${x}_${y}_${width}_${height}`.replace(/[^\w-]/g, "-") + ".png" };
        });
    }

    function put(files: var): void { helper.write(`put ${files.join(" ")}\n`); }
    /** `at` as `hyprctl cursorpos` says it. The buttons are where the widgets have them now */
    function pressAt(at: string): bool {
        const [x, y] = at.split(",").map(Number), screen = Quickshell.screens.find(s => x >= s.x && y >= s.y && x < s.x + s.width && y < s.y + s.height);
        const spot = !held || !screen ? null : (LockWidgets.presses[screen.name] ?? []).find(one => x - screen.x >= one.x && y - screen.y >= one.y && x - screen.x < one.x + one.width && y - screen.y < one.y + one.height);
        return spot ? LockWidgets.press(spot.action) : false;
    }

    property bool again: false
    function look(): void {
        if (helper.running) again = true; // Still at the lock before
        else helper.running = true;
    }
    Process {
        id: helper
        running: true // The shell may start under hyprlock: after the login, or after a crash
        stdinEnabled: true
        // Not the script itself: it has to outlive the shell for a moment, and the shell may kill what it has started
        command: ["bash", "-c", '"$1" <&0 & wait $!', "_", `${FileUtils.trimFileProtocol(Directories.scriptPath)}/hyprlock_pictures.sh`]
        stdout: SplitParser { onRead: line => { if (line === "held") root.held = true; } }
        onExited: {
            root.held = false;
            if (root.again) Qt.callLater(root.look);
            root.again = false;
        }
    }
    Timer { running: root.held; interval: 60000; repeat: true; onTriggered: helper.write("alive\n") }
    IpcHandler {
        target: "hyprlock"
        function held(): void { root.look(); } // From lock.sh
        function press(at: string): bool { return root.pressAt(at); } // From the settings of hyprlock
    }
}
