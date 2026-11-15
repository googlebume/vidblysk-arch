import QtQuick

/** A keycap. `lit` while the key is held or its shortcut works. */
Rectangle {
    id: root
    property string text
    property bool lit: false
    implicitWidth: Math.max(implicitHeight, name.implicitWidth + 14)
    implicitHeight: name.implicitHeight + 9
    radius: Theme.radius.small
    color: lit ? Theme.accent : Theme.controlBg
    border { width: 1; color: lit ? Theme.accent : Theme.controlBorder }
    Behavior on color { enabled: !root.lit; SFade {} }
    SText { id: name; anchors.centerIn: parent; text: root.text; style: "callout"; font.weight: 500; color: root.lit ? Theme.accentInk : Theme.label }
}
