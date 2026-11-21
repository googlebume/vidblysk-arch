import qs.kit
import qs.services
import qs.modules.ii.sidebarRight
import QtQuick

Item {
    id: root
    property bool showAddDialog: false
    readonly property int addSpace: add.height + 16

    function tasks(done: bool): var {
        return Todo.list.map((item, i) => Object.assign({}, item, { originalIndex: i })).filter(item => item.done === done);
    }
    Keys.onPressed: event => {
        if (event.key === Qt.Key_N) root.showAddDialog = true; // Any modifiers
        else if (event.key === Qt.Key_Escape && root.showAddDialog) root.showAddDialog = false;
        else return;
        event.accepted = true;
    }

    PagedTabs {
        id: pager
        anchors.fill: parent
        focus: true
        enabled: !root.showAddDialog
        tabs: [{ icon: "checklist", name: Translation.tr("To do") }, { icon: "check_circle", name: Translation.tr("Done") }]
        pages: [
            Component {
                TaskList {
                    listBottomPadding: root.addSpace
                    emptyPlaceholderIcon: "check_circle"
                    emptyPlaceholderText: Translation.tr("There are no tasks")
                    taskList: root.tasks(false)
                }
            },
            Component {
                TaskList {
                    listBottomPadding: root.addSpace
                    emptyPlaceholderIcon: "checklist"
                    emptyPlaceholderText: Translation.tr("Completed tasks appear here")
                    taskList: root.tasks(true)
                }
            }
        ]
    }
    SButton {
        id: add
        anchors { right: parent.right; bottom: parent.bottom }
        icon: "add"
        intent: "create"
        label: Translation.tr("Add task")
        buttonStyle: "borderedProminent"
        borderShape: "circle"
        controlSize: "large"
        onTriggered: root.showAddDialog = true
        SHelpTag { text: add.label }
    }

    Loader { // A sheet of the kit would dim the whole window, with the gap around the panel
        anchors.fill: parent
        active: root.showAddDialog || opacity > 0
        opacity: root.showAddDialog ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.duration(160) } }
        onLoaded: item.start()
        sourceComponent: Item {
            id: sheet
            function start(): void { Qt.callLater(() => field.input?.forceActiveFocus(Qt.PopupFocusReason)); }
            function submit(): void {
                if (field.text.trim() === "") return;
                const item = { content: field.text, done: false };
                if (dated.isOn) item.due = Qt.formatDate(due.selection, "yyyy-MM-dd");
                Todo.addItem(item);
                root.showAddDialog = false;
                pager.currentIndex = 0; // Show unfinished tasks
            }
            Rectangle { // Scrim
                anchors.fill: parent
                radius: Theme.radius.control
                color: Theme.scrim
                MouseArea { anchors.fill: parent; hoverEnabled: true; onClicked: root.showAddDialog = false; onWheel: wheel => wheel.accepted = true }
            }
            Rectangle {
                anchors.centerIn: parent
                width: parent.width - 16
                height: form.implicitHeight + 32
                radius: Theme.radius.popup
                color: Theme.raisedBg
                border { width: 1; color: Theme.separator }
                scale: root.showAddDialog || Theme.reduceMotion ? 1 : 0.96
                Behavior on scale { SSpring { response: 0.3; dampingFraction: 0.8; epsilon: 0.001 } }
                MouseArea { anchors.fill: parent }
                Accessible.role: Accessible.Dialog
                Accessible.name: heading.text
                Column {
                    id: form
                    x: 16
                    y: 16
                    width: parent.width - 32
                    spacing: 12
                    SText { id: heading; text: Translation.tr("Add task"); style: "headline" }
                    STextField { id: field; width: parent.width; title: Translation.tr("Task description"); onSubmitted: sheet.submit() }
                    Item {
                        width: parent.width
                        height: 28
                        SToggle { id: dated; anchors.verticalCenter: parent.verticalCenter; text: Translation.tr("Due date") }
                        SDatePicker {
                            id: due
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                            enabled: dated.isOn
                            datePickerStyle: "compact"
                            opaque: true // Clear glass is unreadable over the panel
                            locale: Qt.locale(Translation.languageCode)
                        }
                    }
                    Row {
                        anchors.right: parent.right
                        spacing: 8
                        SButton { text: Translation.tr("Cancel"); borderShape: "capsule"; onTriggered: root.showAddDialog = false }
                        SButton { text: Translation.tr("Add"); buttonStyle: "borderedProminent"; borderShape: "capsule"; enabled: field.text.trim() !== ""; onTriggered: sheet.submit() }
                    }
                }
            }
        }
    }
    onShowAddDialogChanged: if (!showAddDialog) add.forceActiveFocus(Qt.PopupFocusReason)
}
