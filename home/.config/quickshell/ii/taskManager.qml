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
    property string sortKey: "cpu"
    property bool ascending: false
    property string selectedKey: ""
    property string error: ""
    readonly property var rows: buildRows(system?.processes ?? [], grouped, sortKey, ascending, search.text.trim().toLowerCase())
    readonly property var selectedRow: rows.find(row => row.key === selectedKey) ?? null
    // Closing these ends the session or the shell itself
    readonly property list<string> vital: ["Hyprland", "qs", "quickshell", ".quickshell-wrapped", "systemd", "dbus-broker", "dbus-broker-launch", "dbus-daemon", "Xwayland", "pipewire", "wireplumber"]

    visible: true
    title: Translation.tr("System monitor")
    width: 1000
    height: 760
    minimumWidth: 720
    minimumHeight: 560
    color: Appearance.m3colors.m3background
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
                    root.error = Translation.tr("No permission to quit this process");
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

    function buildRows(processes: var, grouped: bool, key: string, ascending: bool, query: string): var {
        let rows;
        if (grouped) {
            const groups = new Map();
            for (const p of processes) {
                const id = `${p.user}/${p.name}`;
                let group = groups.get(id);
                if (!group) groups.set(id, group = { key: id, name: p.name, args: "", user: p.user, mine: p.mine, cpu: 0, memory: 0, threads: 0, pid: p.pid, members: [] });
                group.cpu += p.cpu;
                group.memory += p.memory;
                group.threads += p.threads;
                group.members.push([p.pid, p.start]);
            }
            rows = [...groups.values()];
        } else {
            rows = processes.map(p => Object.assign({ key: `${p.pid}/${p.start}`, members: [[p.pid, p.start]] }, p));
        }
        if (query) {
            const found = rows.filter(r => r.name.toLowerCase().includes(query) || r.args.toLowerCase().includes(query) || String(r.pid) === query);
            rows = found.length === 0 && Config.options.search.sloppy ? Levendist.search(rows, query, r => r.name) : found;
        }
        const value = key === "pid" && grouped ? (r => r.members.length) : (r => r[key]);
        const sign = ascending ? 1 : -1;
        return rows.sort((a, b) => sign * (typeof value(a) === "string" ? value(a).localeCompare(value(b)) : value(a) - value(b)) || a.name.localeCompare(b.name) || a.pid - b.pid);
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
    function select(step: int): void {
        const index = root.rows.findIndex(row => row.key === root.selectedKey);
        const next = Math.max(0, Math.min(root.rows.length - 1, index + step));
        root.selectedKey = root.rows[next]?.key ?? "";
        table.positionViewAtIndex(next, ListView.Contain);
    }

    component Caption: StyledText {
        color: Appearance.colors.colSubtext
        font.pixelSize: Appearance.font.pixelSize.smaller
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
        radius: Appearance.rounding.normal
        color: Appearance.colors.colLayer1
        border.width: 1
        border.color: Appearance.apple ? Appearance.colors.colSeparator : Appearance.colors.colOutlineVariant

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
                MaterialSymbol {
                    text: card.icon
                    fill: 1
                    iconSize: 17
                    color: card.tint
                }
                StyledText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: card.title
                    font.weight: Font.DemiBold
                }
                StyledText {
                    text: card.value
                    font.features: ({ "tnum": 1 })
                    font.weight: Font.DemiBold
                }
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 72
                radius: 6
                color: ColorUtils.applyAlpha(Appearance.colors.colOnSurface, 0.05)
                Repeater {
                    model: 3
                    Rectangle {
                        required property int index
                        y: Math.round(parent.height * (index + 1) / 4)
                        width: parent.width
                        height: 1
                        color: ColorUtils.applyAlpha(Appearance.colors.colOnSurface, 0.06)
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
            color: Appearance.colors.colOnLayer1
        }
    }
    component HeaderCell: AbstractButton {
        id: cell
        required property string key
        property bool alignRight: true
        implicitHeight: 28
        focusPolicy: Qt.NoFocus
        hoverEnabled: true
        onClicked: {
            if (root.sortKey === key) root.ascending = !root.ascending;
            else {
                root.sortKey = key;
                root.ascending = key === "name" || key === "user";
            }
        }
        Accessible.name: Translation.tr("Sort by: %1").arg(text)
        contentItem: RowLayout {
            layoutDirection: cell.alignRight ? Qt.RightToLeft : Qt.LeftToRight
            spacing: 2
            Caption {
                text: cell.text
                font.weight: root.sortKey === cell.key ? Font.DemiBold : Font.Normal
                color: root.sortKey === cell.key || cell.hovered ? Appearance.colors.colOnLayer1 : Appearance.colors.colSubtext
            }
            MaterialSymbol {
                visible: root.sortKey === cell.key
                text: root.ascending ? "keyboard_arrow_up" : "keyboard_arrow_down"
                iconSize: 14
                color: Appearance.colors.colOnLayer1
            }
            Item { Layout.fillWidth: true }
        }
    }
    readonly property var columns: ({ cpu: 80, memory: 100, threads: 80, pid: 90, user: 110 })
    readonly property var accents: AppleDesign.accents
    readonly property int shade: Appearance.m3colors.darkmode ? 1 : 0

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        anchors.topMargin: 12
        spacing: 12

        RowLayout { // Toolbar
            spacing: 10
            WindowControls {
                visible: Appearance.apple
                windowActive: root.active
                onCloseRequested: root.close()
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                StyledText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: root.title
                    font.pixelSize: Appearance.font.pixelSize.large
                    font.weight: Font.DemiBold
                }
                Caption {
                    Layout.fillWidth: true
                    text: root.system ? Translation.tr("Up for %1").arg(root.uptime(root.system.uptime)) : Translation.tr("Collecting data…")
                }
            }
            ConfigSelectionArray {
                Layout.fillWidth: false
                Layout.preferredWidth: implicitWidth
                options: [{ displayName: Translation.tr("Apps"), value: true }, { displayName: Translation.tr("Processes"), value: false }]
                currentValue: root.grouped
                onSelected: value => root.grouped = value
            }
            ToolbarTextField {
                id: search
                search: true
                focus: true
                Layout.fillHeight: false
                implicitHeight: 34
                implicitWidth: 170
                placeholderText: Translation.tr("Search")
                Keys.onEscapePressed: clear()
                Keys.onDownPressed: {
                    table.forceActiveFocus();
                    root.selectedKey = root.rows[0]?.key ?? "";
                }
            }
            DialogButton {
                enabled: root.selectedRow !== null && root.selectedRow.mine
                buttonText: Translation.tr("Quit")
                onClicked: confirm.ask()
            }
        }

        GridLayout {
            columns: root.width >= 900 ? 4 : 2
            columnSpacing: 10
            rowSpacing: 10
            Card {
                icon: "planner_review"
                title: Translation.tr("Processor")
                tint: root.accents.blue[root.shade]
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
                tint: root.accents.green[root.shade]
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
                tint: root.accents.purple[root.shade]
                tint2: root.accents.pink[root.shade]
                values: root.history.down
                values2: root.history.up
                scaleMax: Math.max(10240, ...root.history.down, ...root.history.up) * 1.1
                Legend {
                    tint: root.accents.purple[root.shade]
                    label: Translation.tr("Received")
                    value: Translation.tr("%1/s").arg(root.bytes(root.system?.network[0] ?? 0))
                }
                Legend {
                    tint: root.accents.pink[root.shade]
                    label: Translation.tr("Sent")
                    value: Translation.tr("%1/s").arg(root.bytes(root.system?.network[1] ?? 0))
                }
            }
            Card {
                icon: "hard_drive"
                title: Translation.tr("Disk")
                tint: root.accents.orange[root.shade]
                tint2: root.accents.red[root.shade]
                value: root.system ? `${Math.round(root.system.space[0] / root.system.space[1] * 100)}%` : ""
                values: root.history.read
                values2: root.history.write
                scaleMax: Math.max(102400, ...root.history.read, ...root.history.write) * 1.1
                Legend {
                    tint: root.accents.orange[root.shade]
                    label: Translation.tr("Read")
                    value: Translation.tr("%1/s").arg(root.bytes(root.system?.disk[0] ?? 0))
                }
                Legend {
                    tint: root.accents.red[root.shade]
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
                    radius: 4
                    color: ColorUtils.applyAlpha(Appearance.colors.colOnSurface, 0.07)
                    clip: true
                    Rectangle {
                        width: parent.width * core.load
                        height: parent.height
                        radius: 4
                        color: ColorUtils.applyAlpha(root.accents[core.load > 0.85 ? "red" : "blue"][root.shade], 0.55)
                    }
                    Caption {
                        anchors.centerIn: parent
                        text: Math.round(core.load * 100)
                        color: Appearance.colors.colOnLayer1
                        font.pixelSize: 10
                    }
                }
            }
        }

        Rectangle { // Processes
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Appearance.rounding.normal
            color: Appearance.colors.colLayer1
            border.width: table.activeFocus ? 2 : 1
            border.color: table.activeFocus ? Appearance.colors.colPrimary : Appearance.apple ? Appearance.colors.colSeparator : Appearance.colors.colOutlineVariant

            RowLayout {
                id: tableHeader
                x: 12
                width: parent.width - 28
                spacing: 8
                HeaderCell {
                    Layout.fillWidth: true
                    key: "name"
                    alignRight: false
                    text: root.grouped ? Translation.tr("App") : Translation.tr("Process")
                }
                HeaderCell { implicitWidth: root.columns.cpu; key: "cpu"; text: Translation.tr("% CPU") }
                HeaderCell { implicitWidth: root.columns.memory; key: "memory"; text: Translation.tr("Memory") }
                HeaderCell { implicitWidth: root.columns.threads; key: "threads"; text: Translation.tr("Threads") }
                HeaderCell { implicitWidth: root.columns.pid; key: "pid"; text: root.grouped ? Translation.tr("Processes") : "PID" }
                HeaderCell { implicitWidth: root.columns.user; key: "user"; text: Translation.tr("User") }
            }
            Rectangle {
                anchors.top: tableHeader.bottom
                x: 1
                width: parent.width - 2
                height: 1
                color: Appearance.apple ? Appearance.colors.colSeparator : Appearance.colors.colOutlineVariant
            }
            ListView {
                id: table
                anchors {
                    fill: parent
                    topMargin: tableHeader.height + 1
                    leftMargin: 6
                    rightMargin: 6
                    bottomMargin: 6
                }
                clip: true
                reuseItems: true
                boundsBehavior: Flickable.StopAtBounds
                activeFocusOnTab: true
                keyNavigationEnabled: false
                currentIndex: -1
                ScrollBar.vertical: StyledScrollBar {}
                Keys.onUpPressed: root.select(-1)
                Keys.onDownPressed: root.select(1)
                Keys.onDeletePressed: if (root.selectedRow?.mine) confirm.ask()
                Accessible.role: Accessible.Table
                Accessible.name: Translation.tr("Processes")
                model: root.rows.length // By index, so an update keeps the delegates and the scroll position
                delegate: Rectangle {
                    id: row
                    required property int index
                    readonly property var modelData: root.rows[index] ?? root.emptyRow
                    readonly property bool selected: root.selectedKey === modelData.key
                    readonly property bool emphasized: selected && (table.activeFocus || !Appearance.apple) // Gray without the focus, like in macOS
                    readonly property color textColor: emphasized ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer1
                    width: ListView.view.width
                    height: 28
                    radius: 6
                    color: emphasized ? Appearance.colors.colPrimary : selected ? Appearance.colors.colFillActive : index % 2 ? ColorUtils.applyAlpha(Appearance.colors.colOnSurface, 0.03) : "transparent"
                    Accessible.role: Accessible.Row
                    Accessible.name: Translation.tr("%1, %2% of the processor, %3").arg(modelData.name).arg(Math.round(modelData.cpu)).arg(root.bytes(modelData.memory))
                    Accessible.selected: selected

                    component Value: StyledText {
                        horizontalAlignment: Text.AlignRight
                        elide: Text.ElideRight
                        font.features: ({ "tnum": 1 })
                        color: row.textColor
                    }
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 6
                        anchors.rightMargin: 10
                        spacing: 8
                        Item {
                            readonly property string iconPath: root.iconFor(row.modelData.name)
                            implicitWidth: 18
                            implicitHeight: 18
                            Image {
                                anchors.fill: parent
                                sourceSize: Qt.size(36, 36)
                                source: parent.iconPath
                            }
                            MaterialSymbol {
                                visible: parent.iconPath === ""
                                anchors.centerIn: parent
                                text: "terminal"
                                iconSize: 17
                                color: row.emphasized ? row.textColor : Appearance.colors.colSubtext
                            }
                        }
                        StyledText {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                            text: row.modelData.name + (root.grouped || row.modelData.args.length <= row.modelData.name.length ? "" : `   ${row.modelData.args}`)
                            color: row.textColor
                        }
                        Value { Layout.preferredWidth: root.columns.cpu; text: root.number(row.modelData.cpu, 1) }
                        Value { Layout.preferredWidth: root.columns.memory; text: root.bytes(row.modelData.memory) }
                        Value { Layout.preferredWidth: root.columns.threads; text: row.modelData.threads }
                        Value { Layout.preferredWidth: root.columns.pid; text: root.grouped ? row.modelData.members.length : row.modelData.pid }
                        Value { Layout.preferredWidth: root.columns.user; text: row.modelData.user }
                    }
                    MouseArea {
                        anchors.fill: parent
                        onPressed: {
                            table.forceActiveFocus();
                            root.error = "";
                            root.selectedKey = row.modelData.key;
                        }
                    }
                }
            }
            StyledText {
                anchors.centerIn: parent
                visible: root.system !== null && root.rows.length === 0
                text: Translation.tr("Nothing found")
                color: Appearance.colors.colSubtext
            }
        }
        Caption {
            Layout.fillWidth: true
            color: root.error ? Appearance.colors.colError : Appearance.colors.colSubtext
            text: root.error ? root.error
                : root.selectedRow && !root.selectedRow.mine ? Translation.tr("This is a system process, it can't be quit from here")
                : Translation.tr("Processes: %1. In the CPU column, 100% means one fully busy core.").arg(root.system?.processes.length ?? 0)
        }
    }

    readonly property var emptyRow: ({ key: "", name: "", args: "", user: "", cpu: 0, memory: 0, threads: 0, pid: 0, members: [] })
    property var iconCache: ({ chrome: Quickshell.iconPath("google-chrome", true) })
    function iconFor(name: string): string { // Empty for programs without an icon
        const cache = root.iconCache;
        if (!(name in cache)) {
            const app = DesktopEntries.applications.values.find(entry => entry.command[0]?.split("/").pop() === name)
                ?? DesktopEntries.heuristicLookup(name);
            cache[name] = Quickshell.iconPath(app?.icon ?? AppSearch.substitutions[name] ?? name, true);
        }
        return cache[name];
    }

    WindowDialog {
        id: confirm
        property var target: null
        anchors.fill: parent
        radius: 0
        z: 10
        backgroundWidth: 380
        backgroundHeight: Appearance.apple ? 180 : 210
        onDismiss: show = false
        Keys.onReturnPressed: finish("TERM")
        function ask() {
            target = root.selectedRow;
            root.error = "";
            show = true;
            forceActiveFocus();
        }
        function finish(signal: string) {
            monitor.write(JSON.stringify({ signal: signal, processes: confirm.target.members }) + "\n");
            show = false;
            table.forceActiveFocus();
        }

        WindowDialogTitle {
            text: Translation.tr("Quit “%1”?").arg(confirm.target?.name ?? "")
        }
        StyledText {
            Layout.fillWidth: true
            Layout.fillHeight: true
            wrapMode: Text.WordWrap
            verticalAlignment: Appearance.apple ? Text.AlignTop : Text.AlignVCenter
            color: Appearance.colors.colSubtext
            text: root.vital.includes(confirm.target?.name ?? "") ? Translation.tr("This is part of the system. Without it the shell or the whole session may close, and unsaved data will be lost.")
                : (confirm.target?.members.length ?? 1) > 1 ? Translation.tr("All processes of the app will close: %1. Unsaved data may be lost.").arg(confirm.target.members.length)
                : Translation.tr("Unsaved data may be lost. Force quit only if the app doesn't respond.")
        }
        RowLayout {
            spacing: 6
            DialogButton {
                buttonText: Translation.tr("Force quit")
                onClicked: confirm.finish("KILL")
            }
            Item { Layout.fillWidth: true }
            DialogButton {
                buttonText: Translation.tr("Cancel")
                onClicked: confirm.dismiss()
            }
            DialogButton {
                primary: true
                buttonText: Translation.tr("Quit")
                onClicked: confirm.finish("TERM")
            }
        }
    }
}
