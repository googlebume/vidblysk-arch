import QtQuick

/** .aspectRatio(ratio, contentMode:). Fits its child into this item or fills it (then use `clip`). */
Item {
    id: root
    property real ratio: 1 // Width to height
    property string contentMode: "fit" // fit, fill
    default property alias content: box.data
    readonly property alias box: box
    clip: contentMode === "fill"
    Item {
        id: box
        readonly property bool byWidth: (root.width / Math.max(1, root.height) < root.ratio) === (root.contentMode === "fit")
        anchors.centerIn: parent
        width: byWidth ? root.width : root.height * root.ratio
        height: byWidth ? root.width / root.ratio : root.height
        Behavior on width { enabled: ready.done && !Theme.reduceMotion; SSpring { response: 0.4; dampingFraction: 0.86 } }
        Behavior on height { enabled: ready.done && !Theme.reduceMotion; SSpring { response: 0.4; dampingFraction: 0.86 } }
    }
    Timer { id: ready; property bool done: false; interval: 60; running: true; onTriggered: done = true }
}
