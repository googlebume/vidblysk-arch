import QtQuick
import qs.kit

/**
 * Button with only a symbol at the end of a row. The name shows under the pointer. The press takes its color from the symbol.
 */
SButton {
    id: root
    property string name
    implicitWidth: 28
    implicitHeight: 28
    buttonStyle: "borderless"
    iconSize: 19
    label: name
    SHelpTag { text: root.name }
}
