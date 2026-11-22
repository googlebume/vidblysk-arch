import QtQuick
import qs.services
import qs.kit

/**
 * Button at the end of a row that brings the usual value back. Keeps its place while there is nothing to bring back.
 */
SButton {
    id: root
    property string name // Of the setting
    property bool changed: false
    property string hint: Translation.tr("Restore the default value")
    implicitWidth: 24
    implicitHeight: 24
    controlSize: "small"
    buttonStyle: "borderless"
    icon: "undo"
    intent: "change"
    tint: Theme.label2
    enabled: changed
    opacity: changed ? 1 : 0
    label: `${name}: ${hint}`
    SHelpTag { text: root.hint }
}
