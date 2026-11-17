import QtQuick

/**
 * Tells whether an endless animation can be seen: not scrolled out of a clipped parent, not outside of the window.
 *   SSeen { id: eye; item: root; active: root.moving }     NumberAnimation { running: root.moving && eye.seen }
 * It looks a few times a second and only while `active`. Looking draws nothing.
 */
QtObject {
    id: root
    property Item item
    property bool active: true
    property bool seen: true
    function look(): void {
        if (!item) return;
        let all = item.visible && item.width > 0 && item.height > 0;
        for (let at = item.parent; all && at; at = at.parent) {
            if (!at.clip && at.parent) continue;
            const r = item.mapToItem(at, 0, 0, item.width, item.height);
            all = r.x < at.width && r.y < at.height && r.x + r.width > 0 && r.y + r.height > 0;
        }
        seen = all;
    }
    readonly property Timer clock: Timer { interval: 200; repeat: true; triggeredOnStart: true; running: root.active; onTriggered: root.look() }
}
