pragma ComponentBehavior: Bound
import qs.kit
import qs.services
import QtQuick

/** A card with text: a field to type in, or the result, with buttons under it. */
Rectangle {
    id: root
    property bool isInput: true // true for input, false for output
    property string placeholderText
    property string text: ""
    readonly property var inputTextArea: isInput ? words.item : undefined
    readonly property string displayedText: isInput ? words.item?.text ?? "" : text
    default property alias actionButtons: actions.data
    signal inputTextChanged()

    implicitHeight: Math.max(150, (words.item?.implicitHeight ?? 0) + 64)
    radius: Theme.radius.card
    color: Theme.fill2
    border { width: isInput || Theme.increaseContrast ? 1 : 0; color: Theme.controlBorder } // Only the input is a field
    SFocusRing { shown: root.isInput && (words.item?.activeFocus ?? false); gap: -1 }
    MouseArea { // Its padding belongs to the text
        anchors.fill: parent
        enabled: root.isInput
        cursorShape: Qt.IBeamCursor
        onPressed: words.item.input.forceActiveFocus()
    }
    Loader {
        id: words
        x: 14
        y: 8
        width: parent.width - 28
        focus: root.isInput
        sourceComponent: root.isInput ? field : result
    }
    Component {
        id: field
        STextField {
            focus: true
            axis: "vertical"
            lineLimit: [1, 14]
            textFieldStyle: "plain"
            prompt: root.placeholderText
            onTextChanged: root.inputTextChanged()
            onKeyPressed: event => { // Here Enter starts a line, there is nothing to send
                if (event.key !== Qt.Key_Return && event.key !== Qt.Key_Enter) return;
                input.insert(input.cursorPosition, "\n");
                event.accepted = true;
            }
        }
    }
    Component {
        id: result
        SText {
            topPadding: 6
            wrapMode: Text.Wrap
            level: root.text.length > 0 ? "primary" : "secondary"
            text: root.text.length > 0 ? root.text : root.placeholderText
        }
    }
    SText {
        visible: root.isInput
        anchors { left: parent.left; leftMargin: 14; verticalCenter: actions.verticalCenter }
        style: "subheadline"
        level: "secondary"
        text: Translation.tr("Characters: %1").arg(root.displayedText.length)
    }
    Row {
        id: actions
        anchors { right: parent.right; bottom: parent.bottom; margins: 8 }
        spacing: 4
    }
}
