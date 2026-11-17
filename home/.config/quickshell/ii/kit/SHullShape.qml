import QtQuick

/** The numbers behind SHull and SGlass: which boxes stick out of the surface. For hull.glsl. Two, as SLiquid has two slots */
Item {
    id: root
    property real radius: 0
    property var pulls: [null, null] // { box: rect, radius }
    readonly property var bulges: pulls.map(p => { // Those that stick out, with `out`: how far, px
        const out = p ? Math.max(-p.box.x, -p.box.y, p.box.x + p.box.width - width, p.box.y + p.box.height - height) : 0;
        return out > 0.05 ? { box: p.box, radius: p.radius, out: out } : null;
    })
    readonly property bool pulled: bulges[0] !== null || bulges[1] !== null
    readonly property real pad: pulled ? 40 : 0
    anchors.fill: parent

    function vectorOf(b: var): vector4d { return b ? Qt.vector4d(b.box.x + b.box.width / 2, b.box.y + b.box.height / 2, b.box.width / 2, b.box.height / 2) : Qt.vector4d(0, 0, 0, 0); }
    readonly property vector4d bulgeA: vectorOf(bulges[0])
    readonly property vector4d bulgeB: vectorOf(bulges[1])
    readonly property vector4d bulgeInfo: { // The further it is out, the softer the shoulders
        const soft = b => b ? 26 * Math.min(1, b.out / 6) : 0;
        return Qt.vector4d(bulges[0]?.radius ?? 0, soft(bulges[0]), bulges[1]?.radius ?? 0, soft(bulges[1]));
    }
    function outlineAt(x: real, y: real): real {
        const box = (r, corner) => {
            const c = Math.min(corner, r.width / 2, r.height / 2), qx = Math.abs(x - r.x - r.width / 2) - r.width / 2 + c, qy = Math.abs(y - r.y - r.height / 2) - r.height / 2 + c;
            return Math.hypot(Math.max(qx, 0), Math.max(qy, 0)) + Math.min(Math.max(qx, qy), 0) - c;
        };
        return Math.min(box(Qt.rect(0, 0, width, height), radius), ...bulges.filter(b => b).map(b => box(b.box, b.radius)));
    }
}
