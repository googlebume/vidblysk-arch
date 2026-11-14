import QtQuick

/**
 * How two gestures share one pointer. mode:
 * simultaneous (.simultaneousGesture), exclusive (first.exclusively(before: second)), sequenced (first.sequenced(before: second)),
 * highPriority (.highPriorityGesture: `second`, the one of the parent, wins over `first`), child (.gesture: `first` wins)
 */
QtObject {
    id: root
    property SGesture first
    property SGesture second
    property string mode: "simultaneous"
    property bool opened: false // A sequence: the first is done, the second may go

    readonly property Binding a: Binding { target: root.second; property: "rival"; value: root.mode === "exclusive" || root.mode === "child" ? root.first : null }
    readonly property Binding b: Binding { target: root.first; property: "rival"; value: root.mode === "highPriority" ? root.second : null }
    readonly property Binding c: Binding { target: root.second; property: "allowed"; value: root.mode !== "sequenced" || root.opened }
    readonly property Connections one: Connections {
        target: root.first
        function onRecognized() { root.opened = true; }
        function onBegan() { root.opened = false; }
    }
    readonly property Connections two: Connections {
        target: root.second
        function onLifted() { Qt.callLater(() => root.opened = false); }
    }
}
