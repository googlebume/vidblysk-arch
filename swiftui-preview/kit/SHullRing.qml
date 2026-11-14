import QtQuick

/** Focus ring of a surface that gives way: while a button pulls the outline of `hull`, the ring goes along with it. Fills its parent */
Item {
    id: root
    property Item hull: null
    property bool shown: false
    property real gap: 0
    property real targetRadius: 0
    property real grow: 3 // How far its outer edge is from that of the hull, < 0 inside
    readonly property bool pulled: hull?.pulled ?? false
    anchors.fill: parent
    z: 50
    Item { anchors.fill: parent; visible: !root.pulled; SFocusRing { shown: root.shown; gap: root.gap; targetRadius: root.targetRadius } }
    SHull {
        id: ring
        visible: root.pulled && root.shown
        anchors.fill: parent
        anchors.margins: -(root.gap + 3)
        radius: root.targetRadius + root.gap + 3
        color: "transparent"; borderColor: Theme.focusRing; borderWidth: 3
        pulls: visible ? root.hull.pulls.map(p => {
            if (!p) return null;
            const at = ring.mapFromItem(root.hull, p.box.x, p.box.y), g = root.grow;
            return { box: Qt.rect(at.x - g, at.y - g, p.box.width + g * 2, p.box.height + g * 2), radius: Math.max(0, p.radius + g) };
        }) : [null, null]
    }
}
