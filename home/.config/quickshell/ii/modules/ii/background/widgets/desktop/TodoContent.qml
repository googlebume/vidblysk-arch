pragma ComponentBehavior: Bound
import qs
import qs.services
import qs.kit
import qs.modules.common
import QtQuick
import Quickshell

/** Tasks of the right sidebar, with working checkboxes. As many as there is room for, the number above counts all unfinished ones. */
WidgetContent {
    id: root
    readonly property var tasks: Array.from(Todo.list ?? [])
    readonly property int unfinished: tasks.filter(task => !task.done).length
    property var leaving: [] // Just finished: they stay a moment, to be seen and to be taken back
    readonly property var shown: { // Places in the list of Todo
        const order = tasks.map((task, i) => i), open = i => !tasks[i].done || leaving.includes(tasks[i]);
        if (options.order !== "oldest") order.reverse();
        return [...order.filter(open), ...(options.showDone ? order.filter(i => !open(i)) : [])];
    }
    readonly property int perColumn: Math.max(1, Math.floor(rows.height / Math.round(24 * Theme.textScale)))
    readonly property int columns: size === "medium" && shown.length > perColumn ? 2 : 1

    function finish(index: int, done: bool): void {
        if (!done) return Todo.markUnfinished(index);
        leaving = [...leaving, tasks[index]]; // First, or the row would be gone before its check mark is drawn
        settle.restart();
        Todo.markDone(index);
    }
    Timer { id: settle; interval: 1500; onTriggered: root.leaving = [] }

    summary: unfinished > 0 ? Translation.tr("Unfinished: %1").arg(unfinished) : Translation.tr("All done")
    clickable: true
    onClicked: {
        Persistent.states.sidebar.bottomGroup.tab = 1; // The tasks in BottomWidgetGroup.qml
        Persistent.states.sidebar.bottomGroup.collapsed = false;
        GlobalStates.sidebarRightOpen = true;
    }

    WidgetNotice {
        visible: root.shown.length === 0
        widget: root
        icon: "check_circle"
        title: Translation.tr("All done")
    }
    SText {
        id: title
        visible: root.shown.length > 0
        width: parent.width - count.width - 8
        text: Translation.tr("Tasks")
        style: "title3"
        emphasized: true
        elide: Text.ElideRight
    }
    SContentTransition {
        id: count
        visible: title.visible
        anchors { right: parent.right; verticalCenter: title.verticalCenter }
        text: root.unfinished
        style: "title3"
        fontWeight: 600
        color: Theme.label
    }
    Item {
        id: rows
        visible: title.visible
        anchors { left: parent.left; right: parent.right; top: title.bottom; topMargin: Math.round(6 * Theme.textScale); bottom: parent.bottom }
        readonly property real rowHeight: height / root.perColumn
        readonly property real columnWidth: (width - root.margin * (root.columns - 1)) / root.columns
        Repeater {
            model: ScriptModel { values: root.shown.slice(0, root.perColumn * root.columns) }
            Item {
                id: row
                required property int modelData
                required property int index
                readonly property var task: root.tasks[modelData] ?? null
                readonly property bool done: root.tasks[modelData]?.done ?? false // Todo changes the same object, so `task` tells nothing
                x: Math.floor(index / root.perColumn) * (rows.columnWidth + root.margin)
                y: index % root.perColumn * rows.rowHeight
                width: rows.columnWidth
                height: rows.rowHeight
                Behavior on y { SSpring {} }
                SToggle {
                    id: check
                    anchors.verticalCenter: parent.verticalCenter
                    text: name.text
                    labelsHidden: true // Its own label has no end: it wraps to as many lines as it needs
                    reach: Math.max(0, (24 - box) / 2)
                    focusOnPress: false
                    isOn: row.done
                    onToggled: on => {
                        isOn = Qt.binding(() => row.done); // The press has cut it off
                        root.finish(row.modelData, on);
                    }
                }
                Rectangle { // The edge of an empty checkbox of the kit is too weak over a wallpaper
                    anchors.fill: check
                    visible: !check.isOn && !check.down
                    radius: check.box * 0.3
                    color: "transparent"
                    border { width: 1; color: Qt.alpha(Theme.label, 0.55) }
                }
                SText {
                    id: name
                    anchors { left: check.right; leftMargin: Math.round(7 * Theme.textScale); right: parent.right; verticalCenter: parent.verticalCenter }
                    text: String(row.task?.content ?? "").replace(/\s+/g, " ").trim()
                    elide: Text.ElideRight
                    font.strikeout: row.done
                    color: Theme.label
                }
            }
        }
    }
}
