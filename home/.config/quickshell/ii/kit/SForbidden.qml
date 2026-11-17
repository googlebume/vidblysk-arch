pragma Singleton
import QtQuick

/**
 * The cursor "not allowed" over what is disabled. Qt never asks a disabled item for its cursor, so one plate over the window shows it.
 * Controls that are only a picture of themselves, as in a preview, say nothing: `property bool isPicture: true` on an item around them.
 * SControl and SForbiddenArea call `watch` by themselves when they get disabled. Until then a window has nothing of this.
 */
QtObject {
    id: root
    function plateOf(top: Item): Item { // Looked up each time: a WeakMap of windows crashes Qt 6.12 after a garbage collection
        for (let i = top.children.length - 1; i >= 0; i--) if (top.children[i].isForbiddenPlate === true) return top.children[i];
        return null;
    }
    function watch(top: Item): void { // The content of a window
        if (!top) return;
        const known = plateOf(top);
        if (known) known.look(true);
        else maker.createObject(top);
    }
    function free(top: Item): void { if (top) plateOf(top)?.look(true); } // Works again under a still pointer
    /** The topmost thing at a point that takes the pointer: true when it is a disabled control */
    function refusedAt(item: Item, x: real, y: real): var { // true, false: something else is there, null: nothing
        const list = Array.from(item.children).map((child, i) => ({ child, i })).filter(o => o.child.visible && o.child.opacity > 0 && o.child.isForbiddenPlate !== true);
        list.sort((a, b) => b.child.z - a.child.z || b.i - a.i);
        for (const { child } of list) {
            const p = child.mapFromItem(item, x, y), inside = p.x >= 0 && p.y >= 0 && p.x < child.width && p.y < child.height;
            if (!inside && (child.clip || child.width > 0 && child.height > 0)) continue;
            if (child.isPicture === true) continue;
            if (inside && child.refuses === true) return true;
            const found = refusedAt(child, p.x, p.y);
            if (found !== null) return found;
            if (inside && child.enabled && item.enabled && child instanceof MouseArea && child.acceptedButtons & Qt.LeftButton) return false; // `enabled` of a MouseArea is only its own, without the parent
        }
        return null;
    }
    property Component maker: Component {
        MouseArea { // Takes nothing: no buttons, no hover
            id: plate
            readonly property bool isForbiddenPlate: true
            property point last: Qt.point(-1, -1)
            anchors.fill: parent
            z: 1e7
            visible: false
            acceptedButtons: Qt.NoButton
            cursorShape: Qt.ForbiddenCursor
            function look(again: bool): void {
                const p = over.point.position;
                if (!again && p.x === last.x && p.y === last.y) return; // Qt repeats the hover after every frame
                last = Qt.point(p.x, p.y);
                visible = over.hovered && root.refusedAt(parent, p.x, p.y) === true;
            }
            readonly property HoverHandler over: HoverHandler { parent: plate.parent ?? plate; onPointChanged: plate.look(false); onHoveredChanged: plate.look(true) }
        }
    }
}
