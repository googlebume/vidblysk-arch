import QtQuick

/** Keyboard focus. Put inside the shape it outlines. It lands from outside, like on macOS. */
Rectangle {
    property bool shown: false
    property real gap: 1
    property real targetRadius: parent?.radius ?? 0
    property real spread: shown ? 0 : 5
    anchors.fill: parent
    anchors.margins: -(gap + 3) - spread
    radius: targetRadius + gap + 3 + spread
    color: "transparent"
    border.width: 3
    border.color: Theme.focusRing
    opacity: shown ? 1 : 0
    visible: opacity > 0
    z: 50
    Behavior on spread { enabled: !Theme.reduceMotion; SSpring { response: 0.25 } }
    Behavior on opacity { NumberAnimation { duration: Theme.duration(100) } }
}
