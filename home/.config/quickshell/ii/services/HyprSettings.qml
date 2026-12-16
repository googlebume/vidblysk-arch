pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common
import qs.modules.common.functions

/**
 * Hyprland options chosen in the Settings window. They live in ~/.config/hypr/custom/settings.lua, one key per line,
 * and are applied by hyprland/shellOverrides/settings.lua. Hyprland reloads by itself once the file changes.
 * Unlike HyprlandConfig, whose overrides are temporary (game mode resets them), these stay.
 * To show an option in the UI, use HyprOption.
 */
Singleton {
    id: root
    property var values: ({})
    property bool ready: false

    function set(key: string, value: var): void {
        setMany({ [key]: value });
    }
    function setMany(entries: var): void {
        root.values = Object.assign({}, root.values, entries);
        writeTimer.restart();
        for (const key in entries)
            if (typeof entries[key] === "number" && !/^(device|monitor|cursor_theme):/.test(key)) live.queue[key] = entries[key];
        live.next();
    }
    function reset(keys: list<string>): void { // Back to what the Hyprland config files say
        const kept = Object.assign({}, root.values);
        for (const key of keys) delete kept[key];
        root.values = kept;
        writeTimer.restart();
    }

    function parse(text: string): var {
        const result = {};
        for (const line of text.split("\n")) {
            const match = line.match(/^\s*\["(.+?)"\]\s*=\s*(.+?),?\s*$/);
            if (!match) continue;
            try {
                result[match[1]] = JSON.parse(match[2]);
            } catch (e) {
                console.warn(`[HyprSettings] Skipped: ${line}`);
            }
        }
        return result;
    }
    function write(): void {
        const header = file.text().split("\n").filter(line => line.startsWith("--"));
        const rows = Object.keys(root.values).sort().map(key => `    ["${key}"] = ${JSON.stringify(root.values[key])},`);
        file.setText([...header, "return {", ...rows, "}", ""].join("\n"));
    }

    Process { // Shows numbers at once, while a slider moves. The file follows when it stops
        id: live
        property var queue: ({}) // Only the last value of each option matters
        function next(): void {
            const keys = Object.keys(queue);
            if (running || keys.length === 0) return;
            const calls = keys.map(key => {
                const parts = key.split(":");
                return `hl.config({ ${parts.map(part => `["${part}"] = `).join("{ ")}${queue[key]}${" }".repeat(parts.length)})`;
            });
            queue = {};
            command = ["hyprctl", "eval", calls.join(" ")];
            running = true;
        }
        onExited: next()
    }
    Timer { // Dragging a slider reloads Hyprland once, not on every step
        id: writeTimer
        interval: 250
        onTriggered: root.write()
    }
    Component.onDestruction: if (writeTimer.running) root.write()

    FileView {
        id: file
        path: FileUtils.trimFileProtocol(`${Directories.config}/hypr/custom/settings.lua`)
        blockWrites: true // So that closing the window right after a change doesn't lose it
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            if (!writeTimer.running) root.values = root.parse(text());
            root.ready = true;
        }
        onLoadFailed: root.ready = true
    }
}
