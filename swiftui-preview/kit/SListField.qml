import QtQuick

/** Editor of a name inside a row or a cell. Enter and loss of focus save, Escape returns the old text. */
Rectangle {
    id: root
    property alias text: input.text
    property alias inputItem: input
    property string before
    property string error: "" // Not empty: the text cannot be saved
    property alias font: input.font
    property alias align: input.horizontalAlignment
    property bool done: false
    signal commit(string text)
    signal cancel
    signal step(int direction) // Tab: saves and goes to the next editable cell
    signal edited
    function start(value: string): void { before = value; input.text = value; done = false; input.forceActiveFocus(); input.selectAll(); }
    function finish(save: bool): void {
        if (done) return;
        if (save && error !== "" && input.activeFocus) return;
        done = true;
        if (save && error === "" && input.text !== before) commit(input.text); else cancel();
    }
    implicitHeight: input.implicitHeight + 4
    radius: Theme.radius.small - 1
    color: Theme.controlBg
    border.width: 2
    border.color: error !== "" ? Theme.destructive : Theme.accent
    TextInput {
        id: input
        anchors { left: parent.left; right: parent.right; leftMargin: 4; rightMargin: 4; verticalCenter: parent.verticalCenter }
        clip: true
        color: Theme.label
        selectionColor: Theme.textSelection
        selectedTextColor: Theme.label
        selectByMouse: true
        font.family: Theme.fontFamily
        font.pixelSize: Theme.textSize("body")
        renderType: Text.NativeRendering
        Accessible.role: Accessible.EditableText
        Accessible.name: text
        onTextEdited: root.edited()
        onActiveFocusChanged: if (!activeFocus) root.finish(true)
        Keys.onPressed: event => {
            event.accepted = true;
            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) root.finish(true);
            else if (event.key === Qt.Key_Escape) root.finish(false);
            else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
                if (root.error !== "") return;
                root.step(event.key === Qt.Key_Tab ? 1 : -1); // First: after the saving this item may be gone
                root.finish(true);
            } else event.accepted = false;
        }
    }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.NoButton; cursorShape: Qt.IBeamCursor }
}
