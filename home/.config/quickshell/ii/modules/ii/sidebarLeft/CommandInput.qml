pragma ComponentBehavior: Bound
import qs.kit
import qs.modules.common.widgets
import qs.services
import QtQuick

/** The field at the bottom of a page: suggestions over it, `tools` and frequent commands under it. Tab takes a suggestion, Enter sends. */
FocusScope {
    id: root
    property alias text: field.text
    property alias prompt: field.prompt
    property var suggestions: [] // [{ name, displayName, description, count }]
    property int selected: 0
    readonly property var shown: text === "" ? [] : suggestions.slice(0, 10)
    property var shortcuts: [] // [{ text, action }]
    property real radius: Theme.radius.card
    property real maximumHeight: 300 // Of the text
    property alias tools: toolRow.data
    property alias attachment: above.data
    signal accepted(string text)
    signal keyPressed(var event) // Before the field looks at it
    onSuggestionsChanged: selected = 0
    implicitHeight: column.implicitHeight

    function focusText(typed: string): void {
        field.input.forceActiveFocus();
        if (typed) field.input.insert(field.input.cursorPosition, typed);
    }
    function setText(words: string): void {
        field.text = words;
        field.input.forceActiveFocus();
        field.input.cursorPosition = words.length;
    }
    function accept(): void {
        const words = text;
        field.text = "";
        accepted(words);
    }
    function take(word: string): void { // In place of the last word
        const words = text.trim().split(/\s+/);
        words[words.length - 1] = word;
        setText(words.join(" ") + " ");
    }

    Column {
        id: column
        width: parent.width
        spacing: 6

        Rectangle { // What the selected suggestion does
            width: parent.width
            height: Math.max(26, hint.implicitHeight + 8)
            visible: hint.text !== ""
            radius: Theme.radius.control
            color: Theme.fill2
            SText {
                id: hint
                x: 10
                width: keys.x - x - 8
                anchors.verticalCenter: parent.verticalCenter
                style: "subheadline"
                wrapMode: Text.Wrap
                text: root.shown[root.selected]?.description ?? ""
            }
            Row {
                id: keys
                anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                spacing: 4
                KeyboardKey { visible: root.shown.length > 1; key: "↑" }
                KeyboardKey { visible: root.shown.length > 1; key: "↓" }
                KeyboardKey { key: "Tab" }
            }
        }
        Flow {
            width: parent.width
            visible: root.shown.length > 0
            spacing: 5
            Accessible.role: Accessible.List
            Repeater {
                model: root.shown
                SButton {
                    required property int index
                    required property var modelData
                    controlSize: "small"
                    borderShape: "capsule"
                    focusable: false // Arrows and Tab in the field do it
                    toggled: index === root.selected
                    width: Math.min(implicitWidth, column.width)
                    text: `${modelData.displayName ?? modelData.name}${modelData.count !== undefined ? "  " + modelData.count : ""}`
                    onHoveredChanged: if (hovered) root.selected = index
                    onTriggered: root.take(modelData.name)
                }
            }
        }
        Rectangle {
            id: bed
            width: parent.width
            height: inner.height + 16
            radius: root.radius
            color: Theme.fill2
            border { width: 1; color: Theme.controlBorder }
            Behavior on height { enabled: field.activeFocus; SSpring { response: 0.25; epsilon: 0.5 } }
            SFocusRing { shown: field.activeFocus; gap: -1 }
            MouseArea { // Its padding belongs to the text
                anchors.fill: parent
                cursorShape: Qt.IBeamCursor
                onPressed: root.focusText("")
            }
            Column {
                id: inner
                x: 8
                y: 8
                width: parent.width - 16
                spacing: 6
                Item {
                    id: above
                    width: parent.width
                    height: childrenRect.height
                    visible: height > 0
                }
                Item {
                    width: parent.width
                    height: field.height
                    STextField {
                        id: field
                        readonly property real lineHeight: Theme.textSize("body") * 1.25
                        x: 4
                        width: send.x - x - 8
                        focus: true
                        axis: "vertical"
                        lineLimit: [1, Math.max(3, Math.floor(root.maximumHeight / lineHeight))]
                        textFieldStyle: "plain"
                        title: prompt
                        onSubmitted: if (text !== "") root.accept()
                        onKeyPressed: event => {
                            root.keyPressed(event);
                            if (event.accepted || root.shown.length === 0) return;
                            if (event.key === Qt.Key_Tab) root.take(root.shown[root.selected].name);
                            else if (event.key === Qt.Key_Up) root.selected = Math.max(0, root.selected - 1);
                            else if (event.key === Qt.Key_Down) root.selected = Math.min(root.shown.length - 1, root.selected + 1);
                            else return;
                            event.accepted = true;
                        }
                    }
                    SButton {
                        id: send
                        anchors { right: parent.right; bottom: parent.bottom }
                        width: height
                        buttonStyle: "borderedProminent"
                        borderShape: "circle"
                        icon: "arrow_upward"
                        label: Translation.tr("Send")
                        enabled: root.text !== ""
                        onTriggered: { root.accept(); root.focusText(""); }
                    }
                }
                Item {
                    width: parent.width
                    height: 24
                    Row {
                        id: toolRow
                        width: parent.width - commands.width - 8
                        height: parent.height
                        spacing: 6
                    }
                    Row {
                        id: commands
                        anchors.right: parent.right
                        spacing: 4
                        Repeater {
                            model: root.shortcuts
                            SButton {
                                required property var modelData
                                height: 24
                                controlSize: "small"
                                borderShape: "capsule"
                                text: modelData.text
                                intent: Theme.intentOfItem(modelData)
                                onTriggered: modelData.action()
                            }
                        }
                    }
                }
            }
        }
    }
}
