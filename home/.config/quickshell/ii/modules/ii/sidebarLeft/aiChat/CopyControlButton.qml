import qs.kit
import qs.services
import QtQuick

/** SCopyButton as AiMessageControlButton. */
SCopyButton {
    id: button
    property string toolTip: Translation.tr("Copy")
    width: 24
    height: 24
    controlSize: "small"
    buttonStyle: "borderless"
    borderShape: "circle"
    label: toolTip
    SHelpTag { text: button.toolTip }
}
