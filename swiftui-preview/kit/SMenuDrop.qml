import QtQuick

/**
 * Several pieces of glass drawn as one liquid: menus with their submenus, a cluster of quick actions, a dock. Drawn by SGlassField.
 * The pieces are plain data, so the owner moves them on its own springs. Nothing runs here at rest.
 *   drops: [{ x, y, w, h, r, tint, sticky }] in the coordinates of the parent, 16 at most; tint may be left out
 *   area: what the glass may cover. Keep it still during a movement: its size is the size of the textures
 *   melt: px, how early pieces that face each other flow together. Nearer than half of it they are joined
 */
SGlassField {
    id: root
    // Destructive commands on this glass. The plain system red is as bright as the glass over a red or an orange scene, so the ink moves
    // away from it. The fill of the highlight is Theme.dangerFill. Contrast is measured in tests/tst_danger.qml: at least 4.5
    readonly property color dangerInk: Theme.increaseContrast ? Theme.destructive : Theme.mix(Theme.destructive, Theme.dark ? "#ffffff" : "#000000", Theme.dark ? 0.48 : 0.38)
    property rect area
    property var drops: []
    property point lightAt
    property real light: 0
    property real lightReach: 60
    property real presence: 1 // Instead of opacity
    readonly property bool showing: visible && drops.length > 0 && area.width > 0
    readonly property bool ready: solid === 1 || warm > 1
    property int warm: 0 // The picture under the glass comes two frames later. Until then a black drop would flash
    onShowingChanged: warm = 0
    FrameAnimation { running: root.showing && root.warm < 2; onTriggered: root.warm++ }
    opacity: ready ? presence : Math.min(presence, 0.004)
    x: Math.floor(area.x); y: Math.floor(area.y); width: Math.ceil(area.width); height: Math.ceil(area.height)
    body: Theme.dark ? 0.34 : 0.42 // Text lies on it
    press: Qt.vector4d(lightAt.x - x, lightAt.y - y, lightReach, light)
    pieces: drops.map(p => ({ box: [p.x - x, p.y - y, p.x + p.w - x, p.y + p.h - y], radius: p.r, sticky: p.sticky ?? 1, tint: p.tint && p.tint.a > 0 ? p.tint : null }))
        .concat(bulges.filter(b => b).map(b => ({ box: [b.box.x, b.box.y, b.box.x + b.box.width, b.box.y + b.box.height], radius: b.radius, tint: null, sticky: Math.min(1, b.out / 6) })))

    // A hull like SHull and SGlass: a pulled button or row takes the glass along
    property var bulges: [null, null]
    function pull(slot: int, box: rect, radius: real): void { // An empty box: let go
        const next = bulges.slice(), corners = [[box.x, box.y], [box.right, box.y], [box.x, box.bottom], [box.right, box.bottom]];
        const out = Math.max(...corners.map(c => outlineOf(drops, c[0], c[1]))); // Only when it is really outside
        next[slot] = box.width > 0 && out > 0.05 ? { box, radius, out } : null;
        if (next[slot] || bulges[slot]) bulges = next;
    }
    function outlineOf(list: var, px: real, py: real): real {
        return list.reduce((best, p) => {
            const qx = Math.abs(px + x - p.x - p.w / 2) - p.w / 2 + p.r, qy = Math.abs(py + y - p.y - p.h / 2) - p.h / 2 + p.r;
            return Math.min(best, Math.hypot(Math.max(qx, 0), Math.max(qy, 0)) + Math.min(Math.max(qx, qy), 0) - p.r);
        }, 1e4);
    }
    /** Distance from a point to the outline, < 0 inside. Without the necks, which only add */
    function outlineAt(px: real, py: real): real { return outlineOf(drops.concat(bulges.filter(b => b).map(b => ({ x: b.box.x + x, y: b.box.y + y, w: b.box.width, h: b.box.height, r: b.radius }))), px, py); }
}
