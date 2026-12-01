pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.modules.common
import qs.modules.common.functions
import "../modules/common/functions/windowPlaces.js" as Places

/**
 * Remembers the workspace of every window, and after login puts the windows of the apps from "Open after login" where the settings say:
 * back to their last workspaces, to a certain one, or into the Dock. Only the main shell loads it.
 *
 * Once in a session: a reload of the shell only goes on remembering. A window that the user moves meanwhile is left alone.
 */
Singleton {
    id: root
    function load(): void {} // Creates it

    readonly property string background: "special:minimized" // See hypr/custom/windows.lua
    property var memory: ({})
    property var plans: ({}) // By class: { place: "" for the last ones, slots, windows, placed, sent, free }
    property bool known: false // Whether this is a login, and which apps it starts
    property bool restoring: false
    property real deadline: 0

    // ---- After login

    function begin(apps: var): void {
        const places = Array.from(Config.options.autostart.places);
        const next = {};
        for (const app of apps) {
            const chosen = String(places.find(place => place.file === app.file)?.place ?? "");
            const plan = {
                place: chosen === "background" ? root.background : /^[1-9]\d*$/.test(chosen) ? chosen : "",
                slots: app.classes.map(name => root.memory[name]?.windows).find(windows => windows?.length > 0) ?? [],
                windows: [], placed: {}, sent: {}, free: {}
            };
            for (const name of app.classes) next[name] = plan;
        }
        root.plans = next;
        root.restoring = true;
        root.known = true;
        root.look();
    }
    function finish(): void {
        root.restoring = false;
        root.plans = {};
        settled.restart();
    }

    function look(): void {
        for (const client of HyprlandData.windowList) {
            const plan = root.plans[Places.keyOf(client)];
            if (plan) root.meet(plan, client.address, client.title, Places.placeOf(client));
        }
        for (const plan of new Set(Object.values(root.plans))) root.arrange(plan);
    }
    function meet(plan: var, address: string, title: string, place: string): void {
        const window = plan.windows.find(window => window.address === address);
        if (window) {
            window.title = title;
            window.place = place;
            // The list of windows may be a moment behind what was sent
            if (plan.placed[address] && plan.placed[address] !== place && Date.now() - plan.sent[address] > 1500) plan.free[address] = true;
            return;
        }
        plan.windows.push({ address, title, place });
        if (!over.running) return;
        over.interval = Math.max(25000, root.deadline - Date.now()); // Its other windows and the final titles may still come
        over.restart();
    }
    function arrange(plan: var): void {
        const targets = plan.place === "" ? Places.assign(plan.slots, plan.windows) : null;
        for (const window of plan.windows) {
            const target = targets ? targets[window.address] : plan.place;
            if (!target || plan.free[window.address] || target === (plan.placed[window.address] ?? window.place)) continue;
            plan.placed[window.address] = target;
            plan.sent[window.address] = Date.now();
            Hyprland.dispatch(`hl.dsp.window.move({ window = "address:${window.address}", workspace = "${target}", follow = false })`);
        }
    }

    Connections { // Before the list of windows is read again, so that a window hardly shows on the wrong workspace
        target: Hyprland
        enabled: root.restoring
        function onRawEvent(event) {
            if (event.name !== "openwindow") return;
            const [address, workspace, name, ...title] = event.data.split(",");
            const plan = root.plans[name.toLowerCase()];
            if (!plan) return;
            root.meet(plan, `0x${address}`, title.join(","), workspace);
            root.arrange(plan);
        }
    }
    Timer { // Of the plans. Later windows are opened by the user
        id: over
        interval: 60000
        onTriggered: root.finish()
    }
    Process { // Says which apps start, then waits for the same moment as they do (systemd/user/app-@autostart.service.d)
        id: login
        command: ["bash", "-c", `mark="$XDG_RUNTIME_DIR/ii-window-places-$HYPRLAND_INSTANCE_SIGNATURE"
            [ -e "$mark" ] && exit 3
            touch "$mark"
            "$1" started
            ~/.config/hypr/hyprlock/lock.sh wait`, "bash", Quickshell.shellPath("scripts/default_apps.py")]
        stdout: SplitParser {
            onRead: line => {
                try {
                    root.begin(JSON.parse(line));
                } catch (e) {
                    console.warn("[WindowPlaces] Cannot read the apps that start after login:", e);
                }
            }
        }
        onExited: {
            root.known = true;
            if (!root.restoring) return settled.restart();
            root.deadline = Date.now() + 60000;
            over.interval = 60000;
            over.restart();
        }
    }

    // ---- Memory

    Connections {
        target: HyprlandData
        enabled: root.known
        function onWindowListChanged() {
            if (root.restoring) root.look();
            settled.restart();
        }
    }
    function remember(sure: bool): void {
        const result = Places.remember(root.memory, HyprlandData.windowList, Object.keys(root.plans), sure, Date.now());
        if (!result.waiting) closed.stop();
        else if (!closed.running) closed.start();
        const text = JSON.stringify(result.memory);
        if (text === JSON.stringify(root.memory)) return;
        root.memory = result.memory;
        file.setText(text);
    }
    Timer {
        id: settled
        interval: 1500
        onTriggered: root.remember(false)
    }
    Timer { // Fewer windows: closed by the user, unless the computer shuts down before this
        id: closed
        interval: 8000
        onTriggered: root.remember(true)
    }
    readonly property bool ready: Config.ready && file.read
    onReadyChanged: if (ready) login.running = true
    FileView {
        id: file
        property bool read: false
        path: `${FileUtils.trimFileProtocol(Directories.state)}/user/window_places.json`
        printErrors: false
        onLoaded: {
            if (read) return;
            try {
                root.memory = JSON.parse(text()) ?? {};
            } catch (e) {
                console.warn("[WindowPlaces] The file is damaged, starting anew:", e);
            }
            read = true;
        }
        onLoadFailed: read = true
    }
}
