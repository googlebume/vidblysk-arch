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
    title: "Моніторинг системи"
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
            Hyprland.dispatch(`hl.dsp.focus({ window = "title:^Моніторинг системи$" })`);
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
                    root.error = "Бракує прав, щоб завершити цей процес";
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
        if (query) rows = rows.filter(r => r.name.toLowerCase().includes(query) || r.args.toLowerCase().includes(query) || String(r.pid) === query);
        const value = key === "pid" && grouped ? (r => r.members.length) : (r => r[key]);
        const sign = ascending ? 1 : -1;
        return rows.sort((a, b) => sign * (typeof value(a) === "string" ? value(a).localeCompare(value(b)) : value(a) - value(b)) || a.name.localeCompare(b.name) || a.pid - b.pid);
    }
    function number(value: real, digits: int): string {
        return value.toFixed(digits).replace(".", ",");
    }
    function bytes(value: real): string {
        const units = ["Б", "КБ", "МБ", "ГБ", "ТБ"];
        let i = 0;
        while (value >= 1000 && i < units.length - 1) {
            value /= 1024;
            i++;
        }
        return `${root.number(value, i < 2 || value >= 100 ? 0 : 1)} ${units[i]}`;
    }
    function uptime(seconds: int): string {
        const d = Math.floor(seconds / 86400), h = Math.floor(seconds / 3600) % 24, m = Math.floor(seconds / 60) % 60;
        return (d ? `${d} д ` : "") + (d || h ? `${h} год ` : "") + `${m} хв`;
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
        Accessible.name: `Впорядкувати: ${text}`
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
                    text: root.system ? `Працює ${root.uptime(root.system.uptime)}` : "Збираю дані…"
                }
            }
            ConfigSelectionArray {
                Layout.fillWidth: false
                Layout.preferredWidth: implicitWidth
                options: [{ displayName: "Програми", value: true }, { displayName: "Процеси", value: false }]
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
                placeholderText: "Пошук"
                Keys.onEscapePressed: clear()
                Keys.onDownPressed: {
                    table.forceActiveFocus();
                    root.selectedKey = root.rows[0]?.key ?? "";
                }
            }
            DialogButton {
                enabled: root.selectedRow !== null && root.selectedRow.mine
                buttonText: "Завершити"
                onClicked: confirm.ask()
            }
        }

        GridLayout {
            columns: root.width >= 900 ? 4 : 2
            columnSpacing: 10
            rowSpacing: 10
            Card {
                icon: "planner_review"
                title: "Процесор"
                tint: root.accents.blue[root.shade]
                value: `${Math.round((root.system?.cpu ?? 0) * 100)}%`
                values: root.history.cpu
                Legend {
                    label: "Температура"
                    value: root.system?.temperature ? `${root.system.temperature} °C` : "невідома"
                }
                Legend {
                    label: "Середнє навантаження"
                    value: root.system ? root.system.load.slice(0, 2).map(v => root.number(v, 1)).join(" / ") : ""
                }
            }
            Card {
                icon: "memory"
                title: "Пам'ять"
                tint: root.accents.green[root.shade]
                value: `${Math.round((root.history.memory[root.history.memory.length - 1] ?? 0) * 100)}%`
                values: root.history.memory
                Legend {
                    label: "Зайнято"
                    value: root.system ? `${root.bytes(root.system.memory.used)} з ${root.bytes(root.system.memory.total)}` : ""
                }
                Legend {
                    label: "Файл підкачки"
                    value: root.bytes(root.system?.memory.swapUsed ?? 0)
                }
            }
            Card {
                icon: "swap_vert"
                title: "Мережа"
                tint: root.accents.purple[root.shade]
                tint2: root.accents.pink[root.shade]
                values: root.history.down
                values2: root.history.up
                scaleMax: Math.max(10240, ...root.history.down, ...root.history.up) * 1.1
                Legend {
                    tint: root.accents.purple[root.shade]
                    label: "Завантаження"
                    value: `${root.bytes(root.system?.network[0] ?? 0)}/с`
                }
                Legend {
                    tint: root.accents.pink[root.shade]
                    label: "Відвантаження"
                    value: `${root.bytes(root.system?.network[1] ?? 0)}/с`
                }
            }
            Card {
                icon: "hard_drive"
                title: "Диск"
                tint: root.accents.orange[root.shade]
                tint2: root.accents.red[root.shade]
                value: root.system ? `${Math.round(root.system.space[0] / root.system.space[1] * 100)}%` : ""
                values: root.history.read
                values2: root.history.write
                scaleMax: Math.max(102400, ...root.history.read, ...root.history.write) * 1.1
                Legend {
                    tint: root.accents.orange[root.shade]
                    label: "Читання"
                    value: `${root.bytes(root.system?.disk[0] ?? 0)}/с`
                }
                Legend {
                    tint: root.accents.red[root.shade]
                    label: "Запис"
                    value: `${root.bytes(root.system?.disk[1] ?? 0)}/с`
                }
            }
        }

        RowLayout { // One bar per core
            spacing: 4
            Caption {
                Layout.rightMargin: 6
                text: "Ядра"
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
                    text: root.grouped ? "Програма" : "Процес"
                }
                HeaderCell { implicitWidth: root.columns.cpu; key: "cpu"; text: "% ЦП" }
                HeaderCell { implicitWidth: root.columns.memory; key: "memory"; text: "Пам'ять" }
                HeaderCell { implicitWidth: root.columns.threads; key: "threads"; text: "Потоки" }
                HeaderCell { implicitWidth: root.columns.pid; key: "pid"; text: root.grouped ? "Процеси" : "PID" }
                HeaderCell { implicitWidth: root.columns.user; key: "user"; text: "Користувач" }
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
                Accessible.name: "Процеси"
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
                    Accessible.name: `${modelData.name}, ${Math.round(modelData.cpu)}% процесора, ${root.bytes(modelData.memory)}`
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
                text: "Нічого не знайдено"
                color: Appearance.colors.colSubtext
            }
        }
        Caption {
            Layout.fillWidth: true
            color: root.error ? Appearance.colors.colError : Appearance.colors.colSubtext
            text: root.error ? root.error
                : root.selectedRow && !root.selectedRow.mine ? "Це системний процес, завершити його звідси не можна"
                : `Процесів: ${root.system?.processes.length ?? 0}. У стовпці ЦП 100% означає одне повністю зайняте ядро.`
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
            text: `Завершити «${confirm.target?.name ?? ""}»?`
        }
        StyledText {
            Layout.fillWidth: true
            Layout.fillHeight: true
            wrapMode: Text.WordWrap
            verticalAlignment: Appearance.apple ? Text.AlignTop : Text.AlignVCenter
            color: Appearance.colors.colSubtext
            text: root.vital.includes(confirm.target?.name ?? "") ? "Це частина системи. Без неї оболонка або весь сеанс може закритися, а незбережені дані зникнуть."
                : (confirm.target?.members.length ?? 1) > 1 ? `Закриються всі процеси програми: ${confirm.target.members.length}. Незбережені дані можуть зникнути.`
                : "Незбережені дані можуть зникнути. Примусове завершення потрібне, лише якщо програма не відповідає."
        }
        RowLayout {
            spacing: 6
            DialogButton {
                buttonText: "Примусово"
                onClicked: confirm.finish("KILL")
            }
            Item { Layout.fillWidth: true }
            DialogButton {
                buttonText: "Скасувати"
                onClicked: confirm.dismiss()
            }
            DialogButton {
                primary: true
                buttonText: "Завершити"
                onClicked: confirm.finish("TERM")
            }
        }
    }
}
