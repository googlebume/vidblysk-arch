import qs.modules.common
import qs.modules.common.widgets
import qs.services
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

Item {
    id: root
    required property var taskList
    property string emptyPlaceholderIcon
    property string emptyPlaceholderText
    property int todoListItemSpacing: 5
    property int todoListItemPadding: 8
    property int listBottomPadding: 80

    StyledListView {
        id: listView
        anchors.fill: parent
        spacing: Appearance.apple ? 0 : root.todoListItemSpacing
        clip: Appearance.apple
        bottomMargin: Appearance.apple ? root.listBottomPadding : 0 // Room for the add button
        animateAppearance: false
        model: ScriptModel {
            values: root.taskList
        }
        delegate: Appearance.apple ? checkboxRow : taskCard
    }

    Component {
        id: taskCard
        Item {
            id: todoItem
            required property var modelData
            property bool pendingDoneToggle: false
            property bool pendingDelete: false
            property bool enableHeightAnimation: false

            implicitHeight: todoItemRectangle.implicitHeight
            width: ListView.view.width
            clip: true

            Behavior on implicitHeight {
                enabled: enableHeightAnimation
                NumberAnimation {
                    duration: Appearance.animation.elementMoveFast.duration
                    easing.type: Appearance.animation.elementMoveFast.type
                    easing.bezierCurve: Appearance.animation.elementMoveFast.bezierCurve
                }
            }

            Rectangle {
                id: todoItemRectangle
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                implicitHeight: todoContentRowLayout.implicitHeight
                color: Appearance.colors.colLayer2
                radius: Appearance.rounding.small

                ColumnLayout {
                    id: todoContentRowLayout
                    anchors.left: parent.left
                    anchors.right: parent.right

                    StyledText {
                        id: todoContentText
                        Layout.fillWidth: true // Needed for wrapping
                        Layout.leftMargin: 10
                        Layout.rightMargin: 10
                        Layout.topMargin: todoListItemPadding
                        text: todoItem.modelData.content
                        wrapMode: Text.Wrap
                    }
                    RowLayout {
                        Layout.leftMargin: 10
                        Layout.rightMargin: 10
                        Layout.bottomMargin: todoListItemPadding
                        Item {
                            Layout.fillWidth: true
                        }
                        TodoItemActionButton {
                            Layout.fillWidth: false
                            onClicked: {
                                if (!todoItem.modelData.done)
                                    Todo.markDone(todoItem.modelData.originalIndex);
                                else
                                    Todo.markUnfinished(todoItem.modelData.originalIndex);
                            }
                            contentItem: MaterialSymbol {
                                anchors.centerIn: parent
                                horizontalAlignment: Text.AlignHCenter
                                text: todoItem.modelData.done ? "remove_done" : "check"
                                iconSize: Appearance.font.pixelSize.larger
                                color: Appearance.colors.colOnLayer1
                            }
                        }
                        TodoItemActionButton {
                            Layout.fillWidth: false
                            onClicked: {
                                Todo.deleteItem(todoItem.modelData.originalIndex);
                            }
                            contentItem: MaterialSymbol {
                                anchors.centerIn: parent
                                horizontalAlignment: Text.AlignHCenter
                                text: "delete_forever"
                                iconSize: Appearance.font.pixelSize.larger
                                color: Appearance.colors.colOnLayer1
                            }
                        }
                    }
                }
            }
        }
    }

    Component {
        id: checkboxRow
        Item {
            id: row
            required property var modelData
            width: ListView.view.width
            implicitHeight: checkBox.implicitHeight

            CheckBox { // Toggle(.checkbox)
                id: checkBox
                anchors {
                    left: parent.left
                    right: deleteButton.left
                }
                leftPadding: 4
                rightPadding: 4
                topPadding: 9
                bottomPadding: 9
                spacing: 8
                checked: row.modelData.done
                nextCheckState: () => checkState // The list is the source of truth
                text: row.modelData.content
                onClicked: {
                    if (!row.modelData.done)
                        Todo.markDone(row.modelData.originalIndex);
                    else
                        Todo.markUnfinished(row.modelData.originalIndex);
                }
                indicator: Rectangle {
                    x: checkBox.leftPadding
                    y: checkBox.topPadding + 1
                    implicitWidth: 16
                    implicitHeight: 16
                    radius: 4
                    color: checkBox.checked ? (checkBox.down ? Appearance.colors.colPrimaryActive : Appearance.colors.colPrimary)
                        : checkBox.down ? Appearance.colors.colFillActive : checkBox.hovered ? Appearance.colors.colFillHover : Appearance.colors.colFill
                    border.width: checkBox.checked ? 0 : 1
                    border.color: Appearance.colors.colOutline
                    MaterialSymbol {
                        anchors.centerIn: parent
                        visible: checkBox.checked
                        text: "check"
                        iconSize: 14
                        color: Appearance.colors.colOnPrimary
                    }
                    FocusRing {
                        shown: checkBox.visualFocus
                    }
                }
                contentItem: StyledText {
                    leftPadding: 16 + checkBox.spacing
                    text: checkBox.text
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    color: checkBox.checked ? Appearance.colors.colSubtext : Appearance.colors.colOnLayer1
                }
            }
            TodoItemActionButton {
                id: deleteButton
                anchors {
                    right: parent.right
                    top: parent.top
                    topMargin: 4
                }
                tooltipText: Translation.tr("Delete")
                Accessible.name: tooltipText
                onClicked: Todo.deleteItem(row.modelData.originalIndex)
                contentItem: MaterialSymbol {
                    horizontalAlignment: Text.AlignHCenter
                    text: "delete"
                    iconSize: 18
                    color: Appearance.colors.colSubtext
                }
            }
            Rectangle { // Separator, aligned with the text
                anchors {
                    left: parent.left
                    leftMargin: 28
                    right: parent.right
                }
                height: 1
                color: row.y > 0 ? Appearance.colors.colSeparator : "transparent"
            }
        }
    }

    Item {
        // Placeholder when list is empty
        visible: opacity > 0
        opacity: taskList.length === 0 ? 1 : 0
        anchors.fill: parent

        Behavior on opacity {
            animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
        }

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 5

            MaterialSymbol {
                Layout.alignment: Qt.AlignHCenter
                iconSize: Appearance.apple ? 40 : 55
                color: Appearance.m3colors.m3outline
                text: emptyPlaceholderIcon
            }
            StyledText {
                Layout.alignment: Qt.AlignHCenter
                font.pixelSize: Appearance.apple ? Appearance.font.pixelSize.small : Appearance.font.pixelSize.normal
                color: Appearance.m3colors.m3outline
                horizontalAlignment: Text.AlignHCenter
                text: emptyPlaceholderText
            }
        }
    }
}
