import QtQuick

/**
 * Neighbours on one sheet of rubber: a pulled SElastic drags the others along, the farther the weaker and the later.
 * Put SElastic items anywhere inside, in a Row or a Grid too. `within` is handed to them; the `hull` goes along with the two that stick out most.
 */
Item {
    id: root
    default property alias content: holder.data
    property real coupling: 0.62 // Of the nearest one
    property real falloff: 90 // px until it is about a third
    property Item within: null
    property Item hull: null
    property var members: []
    implicitWidth: holder.childrenRect.width
    implicitHeight: holder.childrenRect.height
    function collect(): void {
        const found = [], look = item => { for (const c of item.children) if (c instanceof SElastic) found.push(c); else look(c); };
        look(holder);
        members = found;
        for (const m of found) { if (within && !m.within) m.within = within; m.ground = hull; }
    }
    function others(from: Item, act: var): void {
        const at = i => i.mapToItem(root, i.width / 2, i.height / 2), a = at(from);
        for (const m of members) {
            if (m === from || !m || m.held) continue;
            const b = at(m), far = Math.max(0, Math.hypot(a.x - b.x, a.y - b.y) - from.width / 2);
            act(m, coupling * Math.exp(-Math.max(0, far - from.width / 2) / falloff), far);
        }
    }
    function tellHull(): void {
        if (!hull?.pull) return;
        const boxes = members.filter(m => m).map(m => ({ m: m, box: m.outlineIn(hull) })).filter(b => b.box.width > 0);
        const out = b => Math.max(-b.box.x, -b.box.y, b.box.x + b.box.width - hull.width, b.box.y + b.box.height - hull.height);
        boxes.sort((a, b) => out(b) - out(a));
        for (const i of [0, 1]) { const b = boxes[i]; hull.pull(i, b ? b.box : Qt.rect(0, 0, 0, 0), b ? Math.min(b.m.radius, b.box.height / 2) + b.m.gap : 0); }
    }
    Component.onCompleted: Qt.callLater(collect)
    Item { id: holder; anchors.fill: parent; onChildrenChanged: Qt.callLater(root.collect) }
    Instantiator {
        model: root.members
        Connections {
            required property var modelData
            target: modelData
            function onPulled() { root.others(modelData, (m, k, far) => m.lean(modelData.offsetX * k / 0.75, modelData.offsetY * k / 0.75, 0.16 + Math.min(0.3, far * 0.0012))); }
            function onOffsetXChanged() { Qt.callLater(root.tellHull); }
            function onOffsetYChanged() { Qt.callLater(root.tellHull); }
            function onMovingChanged() { Qt.callLater(root.tellHull); }
            function onReleased(vx, vy) { root.others(modelData, (m, k) => m.letGo(vx * k, vy * k)); }
        }
    }
}
