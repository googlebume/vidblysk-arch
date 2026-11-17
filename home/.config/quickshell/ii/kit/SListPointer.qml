import QtQuick

/** Put last inside an SControl: tells the modifiers and the button of a press before the control reacts. It takes nothing for itself. */
Item {
    id: root
    property bool pressed: false
    property int modifiers: Qt.NoModifier
    anchors.fill: parent
    z: 100
    PointHandler {
        acceptedButtons: Qt.LeftButton
        onActiveChanged: { root.modifiers = active ? point.modifiers : root.modifiers; root.pressed = active; }
    }
}
