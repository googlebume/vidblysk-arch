import qs.kit
import qs.modules.common.widgets
import qs.services
import QtQuick
import Quickshell

Item {
    id: root
    required property var taskList
    property string emptyPlaceholderIcon
    property string emptyPlaceholderText
    property int listBottomPadding: 80 // Room for the add button

    StyledListView {
        id: listView
        anchors.fill: parent
        spacing: 0
        clip: true
        bottomMargin: root.listBottomPadding
        animateAppearance: false
        model: ScriptModel {
            values: root.taskList
        }
        delegate: Item {
            id: row
            required property var modelData
            width: ListView.view.width
            implicitHeight: Math.max(36, check.implicitHeight + 14) + (date.visible ? date.height : 0)
            readonly property string due: modelData.due ?? "" // yyyy-MM-dd
            SToggle {
                id: check
                x: 4
                y: 7
                width: remove.x - x - 4
                text: row.modelData.content
                isOn: row.modelData.done
                opacity: isOn ? 0.7 : 1
                onToggled: on => on ? Todo.markDone(row.modelData.originalIndex) : Todo.markUnfinished(row.modelData.originalIndex)
            }
            SButton {
                id: remove
                anchors.right: parent.right
                y: 4
                width: 28
                height: 28
                buttonStyle: "borderless"
                icon: "delete"
                intent: "destructive"
                label: `${Translation.tr("Delete")}: ${row.modelData.content}`
                onTriggered: Todo.deleteItem(row.modelData.originalIndex)
            }
            SText {
                id: date
                visible: row.due !== ""
                x: 26
                anchors { bottom: parent.bottom; bottomMargin: 6 }
                style: "subheadline"
                readonly property bool late: !check.isOn && row.due < Qt.formatDate(DateTime.clock.date, "yyyy-MM-dd")
                color: late ? Theme.destructive : Theme.label2
                text: visible ? Qt.locale(Translation.languageCode).toString(Date.fromLocaleString(Qt.locale("C"), row.due, "yyyy-MM-dd"), "ddd, d MMMM yyyy") : ""
            }
            Rectangle { // Separator, aligned with the text
                visible: row.y > 0
                x: 26
                width: parent.width - x
                height: 1
                color: Theme.separator
            }
        }
    }
    SContentUnavailable {
        anchors.fill: parent
        visible: root.taskList.length === 0
        icon: root.emptyPlaceholderIcon
        title: root.emptyPlaceholderText
    }
}
