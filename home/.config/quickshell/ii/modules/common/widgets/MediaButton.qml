import QtQuick
import qs.kit

/** A round button of a player. The same one in the menu bar and in the music widget of the desktop. */
SControl {
    id: root
    required property string icon
    property bool main: false // Has a plate at rest
    implicitWidth: main ? 40 : 32
    implicitHeight: implicitWidth
    plate: Rectangle {
        parent: root
        anchors.fill: parent
        radius: height / 2
        color: root.down ? Theme.fillPressed : root.hovered ? Theme.fillHover : root.main ? Theme.fill : "transparent"
        Behavior on color { enabled: !root.down; SFade {} }
        SFocusRing { shown: root.focusVisible }
    }
    SSymbolEffect { // Play turns into pause
        anchors.centerIn: parent
        name: root.icon
        filled: true
        size: root.main ? 30 : 24
    }
}
