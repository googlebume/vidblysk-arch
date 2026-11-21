import qs.kit
import QtQuick

/** A small button in the header of a message or of a code block. */
SButton {
    id: button
    property string buttonIcon
    property string toolTip
    property bool activated: false
    width: 24
    height: 24
    controlSize: "small"
    buttonStyle: "borderless"
    borderShape: "circle"
    icon: buttonIcon
    label: toolTip
    toggled: activated
    SHelpTag { text: button.toolTip }
}
