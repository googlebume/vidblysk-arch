pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.modules.common.widgets
import qs.kit

/**
 * A line of text. Applied with Enter or when the field loses focus, Escape brings the old text back.
 * `check` may return an error message, the text is then not applied. With `suggestions` the text can also be chosen from a list.
 */
ContentSubsection {
    id: root
    property string value
    property string prompt // Example inside the empty field
    property string hint // Explanation under the row
    property var check: text => ""
    property var suggestions: [] // Strings
    property bool ownValues: true // false: only a suggestion makes sense, Enter takes the first one found
    property bool wide: false // Below the label, for long text
    signal edited(string newValue)
    property string error
    note: hint
    onValueChanged: if (holder.item && holder.item.text !== value) holder.item.text = value

    function apply(field: STextField): void {
        root.error = root.check(field.text);
        if (!root.error && field.text !== root.value) root.edited(field.text);
    }
    function keyed(field: STextField, event: var): void {
        if (event.key !== Qt.Key_Escape || field.text === root.value && !root.error) return;
        event.accepted = true;
        field.text = root.value;
        root.error = "";
    }

    Loader {
        id: holder
        readonly property real naturalWidth: root.wide ? 0 : 260
        Layout.fillWidth: true
        Layout.leftMargin: 8
        Layout.rightMargin: 8
        sourceComponent: root.suggestions.length > 0 ? combo : plain
        onLoaded: item.text = root.value
    }
    Component {
        id: plain
        STextField {
            id: field
            title: root.title
            prompt: root.prompt || " " // Without one the title would show
            error: root.error
            onCommitted: root.apply(field)
            onKeyPressed: event => root.keyed(field, event)
        }
    }
    Component {
        id: combo
        SComboBox {
            id: box
            title: root.title
            prompt: root.prompt || " "
            error: root.error
            options: root.suggestions
            ownValues: root.ownValues
            onCommitted: root.apply(box)
            onKeyPressed: event => { if (!isPresented) root.keyed(box, event); }
        }
    }
}
