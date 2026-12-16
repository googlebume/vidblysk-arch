import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

/**
 * A line of text. Applied with Enter or when the field loses focus, Escape brings the old text back.
 * `check` may return an error message, the text is then not applied.
 */
ContentSubsection {
    id: root
    property string value
    property string prompt // Example inside the empty field
    property string hint // What `note` shows while there's no error
    property var check: text => ""
    property bool wide: false // Below the label, for long text
    signal edited(string newValue)
    property string error
    note: error || hint
    noteColor: error ? Appearance.colors.colError : Appearance.colors.colSubtext

    MaterialTextField {
        id: field
        showLabel: false
        Layout.fillWidth: true
        Layout.leftMargin: 8
        Layout.rightMargin: 8
        Layout.preferredWidth: root.wide ? -1 : 260
        placeholderText: root.prompt
        text: root.value
        Accessible.name: root.title
        function commit() {
            root.error = root.check(text);
            if (!root.error && text !== root.value) root.edited(text);
        }
        onAccepted: commit()
        onActiveFocusChanged: if (!activeFocus) commit()
        Keys.onEscapePressed: event => {
            event.accepted = text !== root.value;
            text = root.value;
            root.error = "";
        }
        Connections {
            target: root
            function onValueChanged() { if (!field.activeFocus || field.text !== root.value) field.text = root.value; }
        }
    }
}
