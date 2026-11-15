import QtQuick

/** .safeAreaInset(edge:) for content that does not scroll: the bar takes its place, the content gets the rest. `ignoresSafeArea` content goes under the bar. For scrolling content use SScrollView.topBar and bottomBar. */
Item {
    id: root
    property string edge: "bottom" // top, bottom, leading, trailing
    property Component bar: null
    property bool shown: true
    property real spacing: 0
    property bool ignoresSafeArea: false
    default property alias content: main.data
    readonly property bool upright: edge === "top" || edge === "bottom"
    readonly property real size: loader.item ? (upright ? loader.item.implicitHeight : loader.item.implicitWidth) : 0
    property real taken: shown ? size : 0
    readonly property real inset: taken > 0 ? taken + spacing : 0 // What the content must keep free when it goes under the bar
    readonly property real lost: ignoresSafeArea ? 0 : inset
    clip: true
    Behavior on taken { enabled: ready.done && !Theme.reduceMotion; SSpring { response: 0.38; dampingFraction: 0.9 } }
    Timer { id: ready; property bool done: false; interval: 60; running: true; onTriggered: done = true }
    Item {
        id: main
        x: root.edge === "leading" ? root.lost : 0; y: root.edge === "top" ? root.lost : 0
        width: parent.width - (root.upright ? 0 : root.lost); height: parent.height - (root.upright ? root.lost : 0)
    }
    Loader {
        id: loader
        sourceComponent: root.bar
        visible: root.taken > 0.5
        width: root.upright ? root.width : root.size; height: root.upright ? root.size : root.height
        x: root.edge === "leading" ? root.taken - width : root.edge === "trailing" ? root.width - root.taken : 0
        y: root.edge === "top" ? root.taken - height : root.edge === "bottom" ? root.height - root.taken : 0
    }
}
