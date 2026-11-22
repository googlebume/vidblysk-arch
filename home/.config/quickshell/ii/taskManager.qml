//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
//@ pragma Env QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000
//@ pragma Env QT_SCALE_FACTOR=1

pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.kit

/**
 * System monitor, like Activity Monitor in macOS. A process of its own, so it uses nothing while closed.
 * The numbers come from scripts/system_monitor.py.
 */
ApplicationWindow {
    id: root
    readonly property int points: 60
    property var system: null
    property var history: ({ cpu: [], memory: [], down: [], up: [], read: [], write: [] })
    property bool grouped: true
    readonly property string selectedKey: table.selection[0] ?? ""
    property string error: ""
    readonly property var rows: buildRows(system?.processes ?? [], grouped, search.text.trim().toLowerCase())
    readonly property var selectedRow: rows.find(row => row.id === selectedKey) ?? null
    // Closing these ends the session or the shell itself
    readonly property list<string> vital: ["Hyprland", "qs", "quickshell", ".quickshell-wrapped", "systemd", "dbus-broker", "dbus-broker-launch", "dbus-daemon", "Xwayland", "pipewire", "wireplumber"]

    visible: true
    title: Translation.tr("System monitor")
    width: 1000
    height: 760
    minimumWidth: 720
    minimumHeight: 560
    color: Theme.windowBg
    onClosing: Qt.quit()

    Component.onCompleted: MaterialThemeLoader.reapplyTheme()

    IpcHandler { // See scripts/task_manager.sh
        target: "taskManager"
        function focus(): void {
            Hyprland.dispatch(`hl.dsp.focus({ window = "title:^${root.title}$" })`);
        }
    }

    Process {
        id: monitor
        running: true
        stdinEnabled: true
        command: ["python3", Quickshell.shellPath("scripts/system_monitor.py")]
        stdout: SplitParser {
            onRead: line => {
                const data = JSON.parse(line);
                if (data.failed) {
                    root.error = Translation.tr("You do not have permission to quit this process");
                    return;
                }
                root.system = data;
                const add = (list, value) => [...list, value].slice(-root.points);
                const h = root.history;
                root.history = {
                    cpu: add(h.cpu, data.cpu), memory: add(h.memory, data.memory.used / data.memory.total),
                    down: add(h.down, data.network[0]), up: add(h.up, data.network[1]),
                    read: add(h.read, data.disk[0]), write: add(h.write, data.disk[1])
                };
            }
        }
    }

    function buildRows(processes: var, grouped: bool, query: string): var {
        let rows;
        if (grouped) {
            const groups = new Map();
            for (const p of processes) {
                const id = `${p.user}/${p.name}`;
                let group = groups.get(id);
                if (!group) groups.set(id, group = { id: id, name: p.name, args: "", user: p.user, mine: p.mine, cpu: 0, memory: 0, threads: 0, pid: p.pid, count: 0, members: [] });
                group.cpu += p.cpu;
                group.memory += p.memory;
                group.threads += p.threads;
                group.count++;
                group.members.push([p.pid, p.start]);
            }
            rows = [...groups.values()];
        } else {
            rows = processes.map(p => Object.assign({ id: `${p.pid}/${p.start}`, members: [[p.pid, p.start]], count: 1 }, p));
        }
        if (query) {
            const found = rows.filter(r => r.name.toLowerCase().includes(query) || r.args.toLowerCase().includes(query) || String(r.pid) === query);
            rows = found.length === 0 && Config.options.search.sloppy ? Levendist.search(rows, query, r => r.name) : found;
        }
        return rows;
    }
    function number(value: real, digits: int): string {
        return value.toFixed(digits).replace(".", Qt.locale(Translation.languageCode).decimalPoint);
    }
    function bytes(value: real): string {
        const units = [Translation.tr("B"), Translation.tr("KB"), Translation.tr("MB"), Translation.tr("GB"), Translation.tr("TB")];
        let i = 0;
        while (value >= 1000 && i < units.length - 1) {
            value /= 1024;
            i++;
        }
        return `${root.number(value, i < 2 || value >= 100 ? 0 : 1)} ${units[i]}`;
    }
    function uptime(seconds: int): string {
        const d = Math.floor(seconds / 86400), h = Math.floor(seconds / 3600) % 24, m = Math.floor(seconds / 60) % 60;
        return (d ? Translation.tr("%1 d").arg(d) + " " : "") + (d || h ? Translation.tr("%1 h").arg(h) + " " : "") + Translation.tr("%1 min").arg(m);
    }
    component Caption: SText {
        style: "callout"
        level: "secondary"
        elide: Text.ElideRight
    }
    component Card: Rectangle {
        id: card
        property string icon
        property string title
        property string value
        property color tint
        property list<real> values
        property list<real> values2: []
        property color tint2: tint
        property real scaleMax: 1
        default property alias details: detailColumn.data
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: cardColumn.implicitHeight + 24
        radius: Theme.radius.card
        color: Theme.groupedBg
        border.width: 1
        border.color: Theme.separator

        ColumnLayout {
            id: cardColumn
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: 12
            }
            spacing: 6
            RowLayout {
                spacing: 6
                SIcon {
                    name: card.icon
                    filled: true
                    size: 17
                    color: card.tint
                }
                SText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: card.title
                    emphasized: true
                }
                SText {
                    text: card.value
                    font.features: ({ "tnum": 1 })
                    emphasized: true
                }
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 72
                radius: Theme.radius.small
                color: Theme.fill2
                Repeater {
                    model: 3
                    Rectangle {
                        required property int index
                        y: Math.round(parent.height * (index + 1) / 4)
                        width: parent.width
                        height: 1
                        color: Theme.fill2
                    }
                }
                Graph {
                    anchors.fill: parent
                    anchors.topMargin: 2
                    points: root.points
                    alignment: Graph.Alignment.Right
                    values: card.values.map(v => v / card.scaleMax)
                    color: card.tint
                    fillOpacity: 0.25
                }
                Graph {
                    visible: card.values2.length > 0
                    anchors.fill: parent
                    anchors.topMargin: 2
                    points: root.points
                    alignment: Graph.Alignment.Right
                    values: card.values2.map(v => v / card.scaleMax)
                    color: card.tint2
                    fillOpacity: 0.12
                }
            }
            ColumnLayout {
                id: detailColumn
                spacing: 2
            }
        }
    }
    component Legend: RowLayout {
        id: legend
        property color tint: "transparent"
        property string label
        property string value
        spacing: 6
        Rectangle {
            visible: legend.tint.a > 0
            implicitWidth: 7
            implicitHeight: 7
            radius: 3.5
            color: legend.tint
        }
        Caption {
            Layout.fillWidth: true
            text: legend.label
        }
        Caption {
            text: legend.value
            font.features: ({ "tnum": 1 })
            level: "primary"
        }
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        anchors.topMargin: 12
        spacing: 12

        RowLayout { // Toolbar
            spacing: 10
            WindowControls {
                windowActive: root.active
                onCloseRequested: root.close()
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                SText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: root.title
                    style: "title3"
                    emphasized: true
                }
                Caption {
                    Layout.fillWidth: true
                    text: root.system ? Translation.tr("On for %1").arg(root.uptime(root.system.uptime)) : Translation.tr("Collecting data…")
                }
            }
            SPicker {
                pickerStyle: "segmented"
                controlSize: "large"
                text: Translation.tr("Show")
                labelsHidden: true
                options: [{ text: Translation.tr("Apps"), tag: true }, { text: Translation.tr("Processes"), tag: false }]
                selection: root.grouped
                onPicked: tag => root.grouped = tag
            }
            SSearchField {
                id: search
                focus: true
                Layout.preferredWidth: 200
                controlSize: "large"
                findShortcut: true
                prompt: Translation.tr("Search")
                Keys.onDownPressed: table.focusRows()
                Component.onCompleted: input.Keys.forwardTo = [search] // The field keeps the arrow for its suggestions, here it goes to the table
            }
            SButton {
                id: quitButton
                controlSize: "large"
                enabled: root.selectedRow !== null && root.selectedRow.mine
                text: Translation.tr("Quit…")
                intent: "destructive"
                onTriggered: root.askToQuit()
            }
        }

        GridLayout {
            columns: root.width >= 900 ? 4 : 2
            columnSpacing: 10
            rowSpacing: 10
            Card {
                icon: "planner_review"
                title: Translation.tr("Processor")
                tint: Theme.blue
                value: `${Math.round((root.system?.cpu ?? 0) * 100)}%`
                values: root.history.cpu
                Legend {
                    label: Translation.tr("Temperature")
                    value: root.system?.temperature ? `${root.system.temperature} °C` : Translation.tr("unknown")
                }
                Legend {
                    label: Translation.tr("Load average")
                    value: root.system ? root.system.load.slice(0, 2).map(v => root.number(v, 1)).join(" / ") : ""
                }
            }
            Card {
                icon: "memory"
                title: Translation.tr("Memory")
                tint: Theme.green
                value: `${Math.round((root.history.memory[root.history.memory.length - 1] ?? 0) * 100)}%`
                values: root.history.memory
                Legend {
                    label: Translation.tr("Used")
                    value: root.system ? Translation.tr("%1 of %2").arg(root.bytes(root.system.memory.used)).arg(root.bytes(root.system.memory.total)) : ""
                }
                Legend {
                    label: Translation.tr("Swap")
                    value: root.bytes(root.system?.memory.swapUsed ?? 0)
                }
            }
            Card {
                icon: "swap_vert"
                title: Translation.tr("Network")
                tint: Theme.purple
                tint2: Theme.pink
                values: root.history.down
                values2: root.history.up
                scaleMax: Math.max(10240, ...root.history.down, ...root.history.up) * 1.1
                Legend {
                    tint: Theme.purple
                    label: Translation.tr("Received")
                    value: Translation.tr("%1/s").arg(root.bytes(root.system?.network[0] ?? 0))
                }
                Legend {
                    tint: Theme.pink
                    label: Translation.tr("Sent")
                    value: Translation.tr("%1/s").arg(root.bytes(root.system?.network[1] ?? 0))
                }
            }
            Card {
                icon: "hard_drive"
                title: Translation.tr("Disk")
                tint: Theme.orange
                tint2: Theme.red
                value: root.system ? `${Math.round(root.system.space[0] / root.system.space[1] * 100)}%` : ""
                values: root.history.read
                values2: root.history.write
                scaleMax: Math.max(102400, ...root.history.read, ...root.history.write) * 1.1
                Legend {
                    tint: Theme.orange
                    label: Translation.tr("Read")
                    value: Translation.tr("%1/s").arg(root.bytes(root.system?.disk[0] ?? 0))
                }
                Legend {
                    tint: Theme.red
                    label: Translation.tr("Write")
                    value: Translation.tr("%1/s").arg(root.bytes(root.system?.disk[1] ?? 0))
                }
            }
        }

        RowLayout { // One bar per core
            spacing: 4
            Caption {
                Layout.rightMargin: 6
                text: Translation.tr("Cores")
            }
            Repeater {
                model: root.system?.cores.length ?? 0
                Rectangle {
                    id: core
                    required property int index
                    readonly property real load: root.system?.cores[index] ?? 0
                    Layout.fillWidth: true
                    implicitHeight: 18
                    radius: Math.min(Theme.radius.small, height / 2)
                    color: Theme.fill
                    Rectangle {
                        width: parent.width * core.load
                        height: parent.height
                        radius: Math.min(parent.radius, width / 2)
                        color: ColorUtils.applyAlpha(Theme.system(core.load > 0.85 ? "red" : "blue"), 0.55)
                    }
                    Caption {
                        anchors.centerIn: parent
                        text: Math.round(core.load * 100)
                        level: "primary"
                        style: "caption"
                    }
                }
            }
        }

        Rectangle { // Processes
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Theme.radius.card
            color: Theme.contentBg
            border.width: table.activeFocus ? 2 : 1
            border.color: table.activeFocus ? Theme.focusRing : Theme.separator

            STable {
                id: table
                anchors { fill: parent; margins: 2; topMargin: 6; bottomMargin: 6 } // Clear of the round corners
                label: Translation.tr("Processes")
                loading: root.system === null
                rows: root.rows
                sortOrder: [{ column: "cpu", order: "reverse" }]
                columns: [
                    { id: "name", title: root.grouped ? Translation.tr("App") : Translation.tr("Process"), width: 200, minWidth: 140, maxWidth: 4000, hideable: false,
                        image: row => root.iconFor(row.name), icon: () => "terminal", compare: (a, b) => a.name.localeCompare(b.name) || a.pid - b.pid,
                        text: row => row.name + (root.grouped || row.args.length <= row.name.length ? "" : `   ${row.args}`) },
                    numeric("cpu", Translation.tr("Processor, %"), 90, row => root.number(row.cpu, 1)),
                    numeric("memory", Translation.tr("Memory"), 105, row => root.bytes(row.memory)),
                    numeric("threads", Translation.tr("Threads"), 90),
                    root.grouped ? numeric("count", Translation.tr("Processes"), 100) : numeric("pid", "PID", 100),
                    { id: "user", title: Translation.tr("User"), width: 120, alignment: "trailing" }
                ]
                function numeric(id: string, title: string, width: real, text: var): var {
                    return { id: id, title: title, width: width, alignment: "trailing", firstOrder: "reverse", text: text ?? (row => String(row[id])),
                        compare: (a, b) => a[id] - b[id] || b.name.localeCompare(a.name) || b.pid - a.pid };
                }
                function fill(): void { // The name takes the room that the numbers leave
                    const rest = visibleOrder.reduce((sum, id) => id === "name" ? sum : sum + widthOf(id), 0);
                    const room = limit(byId.name, Math.round(width - sideInset * 2 - rest));
                    if (room !== widthOf("name")) setColumnWidth("name", room);
                }
                function focusRows(): void {
                    list.forceActiveFocus(Qt.TabFocusReason);
                    list.go(0, 1, false);
                }
                onWidthChanged: Qt.callLater(fill)
                onVisibleOrderChanged: Qt.callLater(fill)
                Component.onCompleted: list.animateChanges = false // New numbers every 2 seconds would keep the rows on the move
                onSelectionChanged: root.error = ""
                onDeleteRequested: root.askToQuit()
            }
            SText {
                anchors.centerIn: parent
                visible: root.system !== null && root.rows.length === 0
                text: search.text.trim() ? Translation.tr("Nothing found for “%1”").arg(search.text.trim()) : Translation.tr("Nothing found")
                level: "secondary"
            }
        }
        Caption {
            Layout.fillWidth: true
            color: root.error ? Theme.destructive : Theme.label2
            text: root.error ? root.error
                : root.selectedRow && !root.selectedRow.mine ? Translation.tr("This is a system process. You cannot quit it here.")
                : Translation.tr("Processes: %1. In the “Processor” column, 100% is one core that is fully in use.").arg(root.system?.processes.length ?? 0)
        }
    }

    readonly property var iconCache: AppSearch.iconFiles ? new Map() : null // Another one when the files are known
    function iconFor(name: string): string { // A file, because STable reads it in another thread. Empty for programs without an icon
        const cache = root.iconCache;
        if (cache && !cache.has(name)) {
            const app = DesktopEntries.applications.values.find(entry => entry.command[0]?.split("/").pop() === name) ?? DesktopEntries.heuristicLookup(name);
            const file = AppSearch.iconFiles[app ? AppSearch.iconOf(app) : AppSearch.substitutions[name] ?? name];
            cache.set(name, file ? `file://${encodeURI(file)}` : "");
        }
        return cache?.get(name) ?? "";
    }

    property var quitting: null // The row that was selected when the question appeared
    function askToQuit(): void {
        if (!root.selectedRow?.mine) return;
        root.error = "";
        root.quitting = root.selectedRow;
    }
    function quit(signal: string): void {
        monitor.write(JSON.stringify({ signal: signal, processes: root.quitting.members }) + "\n");
        table.list.forceActiveFocus();
    }
    Loader { // Exists only while it is open
        active: root.quitting !== null
        sourceComponent: SAlert {
            readonly property string name: root.quitting?.name ?? ""
            readonly property int count: root.quitting?.members.length ?? 1
            readonly property bool vital: root.vital.includes(name)
            source: quitButton
            title: Translation.tr("Quit “%1”?").arg(name)
            message: vital ? Translation.tr("This is part of the system. If you quit it, the shell or the session can close. You will lose unsaved data.")
                : count > 1 ? Translation.tr("All processes of the app will close: %1. You can lose unsaved data.").arg(count)
                : Translation.tr("You can lose unsaved data. Use “Force quit” only if the app does not respond.")
            severity: vital ? "critical" : "automatic"
            dialogIcon: "memory"
            showsIcon: vital
            actions: [
                { text: Translation.tr("Quit"), isDefault: !vital, action: () => root.quit("TERM") },
                { text: Translation.tr("Force quit"), role: "destructive", action: () => root.quit("KILL") },
                { text: Translation.tr("Cancel"), role: "cancel" }
            ]
            Component.onCompleted: present()
            onClosed: root.quitting = null
        }
    }
}
