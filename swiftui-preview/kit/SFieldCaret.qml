import QtQuick

/** Insertion point of macOS: in the accent color, solid while the text changes, then blinks */
Rectangle {
    id: root
    property Item input: parent
    property color tint: Theme.accent
    property bool lit: true
    width: 2
    radius: 1
    color: tint
    visible: input?.cursorVisible ?? false
    opacity: lit ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.duration(90) } }
    Timer { id: blink; interval: 530; repeat: true; running: root.visible; onTriggered: root.lit = !root.lit }
    onVisibleChanged: lit = true
    Connections { target: root.input; function onCursorPositionChanged() { root.lit = true; if (blink.running) blink.restart(); } }
}
